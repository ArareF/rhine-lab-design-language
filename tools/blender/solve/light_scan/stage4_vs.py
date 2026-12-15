# 配方第七轮的三联对比图。从项目根目录跑：
#   stage4_vs.py 上一版.png 这一版.png 输出目录 [--labels 上一版的字 这一版的字]
# 出 full_vs.jpg（上原片、中上一版、下这一版，各 960×540）和 zoom_vs.jpg（x 500–1000、y 300–800，×1.25，左原片、中上一版、右这一版）。
# 不给 --labels 时按阶段 4 写：这一版是 Cycles 真渲加离线淡出，没有线、没有顶面剖面、没有色带。
import os
import sys

import cv2
import numpy as np

FILM = 'reference/frames/pv_0026.png'
FULL_SIZE = (960, 540)
ZOOM = dict(x=(500, 1000), y=(300, 800), zoom=1.25)
SEPARATOR_PX = 4
JPEG_QUALITY = 93
NEW_LABEL = 'new light: Cycles + offline fade, NO lines, NO top profile, NO grain'
GODOT_LABEL = 'current Godot (with lines, top profile, grain)'


def read(path):
    return cv2.imdecode(np.fromfile(path, np.uint8), cv2.IMREAD_COLOR)


def tag(image, text):
    cv2.putText(image, text, (8, image.shape[0] - 9), cv2.FONT_HERSHEY_SIMPLEX, 0.45, (255, 255, 255), 2, cv2.LINE_AA)
    cv2.putText(image, text, (8, image.shape[0] - 9), cv2.FONT_HERSHEY_SIMPLEX, 0.45, (40, 40, 40), 1, cv2.LINE_AA)
    return image


def write(path, image):
    ok, buf = cv2.imencode('.jpg', image, [cv2.IMWRITE_JPEG_QUALITY, JPEG_QUALITY])
    open(path, 'wb').write(buf.tobytes())


args = sys.argv[1:]
if '--labels' in args:
    i = args.index('--labels')
    GODOT_LABEL, NEW_LABEL = args[i + 1], args[i + 2]
    del args[i:i + 3]
godot, new, out = read(args[0]), read(args[1]), args[2]
film = read(FILM)
small = [cv2.resize(i, FULL_SIZE, interpolation=cv2.INTER_AREA) for i in (film, godot, new)]
small[1] = tag(small[1], GODOT_LABEL)
small[2] = tag(small[2], NEW_LABEL)
line = np.full((SEPARATOR_PX, FULL_SIZE[0], 3), 255, np.uint8)
write(os.path.join(out, 'full_vs.jpg'), np.vstack((small[0], line, small[1], line, small[2])))
x0, x1 = ZOOM['x']
y0, y1 = ZOOM['y']
crops = [cv2.resize(i[y0:y1, x0:x1], None, fx=ZOOM['zoom'], fy=ZOOM['zoom'], interpolation=cv2.INTER_CUBIC) for i in (film, godot, new)]
crops[1] = tag(crops[1], GODOT_LABEL)
crops[2] = tag(crops[2], NEW_LABEL)
bar = np.full((crops[0].shape[0], SEPARATOR_PX, 3), 255, np.uint8)
write(os.path.join(out, 'zoom_vs.jpg'), np.hstack((crops[0], bar, crops[1], bar, crops[2])))
