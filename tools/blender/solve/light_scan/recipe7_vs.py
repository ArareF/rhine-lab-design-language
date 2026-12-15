# 配方第七轮的验收图（docs/lab-notes/cassette-recipe7.md）。从项目根目录跑：
#   recipe7_vs.py 新配方.png 输出目录 [现在的 Godot 截图，默认 captures/array_0026.png]
# 出 full_vs.jpg（上原片、下新配方，各 1280×720）、bar_vs.jpg（原片、Godot、新配方，x 0–640、y 540–1000，×1.5）、zoom_vs.jpg（原片、新配方，x 500–1000、y 300–800，×1.6）。
# 条带 strip_*.jpg 用 plate_strips.py 出。
import os
import sys
import numpy as np
import cv2

FILM = 'reference/frames/pv_0026.png'
FULL_SIZE = (1280, 720)
BAR = dict(x=(0, 640), y=(540, 1000), zoom=1.5)
ZOOM = dict(x=(500, 1000), y=(300, 800), zoom=1.6)
SEPARATOR_PX = 4


def read(path):
    return cv2.imdecode(np.fromfile(path, np.uint8), cv2.IMREAD_COLOR)


def write(path, image):
    ok, buf = cv2.imencode('.jpg', image, [cv2.IMWRITE_JPEG_QUALITY, 93])
    open(path, 'wb').write(buf.tobytes())


def crop(image, box):
    c = image[box['y'][0]:box['y'][1], box['x'][0]:box['x'][1]]
    return cv2.resize(c, None, fx=box['zoom'], fy=box['zoom'], interpolation=cv2.INTER_CUBIC)


def vstack(panels):
    line = np.full((SEPARATOR_PX, panels[0].shape[1], 3), 255, np.uint8)
    out = []
    for i, p in enumerate(panels):
        if i:
            out.append(line)
        out.append(p)
    return np.vstack(out)


def hstack(panels):
    line = np.full((panels[0].shape[0], SEPARATOR_PX, 3), 255, np.uint8)
    out = []
    for i, p in enumerate(panels):
        if i:
            out.append(line)
        out.append(p)
    return np.hstack(out)


ours = read(sys.argv[1])
target = sys.argv[2]
godot = read(sys.argv[3] if len(sys.argv) > 3 else 'captures/array_0026.png')
film = read(FILM)
os.makedirs(target, exist_ok=True)
write(os.path.join(target, 'full_vs.jpg'), vstack([cv2.resize(i, FULL_SIZE, interpolation=cv2.INTER_AREA) for i in (film, ours)]))
write(os.path.join(target, 'bar_vs.jpg'), hstack([crop(i, BAR) for i in (film, godot, ours)]))
write(os.path.join(target, 'zoom_vs.jpg'), hstack([crop(i, ZOOM) for i in (film, ours)]))
