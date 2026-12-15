# 导光盒旁边的账：有导光盒的排，按 k、按面（正面、顶面）比亮度和 R−B，给 bake_lines_0026.json 的 gold_side 用。从项目根目录跑（26.0s 机位）：
#   gold_side.py 名字=图 [名字=图 ...]
# 每块盒子一行：原片的亮度、R−B；后面每张图和原片的差。
import os
import sys

import cv2
import numpy as np

sys.path.insert(0, os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')))
sys.dont_write_bytecode = True
import path_common as C

ROWS = (2, 0)
KS = (0, 1, 2, 3, 4, 5, -1, -2, -3)
FACES = ((2, 'front'), (0, 'top'))
ERODE_PX = 5
MIN_PIXELS = 40
FILM = 'reference/frames/pv_0026.png'


def read(path):
    return cv2.imdecode(np.fromfile(path, np.uint8), cv2.IMREAD_COLOR)[..., ::-1].astype(np.float32)


film = read(FILM)
shot = C.load_shot()
cam = (np.array(shot['rvec'], float), np.array(shot['tvec'], float), float(shot['f_px']))
labels = np.zeros((C.FRAME_H, C.FRAME_W), np.int32)
C.raster(cam, shot['plates'], labels=labels, pulled=shot['pulled'])
ui = np.zeros(labels.shape, bool)
for x0, x1, y0, y1 in C.UI_RECTS:
    ui[y0:y1, x0:x1] = True
plates = {(p['r'], p['k']): p for p in shot['plates']}
images = [item.split('=', 1) for item in sys.argv[1:]]
images = [(name, read(path)) for name, path in images]
print('盒子 面      原片 L R−B | ' + ' | '.join(name for name, _ in images))
for r in ROWS:
    for k in KS:
        if (r, k) not in plates:
            continue
        for code, face in FACES:
            m = labels == (C.plate_key_index(plates[(r, k)]) + 1) * 16 + code
            m = (cv2.erode(m.astype(np.uint8), np.ones((ERODE_PX, ERODE_PX), np.uint8)) > 0) & ~ui
            if m.sum() < MIN_PIXELS:
                continue
            a = film[m].mean(0)
            text = 'r%d k%2d %-5s %3.0f %2.0f | ' % (r, k, face, a.mean(), a[0] - a[2])
            for _, image in images:
                b = image[m].mean(0)
                text += '%+3.0f %+3.0f | ' % (b.mean() - a.mean(), (b[0] - b[2]) - (a[0] - a[2]))
            print(text)
