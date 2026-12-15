# 配方第七轮阶段 4 的留出帧：24.0s 这一帧不参与拟合，新旧光都渲一张和原片比。从项目根目录跑：
#   hold_24.py gold  天光.exr 发光面.exr 输出.png [--strength 倍数]：发光列的亮度对原片解一个数（只看发光那几块盒子），合成无淡出的图
#   hold_24.py mask  输出.png：只有抽出盒的图（背景色上发白），给 baked_fade_fit.py 的 excluded
#   hold_24.py apply 无淡出.png 输出.png 淡出的 9 个数：套淡出（抽出盒不淡出）
#   hold_24.py vs    输出.jpg 图 图 ...：上下拼，缩到 960 宽
# 基底（EXR）由 sky_render.py --layout tools/blender/shots/0024.json --gold-k -1 --gold-rows 1,2,3 渲。发光列 24.0s 比 26s 淡很多，亮度不算配方，每个配方各解一次。
import json
import os
import sys

os.environ['OPENCV_IO_ENABLE_OPENEXR'] = '1'
import cv2
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.dont_write_bytecode = True
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.normpath(os.path.join(HERE, '..')))
import path_common as C
from recipe7_common import fade_at, to_encoded, to_linear

LAYOUT = 'tools/blender/shots/0024.json'
FILM = 'reference/frames/pv_0024.png'
GOLD_K = -1
GOLD_ROWS = (1, 2, 3)
BG = np.array((235, 230, 226), np.float32) / 255
STRENGTHS = np.linspace(0.0, 1.5, 61)
MIN_LIGHT = 1e-4
# 量发光列亮度时用的淡出（array-0024.md 主会话验收里 24.0 拟合的）
FADE_24 = dict(strength=1.0, center=[0.769, 0.252], axes=[0.323, 1.132, 0.789, 0.258], power=2.906, range=[0.090, 0.917])


def read_exr(path):
    return np.clip(cv2.imread(path, cv2.IMREAD_UNCHANGED)[..., :3], 0, None)[..., ::-1].astype(np.float32)


def read_rgb(path):
    return cv2.imdecode(np.fromfile(path, np.uint8), cv2.IMREAD_COLOR)[..., ::-1].astype(np.float32) / 255


def write(path, rgb):
    ext = os.path.splitext(path)[1]
    ok, buf = cv2.imencode(ext, np.clip(rgb[..., ::-1] * 255 + 0.5, 0, 255).astype(np.uint8))
    open(path, 'wb').write(buf.tobytes())


def labels_of():
    layout = json.load(open(LAYOUT, encoding='utf-8'))
    labels = np.zeros((C.FRAME_H, C.FRAME_W), np.int32)
    C.raster((layout['rvec'], layout['tvec'], layout['f_px']), layout['plates'], labels=labels, pulled=layout['pulled'])
    return layout, labels


def pulled_mask(labels):
    return labels // 16 == C.plate_key_index(dict(r=1, k=0)) + 1


def fade_map(p):
    yy, xx = np.mgrid[0:C.FRAME_H, 0:C.FRAME_W].astype(np.float32)
    return fade_at((xx + 0.5) / C.FRAME_W, 1 - (yy + 0.5) / C.FRAME_H, p)


def faded(light, keep, f):
    bg = to_linear(BG)
    out = bg * np.power(np.maximum(light, MIN_LIGHT) / bg, 1 - f[..., None])
    return out * (1 - keep[..., None]) + light * keep[..., None]


def main():
    mode = sys.argv[1]
    if mode == 'mask':
        _, labels = labels_of()
        keep = pulled_mask(labels)
        out = np.ones((C.FRAME_H, C.FRAME_W, 3), np.float32) * BG
        out[keep] = 1.0
        write(sys.argv[2], out)
    elif mode == 'gold':
        sky, gold = read_exr(sys.argv[2]), read_exr(sys.argv[3])
        film = read_rgb(FILM)
        layout, labels = labels_of()
        keep = pulled_mask(labels)
        f = fade_map(FADE_24)
        use = np.zeros(labels.shape, bool)
        for r in GOLD_ROWS:
            code = C.plate_key_index(dict(r=r, k=GOLD_K)) + 1
            use |= labels // 16 == code
        use = cv2.erode(use.astype(np.uint8), np.ones((3, 3), np.uint8)) > 0
        best = None
        for s in STRENGTHS:
            shown = to_encoded(faded(sky + s * gold, keep, f))
            cost = float(np.abs((shown - film)[use]).mean())
            if best is None or cost < best[0]:
                best = (cost, float(s))
        print('发光列的倍数 %.3f（%d 像素，|d| %.1f 级）' % (best[1], use.sum(), best[0] * 255))
        write(sys.argv[4], to_encoded(sky + best[1] * gold))
    elif mode == 'apply':
        v = [float(a) for a in sys.argv[4].split()]
        _, labels = labels_of()
        p = dict(strength=1.0, center=v[:2], axes=v[2:6], power=v[6], range=v[7:9])
        write(sys.argv[3], to_encoded(faded(to_linear(read_rgb(sys.argv[2])), pulled_mask(labels), fade_map(p))))
    elif mode == 'vs':
        rows = []
        for path in sys.argv[3:]:
            rows.append(cv2.resize(read_rgb(path), (960, 540), interpolation=cv2.INTER_AREA))
            rows.append(np.ones((4, 960, 3), np.float32))
        write(sys.argv[2], np.vstack(rows[:-1]))


main()
