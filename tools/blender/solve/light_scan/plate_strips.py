# 把阵列里每块盒子看得见的正面校正到盒面坐标（PC），几张图并排比：原片的线、纹落在盒面哪里，每块是不是一样，我们这边有没有。
# 相机和排布读 shots/0026.json，所以只对 26.0s 的画面准。盒面坐标见 cassette_layout.py（左上为原点，x 3000、y 2000）。
#
# 条带：plate_strips.py --images 原片.png 我们.png --plates "1,2 0,5" --out 目录
#   每块盒子一张图，从上到下是每张输入的条带（减掉低频后放大反差），第一张再叠一条版面的刻线（红 PATH_A、绿 PANEL_OUTER、蓝 PANEL_INNER）。
# 剖面：plate_strips.py --images 原片.png 我们.png --plates "1,2 1,3 1,4 1,5" --profile 2300,2560,90,175
#   在 x0–x1 范围内沿 y（y0–y1）量亮度剖面，几块盒子取中值，减线性趋势，输出最暗处的位置、深度（8 位灰度级）、半高宽（PC）。
# 选盒子时避开 UI 文字压着的地方（比如 r=1 的 k=4–7 中段）。
import argparse
import json
import os
import sys
import numpy as np
import cv2

HERE = os.path.dirname(os.path.abspath(__file__))
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.normpath(os.path.join(HERE, '..', '..')))
import cassette_layout as L

SHOT_FILE = os.path.normpath(os.path.join(HERE, '..', '..', 'shots', '0026.json'))
BOX_W, BOX_H, BOX_T = 3000.0, 2000.0, 150.0
FRAME = (1920, 1080)
# 条带的范围和比例
STRIP_Y_MAX_PC = 190
STRIP_PX_PER_PC = 1.0
STRIP_X_SCALE = 0.64
LOWPASS_SIGMA = 40
SEPARATOR_PX = 3
MIN_VISIBLE_PX = 200

parser = argparse.ArgumentParser()
parser.add_argument('--images', nargs='+', required=True)
parser.add_argument('--plates', required=True)
parser.add_argument('--out')
parser.add_argument('--enhance', type=float, default=6.0)
parser.add_argument('--profile')
args = parser.parse_args()


def read(path):
    return cv2.imdecode(np.fromfile(path, np.uint8), cv2.IMREAD_COLOR)


def write(path, image):
    ok, buf = cv2.imencode('.jpg', image, [cv2.IMWRITE_JPEG_QUALITY, 92])
    open(path, 'wb').write(buf.tobytes())


shot = json.load(open(SHOT_FILE, encoding='utf-8'))
K = np.array([[shot['f_px'], 0, shot['cx']], [0, shot['f_px'], shot['cy']], [0, 0, 1]], float)
rvec, tvec = np.array(shot['rvec'], float), np.array(shot['tvec'], float)
R, _ = cv2.Rodrigues(rvec)
pulled = shot['pulled']
items = shot['plates'] + [dict(r=None, k=None, dx=pulled['dx'], dy=pulled['dy'], dz=pulled['dz'])]
index_of = {(p['r'], p['k']): i for i, p in enumerate(items)}


def project(points):
    q, _ = cv2.projectPoints(np.asarray(points, float).reshape(-1, 3), rvec, tvec, K, None)
    return q.reshape(-1, 2)


def corners(p):
    return np.array([[x + p['dx'], y + p['dy'], -h + p['dz']] for x in (0, BOX_W) for y in (0, BOX_H) for h in (0, BOX_T)], float)


# 每个像素属于哪块盒子：外框的凸包，由远到近画。够用来挑出看得见的条带，边上差一两个像素
order = sorted(range(len(items)), key=lambda i: -(R @ corners(items[i]).mean(0) + tvec)[2])
owner = np.full((FRAME[1], FRAME[0]), -1, np.int32)
for i in order:
    cv2.fillConvexPoly(owner, cv2.convexHull(project(corners(items[i])).astype(np.float32)).astype(np.int32), int(i))


def rectify(image, index, xs, ys):
    p = items[index]
    q = project(np.stack([xs.ravel() + p['dx'], ys.ravel() + p['dy'], np.full(xs.size, -BOX_T + p['dz'])], 1)).reshape(xs.shape + (2,)).astype(np.float32)
    out = cv2.remap(image, q[..., 0], q[..., 1], cv2.INTER_LINEAR)
    pixel = np.clip(np.round(q).astype(np.int32), [0, 0], [FRAME[0] - 1, FRAME[1] - 1])
    return out, owner[pixel[..., 1], pixel[..., 0]] == index


plates = [tuple(int(v) for v in s.split(',')) for s in args.plates.split()]
images = [(os.path.basename(path), read(path)) for path in args.images]

if args.profile:
    x0, x1, y0, y1 = [int(v) for v in args.profile.split(',')]
    xs, ys = np.meshgrid(np.arange(x0, x1, 1.0), np.arange(y0, y1, 1.0))
    axis = np.arange(y0, y1)
    for name, image in images:
        gray = cv2.cvtColor(image, cv2.COLOR_BGR2GRAY).astype(np.float32)
        profiles = []
        for rk in plates:
            values, visible = rectify(gray, index_of[rk], xs, ys)
            values[~visible] = np.nan
            profiles.append(np.nanmedian(values, axis=1))
        profile = np.nanmedian(np.array(profiles), axis=0)
        ok = ~np.isnan(profile)
        residual = profile - np.polyval(np.polyfit(axis[ok], profile[ok], 1), axis)
        i = int(np.nanargmin(residual))
        width = int((residual[ok] < residual[i] / 2).sum())
        print('%-24s 最暗 y=%d，深 %.1f 级，半高宽约 %d PC' % (name, axis[i], residual[i], width))
    sys.exit(0)

os.makedirs(args.out, exist_ok=True)
width = int(BOX_W * STRIP_PX_PER_PC)
height = int(STRIP_Y_MAX_PC * STRIP_PX_PER_PC)
xs, ys = np.meshgrid((np.arange(width) + 0.5) / STRIP_PX_PER_PC, (np.arange(height) + 0.5) / STRIP_PX_PER_PC)


def enhance(strip, visible):
    gray = cv2.cvtColor(strip, cv2.COLOR_BGR2GRAY).astype(np.float32)
    mask = visible.astype(np.float32)
    base = cv2.GaussianBlur(gray * mask, (0, 0), LOWPASS_SIGMA) / np.maximum(cv2.GaussianBlur(mask, (0, 0), LOWPASS_SIGMA), 1e-3)
    out = np.clip(128 + (gray - base) * args.enhance, 0, 255).astype(np.uint8)
    out[~visible] = 0
    return cv2.cvtColor(out, cv2.COLOR_GRAY2BGR)


def draw(image, points, color, closed=False):
    pts = [(int(x * STRIP_PX_PER_PC), int(y * STRIP_PX_PER_PC)) for x, y in points]
    cv2.polylines(image, [np.array(pts, np.int32)], closed, color, 1, cv2.LINE_AA)


for rk in plates:
    panels = []
    for n, (name, image) in enumerate(images):
        strip, visible = rectify(image, index_of[rk], xs, ys)
        panel = enhance(strip, visible)
        if n == 0:
            panels.append(panel.copy())
            draw(panel, L.PATH_A, (0, 0, 255))
            draw(panel, L.PANEL_OUTER, (0, 200, 0), True)
            draw(panel, L.PANEL_INNER, (255, 120, 0), True)
        cv2.putText(panel, 'r%d k%d %s' % (rk[0], rk[1], name), (1400, 18), cv2.FONT_HERSHEY_SIMPLEX, 0.55, (0, 255, 255), 1, cv2.LINE_AA)
        panels.append(panel)
    separator = np.full((SEPARATOR_PX, width, 3), 255, np.uint8)
    stacked = np.vstack([np.vstack([p, separator]) for p in panels])
    write(os.path.join(args.out, 'strip_r%d_k%d.jpg' % rk), cv2.resize(stacked, None, fx=STRIP_X_SCALE, fy=1.0, interpolation=cv2.INTER_AREA))
    print('r%d k%d' % rk)
