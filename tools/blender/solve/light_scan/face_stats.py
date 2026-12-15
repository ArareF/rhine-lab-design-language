# 按面分组比颜色：顶面、近端面、正面各自的亮度分布和冷暖。全图分格看不出“哪个面差了”，这个看得出。机位和排布默认 26.0s，别的时刻给 --layout
# 用法：face_stats.py 截图.png [参考图，默认 reference/frames/pv_0026.png] [--layout 排布.json] [--ui "x0,x1,y0,y1 x0,x1,y0,y1"，默认 path_common.UI_RECTS]
import os
import sys

import numpy as np
import cv2

HERE = os.path.dirname(os.path.abspath(__file__))
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.normpath(os.path.join(HERE, '..')))
import path_common as C

FACE_NAMES = ('top', 'end', 'front')
ERODE_PX = 2
MIN_PIXELS = 200
# 区域：画面中间（淡出少）、中上方暗谷、右半边、导光条下方（x0, x1, y0, y1）
REGIONS = (('中间', 500, 1450, 300, 850), ('暗谷', 720, 1100, 330, 560), ('右半', 1100, 1700, 500, 950), ('左下', 200, 800, 700, 1000))
PERCENTILES = (5, 50, 95)


def read(path):
    return cv2.imdecode(np.fromfile(path, np.uint8), cv2.IMREAD_COLOR).astype(np.float32)


def stats(image, mask):
    pixels = image[mask]
    luma = pixels.mean(1)
    return luma.mean(), np.percentile(luma, PERCENTILES), (pixels[:, 2] - pixels[:, 0]).mean(), pixels.mean(0)[::-1]


def option(args, name, default):
    if name not in args:
        return default
    i = args.index(name)
    value = args[i + 1]
    del args[i:i + 2]
    return value


def main():
    args = sys.argv[1:]
    layout = option(args, '--layout', C.SHOT_FILE)
    ui_rects = C.parse_rects(option(args, '--ui', '')) or C.UI_RECTS
    ours = read(args[0])
    film = read(args[1] if len(args) > 1 else 'reference/frames/pv_0026.png')
    shot = C.load_shot(layout)
    cam = (shot['rvec'], shot['tvec'], shot['f_px'])
    labels = np.zeros((C.FRAME_H, C.FRAME_W), np.int32)
    C.raster(cam, shot['plates'], labels=labels, pulled=shot['pulled'])
    ui = np.zeros(labels.shape, bool)
    for x0, x1, y0, y1 in ui_rects:
        ui[y0:y1, x0:x1] = True
    kernel = np.ones((2 * ERODE_PX + 1, 2 * ERODE_PX + 1), np.uint8)
    # 按标号腐蚀：同一块盒子同一个面的连通区域才算，缝上的像素不要
    pulled_index = (C.plate_key_index(dict(r=1, k=0)) + 1) * 16
    for name, x0, x1, y0, y1 in REGIONS:
        region = np.zeros(labels.shape, bool)
        region[y0:y1, x0:x1] = True
        print('== %s x %d–%d y %d–%d ==' % (name, x0, x1, y0, y1))
        print('面     像素   原片均值 P5/P50/P95       R−B  RGB          | 我们均值 P5/P50/P95       R−B  RGB          | 对比度比 P95−P5')
        for index, face in enumerate(FACE_NAMES):
            mask = np.zeros(labels.shape, np.uint8)
            codes = labels[(labels % 16 == index) & (labels > 0)]
            selected = (labels % 16 == index) & (labels > 0) & (labels // 16 != pulled_index // 16)
            # 每块盒子的这个面分别腐蚀
            for code in np.unique(labels[selected & region]):
                piece = cv2.erode((labels == code).astype(np.uint8), kernel)
                mask |= piece
            use = (mask > 0) & region & ~ui
            if use.sum() < MIN_PIXELS:
                continue
            a, b = stats(film, use), stats(ours, use)
            print('%-5s %6d  %5.1f %3.0f/%3.0f/%3.0f  %5.1f  %3.0f,%3.0f,%3.0f | %5.1f %3.0f/%3.0f/%3.0f  %5.1f  %3.0f,%3.0f,%3.0f | %.2f' % (
                face, use.sum(), a[0], a[1][0], a[1][1], a[1][2], a[2], a[3][0], a[3][1], a[3][2],
                b[0], b[1][0], b[1][1], b[1][2], b[2], b[3][0], b[3][1], b[3][2], (b[1][2] - b[1][0]) / max(a[1][2] - a[1][0], 1e-3)))


main()
