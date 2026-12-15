# 白玉纹的验收图：三处裁切、×2 反差，从左到右：原片 25.60 关键帧（压缩最干净的一帧）、原片 26.0、我们。从项目根目录跑：
#   raw_zoom.py [截图，默认 captures/array_0026.png] [输出，默认 captures/recipe7/raw_zoom.jpg]
import sys
import numpy as np
import cv2

FILM = ('reference/frames/pv_0025_60.png', 'reference/frames/pv_0026.png')
# x0, x1, y0, y1：板面、盒子近端那头的深色面、暗谷
CROPS = ((560, 860, 560, 760), (1000, 1300, 620, 820), (780, 1020, 330, 490))
ZOOM = 2.6
GAIN = 2.0
GAIN_BLUR_PX = 25
JPEG_QUALITY = 92
SEPARATOR_PX = 4


def read(path):
    return cv2.imdecode(np.fromfile(path, np.uint8), cv2.IMREAD_COLOR)


def crop(image, box):
    x0, x1, y0, y1 = box
    part = image[y0:y1, x0:x1].astype(np.float32)
    base = cv2.GaussianBlur(part, (0, 0), GAIN_BLUR_PX)
    part = base + (part - base) * GAIN
    return cv2.resize(np.clip(part, 0, 255).astype(np.uint8), None, fx=ZOOM, fy=ZOOM, interpolation=cv2.INTER_CUBIC)


shot = read(sys.argv[1] if len(sys.argv) > 1 else 'captures/array_0026.png')
out = sys.argv[2] if len(sys.argv) > 2 else 'captures/recipe7/raw_zoom.jpg'
sources = [read(path) for path in FILM] + [shot]
rows = []
for box in CROPS:
    panels = [crop(image, box) for image in sources]
    line = np.full((panels[0].shape[0], SEPARATOR_PX, 3), 255, np.uint8)
    row = []
    for i, panel in enumerate(panels):
        if i:
            row.append(line)
        row.append(panel)
    rows.append(np.hstack(row))
width = max(row.shape[1] for row in rows)
stack = []
for row in rows:
    stack.append(np.pad(row, ((0, 0), (0, width - row.shape[1]), (0, 0)), constant_values=255))
    stack.append(np.full((SEPARATOR_PX, width, 3), 255, np.uint8))
ok, buf = cv2.imencode('.jpg', np.vstack(stack), [cv2.IMWRITE_JPEG_QUALITY, JPEG_QUALITY])
open(out, 'wb').write(buf.tobytes())
