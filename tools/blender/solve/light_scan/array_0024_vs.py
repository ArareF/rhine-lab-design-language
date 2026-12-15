# 00:24 烘焙版（array 镜头）的验收图，从项目根目录跑（array-0024.md 阶段 B）：
#   array_0024_vs.py [截图，默认 captures/array.png] [输出目录，默认 captures/array0024]
# 出 full_vs.jpg（上原片、下这一版，全尺寸）、full_vs_960.jpg（同样，缩到 960 宽）、zoom_vs.jpg（x 500–1200、y 300–900，×1.25，左原片右这一版）、
# raw_zoom.jpg（三处裁切，×2 反差，左原片右这一版）、glow.jpg（发光列）、labels.jpg（标签）、diff.jpg（亮度差 ×3）。
import os
import sys

import cv2
import numpy as np

FILM = 'reference/frames/pv_0024.png'
SMALL_SIZE = (960, 540)
# x0, x1, y0, y1, 放大倍数
ZOOM = (500, 1200, 300, 900, 1.25)
GLOW = (100, 1150, 120, 950, 1.0)
LABELS = (1000, 1700, 480, 1000, 1.5)
# 板面（发光列右边）、中间的 V 底、右下标签那一片
RAW_CROPS = ((560, 860, 560, 760), (900, 1200, 380, 580), (1100, 1400, 700, 900))
RAW_ZOOM = 2.6
RAW_GAIN = 2.0
RAW_BLUR_PX = 25
DIFF_GAIN = 3
SEPARATOR_PX = 4
JPEG_QUALITY = 93


def read(path):
    return cv2.imdecode(np.fromfile(path, np.uint8), cv2.IMREAD_COLOR)


def write(folder, name, image):
    ok, buf = cv2.imencode('.jpg', image, [cv2.IMWRITE_JPEG_QUALITY, JPEG_QUALITY])
    with open(os.path.join(folder, name), 'wb') as fh:
        fh.write(buf.tobytes())


def side_by_side(images):
    line = np.full((images[0].shape[0], SEPARATOR_PX, 3), 255, np.uint8)
    return np.hstack((images[0], line, images[1]))


def crop(image, box):
    x0, x1, y0, y1, zoom = box
    return cv2.resize(image[y0:y1, x0:x1], None, fx=zoom, fy=zoom, interpolation=cv2.INTER_CUBIC)


def raw_crop(image, box):
    x0, x1, y0, y1 = box
    part = image[y0:y1, x0:x1].astype(np.float32)
    base = cv2.GaussianBlur(part, (0, 0), RAW_BLUR_PX)
    part = base + (part - base) * RAW_GAIN
    return cv2.resize(np.clip(part, 0, 255).astype(np.uint8), None, fx=RAW_ZOOM, fy=RAW_ZOOM, interpolation=cv2.INTER_CUBIC)


def main():
    shot = read(sys.argv[1] if len(sys.argv) > 1 else 'captures/array.png')
    folder = sys.argv[2] if len(sys.argv) > 2 else 'captures/array0024'
    os.makedirs(folder, exist_ok=True)
    film = read(FILM)
    line = np.full((SEPARATOR_PX, film.shape[1], 3), 255, np.uint8)
    write(folder, 'full_vs.jpg', np.vstack((film, line, shot)))
    small = [cv2.resize(i, SMALL_SIZE, interpolation=cv2.INTER_AREA) for i in (film, shot)]
    write(folder, 'full_vs_960.jpg', np.vstack((small[0], line[:, :SMALL_SIZE[0]], small[1])))
    write(folder, 'zoom_vs.jpg', side_by_side([crop(i, ZOOM) for i in (film, shot)]))
    write(folder, 'glow.jpg', side_by_side([crop(i, GLOW) for i in (film, shot)]))
    write(folder, 'labels.jpg', side_by_side([crop(i, LABELS) for i in (film, shot)]))
    rows = [side_by_side([raw_crop(i, box) for i in (film, shot)]) for box in RAW_CROPS]
    gap = np.full((SEPARATOR_PX, rows[0].shape[1], 3), 255, np.uint8)
    write(folder, 'raw_zoom.jpg', np.vstack([part for row in rows for part in (row, gap)][:-1]))
    diff = shot.astype(np.float32).mean(2) - film.astype(np.float32).mean(2)
    write(folder, 'diff.jpg', np.clip(128 + diff * DIFF_GAIN, 0, 255).astype(np.uint8))


main()
