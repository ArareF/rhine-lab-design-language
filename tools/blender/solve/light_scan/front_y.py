# 正面沿 y 的渐变：几块盒子、盒长中段，y 从 20 到看得到的地方（暗谷的盒子 y>≈180 已经是下一块的顶面，这里按遮挡截断），每隔 30 PC 的中值亮度，加 R−B。从项目根目录跑（26.0s 机位）：
#   front_y.py 图 [图 ...] [--layout 排布.json] [--ui "x0,x1,y0,y1 ..."] [--plates "1,2 1,3"] [--y-max 180]：默认 26.0s 的机位、UI、这几块盒子
import os
import sys

import cv2
import numpy as np

sys.path.insert(0, os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')))
sys.dont_write_bytecode = True
import path_common as P

PLATES = ((1, 2), (1, 3), (1, 4), (1, 5), (2, 3), (2, 4), (2, 5), (2, 6), (0, 6))
X_RANGE = (800, 2200)
Y_STEP = 30
Y_MAX = 180
MARGIN_PC = 8


def read(path):
    return cv2.imdecode(np.fromfile(path, np.uint8), cv2.IMREAD_COLOR)[..., ::-1].astype(np.float32)


def option(args, name, default):
    if name not in args:
        return default
    i = args.index(name)
    value = args[i + 1]
    del args[i:i + 2]
    return value


args = sys.argv[1:]
shot = P.load_shot(option(args, '--layout', P.SHOT_FILE))
ui_rects = P.parse_rects(option(args, '--ui', '')) or P.UI_RECTS
plate_text = option(args, '--plates', None)
if plate_text:
    PLATES = [tuple(int(v) for v in item.split(',')) for item in plate_text.split()]
Y_MAX = int(option(args, '--y-max', Y_MAX))
cam = (shot['rvec'], shot['tvec'], shot['f_px'])
labels = np.zeros((P.FRAME_H, P.FRAME_W), np.int32)
P.raster(cam, shot['plates'], labels=labels, pulled=shot['pulled'])
plates = {(p['r'], p['k']): p for p in shot['plates']}
ui = np.zeros(labels.shape, bool)
for x0, x1, y0, y1 in ui_rects:
    ui[y0:y1, x0:x1] = True
images = [(os.path.basename(path), read(path)) for path in args]
ys = np.arange(20, Y_MAX, Y_STEP)
print('盒子   y:      ' + ' '.join('%7d' % y for y in ys) + '  | 末−初')
for rk in PLATES:
    plate = plates[rk]
    code = (P.plate_key_index(dict(r=rk[0], k=rk[1])) + 1) * 16 + 2  # 正面
    for name, image in images:
        row, warm = [], []
        for y in ys:
            xs = np.arange(X_RANGE[0], X_RANGE[1], 8.0)
            q = P.project(cam, np.stack((xs + plate['dx'], np.full(xs.size, y + plate['dy']), np.full(xs.size, plate['dz'] - 150.0)), 1))
            px = np.round(q).astype(np.int32)
            good = (px[:, 0] >= 0) & (px[:, 0] < P.FRAME_W) & (px[:, 1] >= 0) & (px[:, 1] < P.FRAME_H)
            good[good] &= (labels[px[good, 1], px[good, 0]] == code) & ~ui[px[good, 1], px[good, 0]]
            if good.sum() < 30:
                row.append(None)
                continue
            v = image[px[good, 1], px[good, 0]]
            row.append(np.median(v.mean(1)))
            warm.append(np.median(v[:, 0] - v[:, 2]))
        known = [a for a in row if a is not None]
        text = ' '.join('%7.0f' % a if a is not None else '      .' for a in row)
        print('%-7s %-18s %s  | %+.0f R−B %.0f→%.0f' % (str(rk), name[:18], text, known[-1] - known[0] if len(known) > 1 else 0, warm[0] if warm else 0, warm[-1] if warm else 0))
