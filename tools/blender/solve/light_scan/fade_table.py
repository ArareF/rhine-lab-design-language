# 每块盒子每个面隐含的屏幕淡出 f，按 (r, k) 列表（implied_fade.py 是按像素的）。看"最干净的区域跟着什么走"。从项目根目录跑：
#   fade_table.py 排布.json 原片.png 无淡出.png
# f = 1 − Σ(lf·ln) / Σ(ln·ln)，lf、ln 是原片、无淡出相对背景的 ln 亮度。无淡出和背景差不多的面不算。
import json
import os
import sys

import cv2
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.normpath(os.path.join(HERE, '..')))
import path_common as C

BG_RGB = (226, 230, 235)  # 8 位，BGR
FACES = ((0, 'top'), (1, 'end'), (2, 'front'))
KS = tuple(range(-14, 17))
ROWS = (-1, 0, 1, 2, 3)
ERODE_PX = 5
MIN_PIXELS = 80
MIN_DARK = -0.05


def read_linear(path):
    c = cv2.imdecode(np.fromfile(path, np.uint8), cv2.IMREAD_COLOR).astype(np.float32) / 255
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def main():
    layout = json.load(open(sys.argv[1], encoding='utf-8'))
    film, nofade = read_linear(sys.argv[2]).mean(2), read_linear(sys.argv[3]).mean(2)
    c = np.array(BG_RGB, np.float32) / 255
    bg = np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4).mean()
    cam = (np.array(layout['rvec'], float), np.array(layout['tvec'], float), float(layout['f_px']))
    labels = np.zeros((C.FRAME_H, C.FRAME_W), np.int32)
    C.raster(cam, layout['plates'], labels=labels, pulled=layout['pulled'])
    ui = np.zeros(labels.shape, bool)
    for x0, x1, y0, y1 in C.UI_RECTS:
        ui[y0:y1, x0:x1] = True
    for face, name in FACES:
        table = {}
        for p in layout['plates']:
            code = (C.plate_key_index(p) + 1) * 16 + face
            m = (cv2.erode((labels == code).astype(np.uint8), np.ones((ERODE_PX, ERODE_PX), np.uint8)) > 0) & ~ui
            if m.sum() < MIN_PIXELS:
                continue
            lf = np.log(np.maximum(film[m], 1e-4) / bg)
            ln = np.log(np.maximum(nofade[m], 1e-4) / bg)
            if ln.mean() > MIN_DARK:
                continue
            table[(p['r'], p['k'])] = 1 - (lf * ln).sum() / (ln * ln).sum()
        print('== %s 隐含 f×100（列 k，行 r）' % name)
        print('r/k ' + ' '.join('%3d' % k for k in KS))
        for r in ROWS:
            print('%3d ' % r + ' '.join(('%3.0f' % (100 * table[(r, k)])) if (r, k) in table else '  ·' for k in KS))


main()
