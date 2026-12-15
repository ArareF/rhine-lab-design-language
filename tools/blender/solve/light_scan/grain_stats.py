# 白玉纹的数字：校正到盒面坐标，每块的带通 std、走向，相邻盒子的相关（量法和 cassette-recipe7.md 的"色带是什么"一样）。从项目根目录跑：
#   grain_stats.py [--film 原片帧] [--t 时间] [--shot 截图] [--out 校正图.jpg]
# 不给 --film 就用 26.0。给了别的帧（比如 25.60 关键帧 reference/frames/pv_0025_60.png）要给 --t，相机从 path_24_27_frames.json 取。
import argparse
import json
import os
import sys
import numpy as np
import cv2

ROOT = os.getcwd()
sys.path.insert(0, ROOT + '/tools/blender/solve')
sys.path.insert(0, ROOT + '/tools/blender')
import path_common as P

PLATES = ((1, 2), (1, 3), (1, 4), (1, 5), (1, 6), (1, 8), (1, 9), (2, 2), (2, 3), (2, 4), (2, 5), (2, 6), (0, 5), (0, 6), (0, 7))
PAIRS = (((1, 2), (1, 3)), ((1, 3), (1, 4)), ((1, 4), (1, 5)), ((1, 5), (1, 6)), ((2, 2), (2, 3)), ((2, 3), (2, 4)), ((2, 4), (2, 5)), ((2, 5), (2, 6)), ((0, 5), (0, 6)), ((0, 6), (0, 7)), ((1, 3), (2, 3)), ((1, 5), (2, 5)))
BOX_W, BOX_H, BOX_T = 3000.0, 2000.0, 150.0
X_RANGE = (350, 2200)   # 盒面上算数字的范围（PC）
Y_MAX = 260             # 再往下被前一块挡住
SIGMAS = (5, 45)        # 带通（PC）
MIN_COUNT_ROW = 50      # 一行至少多少点才算行均值
MIN_COUNT_PLATE = 1500
MIN_COUNT_PAIR = 800
ERODE_PX = 9
GAIN = 40.0             # 校正图的放大倍数
VIEW_ROWS = 200
VIEW_PLATES = ((1, 2), (1, 3), (1, 5), (1, 8), (2, 3), (2, 4), (2, 5), (0, 5))
JPEG_QUALITY = 90

shot = P.load_shot()
items = shot['plates'] + [dict(r=None, k=None, dx=shot['pulled']['dx'], dy=shot['pulled']['dy'], dz=shot['pulled']['dz'])]
index_of = {(p['r'], p['k']): i for i, p in enumerate(items)}
xs, ys = np.meshgrid(np.arange(0, int(BOX_W)) + 0.5, np.arange(0, Y_MAX) + 0.5)
ui_map = np.zeros((1080, 1920), bool)
for x0, x1, y0, y1 in P.UI_RECTS:
    ui_map[y0:y1, x0:x1] = True


def read(path):
    return cv2.cvtColor(cv2.imdecode(np.fromfile(path, np.uint8), cv2.IMREAD_COLOR), cv2.COLOR_BGR2GRAY).astype(np.float32)


def camera(t):
    if t is None or abs(t - 26.0) < 1e-6:
        return (shot['rvec'], shot['tvec'], shot['f_px']), {}
    frames = json.load(open(P.PATH_FRAMES_FILE, encoding='utf-8'))
    frame = {round(v['t'], 2): v for v in frames.values()}[round(t, 2)]
    return (frame['rvec'], frame['tvec'], frame['f_px']), frame.get('dy_offset', {}) or {}


def owner_map(cam, offsets):
    # 每个像素归哪块盒子：由远到近画凸包
    moved = [dict(p, dy=p['dy'] + offsets.get('%s,%s' % (p['r'], p['k']), 0.0)) for p in items]

    def corners(p):
        return np.array([[x + p['dx'], y + p['dy'], -h + p['dz']] for x in (0, BOX_W) for y in (0, BOX_H) for h in (0, BOX_T)], float)
    rotation, _ = cv2.Rodrigues(np.asarray(cam[0], float))
    tvec = np.asarray(cam[1], float).ravel()
    order = sorted(range(len(moved)), key=lambda i: -(rotation @ corners(moved[i]).mean(0) + tvec)[2])
    owner = np.full((1080, 1920), -1, np.int32)
    for i in order:
        cv2.fillConvexPoly(owner, cv2.convexHull(P.project(cam, corners(moved[i])).astype(np.float32)).astype(np.int32), int(i))
    return owner, moved


def strip(image, cam, owner, moved, rk):
    # 校正、带通、减去每行的均值（y 向的剖面不算色带）
    index = index_of[rk]
    plate = moved[index]
    q = P.project(cam, np.stack([xs.ravel() + plate['dx'], ys.ravel() + plate['dy'], np.full(xs.size, -BOX_T + plate['dz'])], 1)).reshape(xs.shape + (2,)).astype(np.float32)
    out = cv2.remap(image, q[..., 0], q[..., 1], cv2.INTER_LINEAR)
    px = np.round(q).astype(np.int32)
    inside = (px[..., 0] >= 0) & (px[..., 0] < 1920) & (px[..., 1] >= 0) & (px[..., 1] < 1080)
    px = np.clip(px, [0, 0], [1919, 1079])
    visible = inside & (owner[px[..., 1], px[..., 0]] == index) & ~ui_map[px[..., 1], px[..., 0]]
    visible[:, :X_RANGE[0]] = False
    visible[:, X_RANGE[1]:] = False
    weight = cv2.erode(visible.astype(np.uint8), np.ones((ERODE_PX, ERODE_PX), np.uint8)).astype(np.float32)
    fine = cv2.GaussianBlur(out * weight, (0, 0), SIGMAS[0]) / np.maximum(cv2.GaussianBlur(weight, (0, 0), SIGMAS[0]), 1e-3)
    low = cv2.GaussianBlur(out * weight, (0, 0), SIGMAS[1]) / np.maximum(cv2.GaussianBlur(weight, (0, 0), SIGMAS[1]), 1e-3)
    band = fine - low
    mask = weight > 0.5
    count = mask.sum(1)
    mean = np.where(count > MIN_COUNT_ROW, (band * mask).sum(1) / np.maximum(count, 1), 0.0)
    return (band - mean[:, None]).astype(np.float32), mask & (count[:, None] > MIN_COUNT_ROW)


def orientation(band, mask):
    # 结构张量：走向相对盒面 x，y 向下为正
    gx = cv2.Sobel(band, cv2.CV_32F, 1, 0, ksize=5)
    gy = cv2.Sobel(band, cv2.CV_32F, 0, 1, ksize=5)
    jxx, jyy, jxy = (gx * gx)[mask].sum(), (gy * gy)[mask].sum(), (gx * gy)[mask].sum()
    theta = 0.5 * np.arctan2(2 * jxy, jxx - jyy)
    coherence = np.sqrt((jxx - jyy) ** 2 + 4 * jxy ** 2) / (jxx + jyy + 1e-6)
    return (np.degrees(theta) + 180.0) % 180.0 - 90.0, coherence


def correlation(a, b):
    mask = a[1] & b[1]
    if mask.sum() < MIN_COUNT_PAIR:
        return float('nan')
    return float(np.corrcoef(a[0][mask], b[0][mask])[0, 1])


def measure(path, t):
    cam, offsets = camera(t)
    owner, moved = owner_map(cam, offsets)
    image = read(path)
    return {rk: strip(image, cam, owner, moved, rk) for rk in PLATES}


if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('--film', default='reference/frames/pv_0026.png')
    parser.add_argument('--t', type=float, default=None)
    parser.add_argument('--shot', default='captures/array_0026.png')
    parser.add_argument('--out', default=None)
    args = parser.parse_args()
    film = measure(args.film, args.t)
    ours = measure(args.shot, None)
    print('盒子     原片 std 走向 一致度 | 我们 std 走向 一致度')
    for rk in PLATES:
        if film[rk][1].sum() < MIN_COUNT_PLATE or ours[rk][1].sum() < MIN_COUNT_PLATE:
            print('%-8s -' % str(rk))
            continue
        fa, fc = orientation(*film[rk])
        oa, oc = orientation(*ours[rk])
        print('%-8s %5.2f %5.1f %.2f | %5.2f %5.1f %.2f' % (str(rk), film[rk][0][film[rk][1]].std(), fa, fc, ours[rk][0][ours[rk][1]].std(), oa, oc))
    print('相邻盒子的相关（原片 | 我们）')
    for a, b in PAIRS:
        print('%s %s %.2f | %.2f' % (a, b, correlation(film[a], film[b]), correlation(ours[a], ours[b])))
    if args.out:
        rows = []
        for rk in VIEW_PLATES:
            for source in (film, ours):
                band, mask = source[rk]
                view = np.clip(128 + band * GAIN, 0, 255).astype(np.uint8)
                view[~mask] = 0
                rows.append(view[:VIEW_ROWS, X_RANGE[0]:X_RANGE[1]])
            rows.append(np.full((6, X_RANGE[1] - X_RANGE[0]), 255, np.uint8))
        ok, buf = cv2.imencode('.jpg', np.vstack(rows), [cv2.IMWRITE_JPEG_QUALITY, JPEG_QUALITY])
        open(args.out, 'wb').write(buf.tobytes())
