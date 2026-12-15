# 00:26 烘焙版的验收图，从项目根目录跑：
#   array_0026_vs.py [截图，默认 captures/array_0026.png] [上一版的截图，默认 captures/array_0026_v6.png] [输出目录，默认 captures]
# 出 array_0026_stack.jpg（上原片、下 Godot，各 1280×720）、array_0026_zoom.jpg（x 500–1000、y 300–800，×1.6，左原片右 Godot）、
# array_0026_bar.jpg（原片、上一版、这一版，x 0–640、y 540–1000，×1.5）。
import os
import sys
import numpy as np
import cv2

FILM = 'reference/frames/pv_0026.png'
STACK_SIZE = (1280, 720)
ZOOM = dict(x=(500, 1000), y=(300, 800), zoom=1.6)
BAR = dict(x=(0, 640), y=(540, 1000), zoom=1.5)
SEPARATOR_PX = 4
JPEG_QUALITY = 93


def read(path):
    return cv2.imdecode(np.fromfile(path, np.uint8), cv2.IMREAD_COLOR)


def write(path, image):
    ok, buf = cv2.imencode('.jpg', image, [cv2.IMWRITE_JPEG_QUALITY, JPEG_QUALITY])
    open(path, 'wb').write(buf.tobytes())


def crop(image, box):
    part = image[box['y'][0]:box['y'][1], box['x'][0]:box['x'][1]]
    return cv2.resize(part, None, fx=box['zoom'], fy=box['zoom'], interpolation=cv2.INTER_CUBIC)


def side_by_side(panels):
    line = np.full((panels[0].shape[0], SEPARATOR_PX, 3), 255, np.uint8)
    parts = []
    for i, panel in enumerate(panels):
        if i:
            parts.append(line)
        parts.append(panel)
    return np.hstack(parts)


shot = read(sys.argv[1] if len(sys.argv) > 1 else 'captures/array_0026.png')
previous = read(sys.argv[2] if len(sys.argv) > 2 else 'captures/array_0026_v6.png')
target = sys.argv[3] if len(sys.argv) > 3 else 'captures'
film = read(FILM)
stack = [cv2.resize(i, STACK_SIZE, interpolation=cv2.INTER_AREA) for i in (film, shot)]
write(os.path.join(target, 'array_0026_stack.jpg'), np.vstack([stack[0], np.full((SEPARATOR_PX, STACK_SIZE[0], 3), 255, np.uint8), stack[1]]))
write(os.path.join(target, 'array_0026_zoom.jpg'), side_by_side([crop(i, ZOOM) for i in (film, shot)]))
write(os.path.join(target, 'array_0026_bar.jpg'), side_by_side([crop(i, BAR) for i in (film, previous, shot)]))
