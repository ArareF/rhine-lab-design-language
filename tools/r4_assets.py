# R4 的本地素材：从原片帧抠科室方块、主任立绘、橙色 ∞、名牌上的深色字标。都写到 assets/local/departments/（不进仓库）。
# 用法：r4_assets.py 原片帧目录（f0001.png = 88.00s，25 fps）[科室名 ...]。R4b 在 DEPARTMENTS 里加一科。
# 坐标都是 1080p 原片的像素，时刻和版面见 docs/lab-notes/R4-departments.md。
import os
import sys

import cv2
import numpy as np

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'assets', 'local', 'departments')
FRAME_STEP = 0.04
FIRST_TIME = 88.0

# 一科一条：
#   tile：取帧时刻、方块矩形（x0, y0, x1, y1，含白描边）
#   portrait：取帧时刻（立绘全出来、INFO 板还没来）、玻璃片四角（左上、右上、右下、左下）、输出尺寸（玻璃片在面板上的宽高比）、盖着名牌要挖掉的矩形（输出图的像素）
#   mark：名牌上的深色字标（取帧时刻、四角、输出尺寸）
#   infinity：橙色 ∞（取帧时刻、矩形）
DEPARTMENTS = {
    'stru': {
        'tile': (112.0, (253, 405, 652, 692)),
        'portrait': (107.2, ((912, 178), (1382, 112), (1382, 703), (918, 678)), (1000, 1120), [(860, 0, 1000, 700)]),
        'mark': (107.2, ((1340, 386), (1484, 384), (1484, 445), (1340, 447)), (432, 183)),
        'infinity': (107.2, (1694, 424, 1842, 506)),
    },
    # 主任卡左右镜像：玻璃片、立绘在右，名牌在左，挖掉的是输出图的左上角
    'nrg': {
        'tile': (124.0, (317, 405, 716, 692)),
        'portrait': (132.6, ((1260, 160), (1830, 94), (1834, 778), (1262, 742)), (1120, 1000), [(0, 0, 235, 470)]),
        'mark': (132.6, ((845, 377), (948, 371), (948, 428), (845, 434)), (432, 240)),
        'infinity': (134.0, (1128, 436, 1252, 512)),
    },
    # 主任卡和 STRU 同侧。方块比另外几科小（暗区 388×278），含白边裁 391×281
    'orig': {
        'tile': (145.0, (338, 408, 729, 689)),
        'portrait': (150.6, ((920, 195), (1353, 138), (1350, 690), (920, 668)), (1060, 1000), [(880, 0, 1060, 560)]),
        # 兔耳朵里的白比底只暖一点点，门槛收紧，不然泛洪会钻进耳朵
        'backdrop_max_warmth': -3,
        'mark': (155.0, ((1316, 384), (1456, 378), (1456, 440), (1316, 442)), (432, 183)),
        'infinity': (155.0, (1690, 424, 1850, 512)),
    },
    # 和 NRG 同侧。∞ 上半截压在名牌下面，从名牌下沿开始抠
    'eco': {
        'tile': (170.0, (307, 405, 706, 692)),
        'portrait': (172.76, ((1276, 172), (1843, 98), (1843, 770), (1276, 740)), (1120, 970), [(0, 0, 260, 470)]),
        'mark': (178.0, ((1002, 380), (1110, 376), (1110, 436), (1002, 440)), (432, 240)),
        'infinity': (178.0, (1130, 447, 1244, 512)),
    },
    # 没有主任卡，只有方块。title：斜放的标题（取帧时刻、面板上一个矩形的屏幕四角、输出尺寸），白底上的墨
    'scien': {
        'tile': (192.0, (306, 405, 705, 692)),
        'title': (192.2, ((955.0, 330.0), (1305.0, 308.8), (1305.0, 540.0), (955.0, 540.0)), (1000, 506)),
    },
}

# 立绘的底：够亮、不偏暖（R 不比 B 大多少）。只认从四边连进来的，所以衣服里的白不会被当成底
BACKDROP_MIN_VALUE = 178
BACKDROP_MAX_WARMTH = 6
# 底的外圈再吃掉几个像素、边缘柔化：原片立绘外面有一圈白边，留一点
ALPHA_ERODE_PX = 1
ALPHA_SOFT_SIGMA = 0.9
# 深色字标、橙色 ∞：白底上的墨，亮度 / 蓝通道映射到 alpha
INK_FROM, INK_TO = 215.0, 70.0
ORANGE_FROM, ORANGE_TO = 235.0, 120.0
ORANGE_RGB = (30, 150, 245)
MARK_DARK_RGB = (22, 18, 16)
# 斜放的标题：墨比字标浅（深灰），下面压着很淡的圈，所以起点比字标低
TITLE_INK_FROM, TITLE_INK_TO = 165.0, 95.0
TITLE_INK_RGB = (62, 60, 60)


def read(frames, time):
    index = int(round((time - FIRST_TIME) / FRAME_STEP)) + 1
    return cv2.imdecode(np.fromfile(os.path.join(frames, 'f%04d.png' % index), np.uint8), cv2.IMREAD_COLOR)


def write(name, image):
    ok, data = cv2.imencode('.png', image)
    if not ok:
        raise RuntimeError('编码失败：' + name)
    with open(os.path.join(OUT, name), 'wb') as handle:
        handle.write(data.tobytes())


def rectify(frame, quad, size):
    w, h = size
    src = np.float32(quad)
    dst = np.float32([(0, 0), (w, 0), (w, h), (0, h)])
    return cv2.warpPerspective(frame, cv2.getPerspectiveTransform(src, dst), (w, h), flags=cv2.INTER_CUBIC)


def ramp(values, a, b):
    return np.clip((values.astype(np.float32) - a) / (b - a), 0.0, 1.0)


def portrait_alpha(image, max_warmth=BACKDROP_MAX_WARMTH):
    b, g, r = [image[:, :, i].astype(np.int16) for i in range(3)]
    candidate = ((image.max(axis=2) >= BACKDROP_MIN_VALUE) & (r - b <= max_warmth)).astype(np.uint8)
    h, w = candidate.shape
    # 只算从左、上、右三边连进来的（下边是身子切断的地方）
    count, labels = cv2.connectedComponents(candidate, connectivity=4)
    border = np.concatenate([labels[0, :], labels[:, 0], labels[:, -1]])
    keep = np.isin(labels, np.unique(border[border > 0]))
    backdrop = cv2.dilate(keep.astype(np.uint8), np.ones((3, 3), np.uint8), iterations=ALPHA_ERODE_PX)
    alpha = cv2.GaussianBlur((1 - backdrop).astype(np.float32), (0, 0), ALPHA_SOFT_SIGMA)
    return (alpha * 255).astype(np.uint8)


def build(frames, name, spec):
    time, (x0, y0, x1, y1) = spec['tile']
    write('tile_%s.png' % name, read(frames, time)[y0:y1, x0:x1])

    if 'title' in spec:
        time, quad, size = spec['title']
        gray = cv2.cvtColor(rectify(read(frames, time), quad, size), cv2.COLOR_BGR2GRAY)
        alpha = (ramp(gray, TITLE_INK_FROM, TITLE_INK_TO) * 255).astype(np.uint8)
        solid = np.full(alpha.shape + (3,), TITLE_INK_RGB, np.uint8)
        write('title_%s.png' % name, np.dstack([solid, alpha]))

    # 没有主任卡的科（SCIEN）到这里就完了
    if 'portrait' not in spec:
        return

    time, quad, size, blanks = spec['portrait']
    image = rectify(read(frames, time), quad, size)
    alpha = portrait_alpha(image, spec.get('backdrop_max_warmth', BACKDROP_MAX_WARMTH))
    for (bx0, by0, bx1, by1) in blanks:
        alpha[by0:by1, bx0:bx1] = 0
    write('portrait_%s.png' % name, np.dstack([image, alpha]))

    time, quad, size = spec['mark']
    gray = cv2.cvtColor(rectify(read(frames, time), quad, size), cv2.COLOR_BGR2GRAY)
    alpha = (ramp(gray, INK_FROM, INK_TO) * 255).astype(np.uint8)
    solid = np.full(alpha.shape + (3,), MARK_DARK_RGB, np.uint8)
    write('mark_dark_%s.png' % name, np.dstack([solid, alpha]))

    time, (x0, y0, x1, y1) = spec['infinity']
    blue = read(frames, time)[y0:y1, x0:x1, 0]
    alpha = (ramp(blue, ORANGE_FROM, ORANGE_TO) * 255).astype(np.uint8)
    solid = np.full(alpha.shape + (3,), ORANGE_RGB, np.uint8)
    write('infinity_%s.png' % name, np.dstack([solid, alpha]))


def main():
    frames = sys.argv[1]
    names = sys.argv[2:] or list(DEPARTMENTS)
    os.makedirs(OUT, exist_ok=True)
    for name in names:
        build(frames, name, DEPARTMENTS[name])


if __name__ == '__main__':
    main()
