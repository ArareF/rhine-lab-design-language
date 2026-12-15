# ECO 的水花：从原片抠透明液体的「透过率 + 高光 + 厚度」，写到 assets/local/departments/（不进仓库）。再画一张后面的板上的蜂窝（程序画的）。
# 用法：r4_eco_water.py 原片帧目录（f0001.png = 158.00s，25 fps）。方案和坐标见 docs/lab-notes/R4-eco.md。
# 抠法：同一块面板在物体淡出之后有一帧空板（168.68s）。把两帧按面板的推近对齐，I / 空板 就是这一点的透过率（比空板亮的部分是高光）。这样背景里的蜂窝、明暗都消掉了，只剩水。
# 每张图：R 透过率（显示线性值），G 高光（显示线性值 × HIGHLIGHT_CODE），B 厚度（剪影的距离场鼓起来，算折射用）。
import os
import sys

import cv2
import numpy as np

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'assets', 'local', 'departments')
FRAME_STEP = 0.04
FIRST_TIME = 158.0

# 和 lab/departments/eco.gd 的 object_ref、drift_ref、drift_per_sec 一致
REF_TIME = 166.0
DRIFT_REF = 169.2
DRIFT_PER_SEC = 0.0024
DRIFT_PIVOT = np.array([810.0, 540.0])
CLEAN_TIME = 168.68
CLEAN_MEDIAN_PX = 15
# 水花所在的屏幕范围（x0, y0, x1, y1），object_eco 的贴片就是这么大
ROI = (1080, 170, 1620, 740)
KEY_TIMES = [163.56, 163.8, 164.2, 164.6, 165.0, 165.4, 165.8, 166.2, 166.6, 167.0, 167.4, 167.96]

HIGHLIGHT_CODE = 3.0
# 和空板差这么多以内（sRGB 色阶）算压缩噪声
NOISE_FROM, NOISE_TO = 3.0, 7.0
# 比空板暗这么多算水（sRGB 色阶）；比空板亮这么多、又成大片的算过曝的水
WATER_DIP_LEVEL = 6.0
BLOWN_LEVEL = 14.0
WATER_GROW_PX = 5
# 算线条（引线、圆点）的亮度上限（sRGB 色阶），水里最暗的纹比它亮
PRINT_DARK = 95
PRINT_DARK_GROW = 2
# 剪影鼓起来的宽度（px）
THICK_REACH_PX = 16.0
MIN_SPECK_PX = 14
CLOSE_PX = 9
FILL_HOLE_PX = 1500

# 盖在水上的印刷，抠的时候按没有处理（都是 ref 时刻的屏幕坐标）
# EVOLUTION 黑条和进度条挡着水的尾巴。揭开的时候它们还没来，尾巴要露出来，所以这一块用它们来之前（163.32s）的水补
EVOLUTION_RECT = (1495, 380, 1760, 482)
EVOLUTION_FILL_TIME = 163.32
COVER_RECTS = [
    (1000, 240, 1212, 304),  # SECTION PROFILE 小条
    (1000, 612, 1172, 760),  # ENVIRONMENT
    (1165, 385, 1250, 416),  # 模糊的 001
    (1500, 690, 1760, 760),  # 波纹
    (1560, 190, 1820, 300),  # 右上角两条
]
# 引线两头的白圈从 164.64 开始盖在水上。这两块用白圈来之前那一张的水补上（水变得慢，接缝又被白圈挡着）
COVER_DISCS = [((1475.0, 425.0), 62.0), ((1185.0, 655.0), 62.0)]
DISC_FILL_TIME = 164.6
SUN_DISC = ((1035, 520), 70)  # 太阳圈
BLUR_LEADER = ((1092, 478), (1168, 400), 28)  # 太阳圈到模糊 001 的灰线

# ---- 蜂窝：屏幕上是正六边形（不跟面板透视），平顶，这些都是 168.68s 量的 ----
HEX_RADIUS_PX = 40.0
HEX_ORIGIN = (1640.0, 313.0)
HEX_FROM, HEX_TO, HEX_H = (1043.0, 60.0), (1890.0, 60.0), 960.0
HEX_LINE_PX = 3.0
# 面板的摆放，和 lab/department_section.gd 相同。蜂窝画在后面的板（z = -2.6）的 1 倍时刻
STACK_ORIGIN = np.array([3.776, 5.009, 0.0])
STACK_YAW = np.radians(-39.92)
CAMERA = np.array([0.0, 5.0, 34.37])
FRAME_HEIGHT = 12.79
BACK_Z = -2.6
HEX_PIXELS_PER_UNIT = 130.0
HEX_SEED = 4


def read(frames, time):
    index = int(round((time - FIRST_TIME) / FRAME_STEP)) + 1
    return cv2.imdecode(np.fromfile(os.path.join(frames, 'f%04d.png' % index), np.uint8), cv2.IMREAD_COLOR)


def write(name, image):
    ok, data = cv2.imencode('.png', image)
    if not ok:
        raise RuntimeError('编码失败：' + name)
    with open(os.path.join(OUT, name), 'wb') as handle:
        handle.write(data.tobytes())


def to_linear(image):
    c = image.astype(np.float32) / 255.0
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def align(image, time):
    # 面板以 DRIFT_PIVOT 为中心放大。换算到 REF_TIME 那一刻
    ratio = (1.0 + DRIFT_PER_SEC * (REF_TIME - DRIFT_REF)) / (1.0 + DRIFT_PER_SEC * (time - DRIFT_REF))
    matrix = np.float32([[ratio, 0.0, DRIFT_PIVOT[0] * (1.0 - ratio)], [0.0, ratio, DRIFT_PIVOT[1] * (1.0 - ratio)]])
    return cv2.warpAffine(image, matrix, (image.shape[1], image.shape[0]), flags=cv2.INTER_CUBIC, borderMode=cv2.BORDER_REPLICATE)


def cover_mask(shape, time, evolution=True):
    mask = np.zeros(shape, np.uint8)
    if evolution:
        x0, y0, x1, y1 = EVOLUTION_RECT
        mask[y0:y1, x0:x1] = 1
    for (x0, y0, x1, y1) in COVER_RECTS:
        mask[y0:y1, x0:x1] = 1
    a, b, width = BLUR_LEADER
    cv2.line(mask, a, b, 1, width)
    cv2.circle(mask, SUN_DISC[0], SUN_DISC[1], 1, -1)
    return mask


def extract(frames, clean, clean_raw, time, evolution=True):
    frame = align(read(frames, time), time)
    # 线条（引线、圆点）是深色细东西：补掉，水从两边接上
    dark = (cv2.cvtColor(frame, cv2.COLOR_BGR2GRAY) < PRINT_DARK).astype(np.uint8)
    dark = cv2.dilate(dark, np.ones((3, 3), np.uint8), iterations=PRINT_DARK_GROW)
    frame = cv2.inpaint(frame, dark, 4, cv2.INPAINT_TELEA)
    cover = cv2.GaussianBlur(cover_mask(frame.shape[:2], time, evolution).astype(np.float32), (0, 0), 1.5)

    delta = frame.astype(np.float32).mean(axis=2) - clean.astype(np.float32).mean(axis=2)
    # 哪里是水：比空板暗的地方成片（蜂窝线只会比空板亮，所以这里进不来），加上大块过曝的地方。水的亮边、细丝都贴着它们，往外留几个像素
    dip = cv2.morphologyEx((delta < -WATER_DIP_LEVEL).astype(np.uint8), cv2.MORPH_OPEN, np.ones((2, 2), np.uint8))
    blown = cv2.morphologyEx((delta > BLOWN_LEVEL).astype(np.uint8), cv2.MORPH_OPEN, np.ones((5, 5), np.uint8))
    seed = ((dip | blown) > 0).astype(np.uint8)
    seed = (seed * (cover < 0.5)).astype(np.uint8)
    count, labels, stats, _ = cv2.connectedComponentsWithStats(seed, connectivity=8)
    for label in range(1, count):
        if stats[label, cv2.CC_STAT_AREA] < MIN_SPECK_PX:
            seed[labels == label] = 0
    near = cv2.dilate(seed, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (2 * WATER_GROW_PX + 1, 2 * WATER_GROW_PX + 1)))
    keep = np.clip((np.abs(delta) - NOISE_FROM) / (NOISE_TO - NOISE_FROM), 0.0, 1.0) * (1.0 - cover) * cv2.GaussianBlur(near.astype(np.float32), (0, 0), 1.0)

    now = to_linear(frame).mean(axis=2)
    empty = to_linear(clean).mean(axis=2)
    transmit = 1.0 - (1.0 - np.clip(now / np.maximum(empty, 1e-3), 0.0, 1.0)) * keep
    # 高光对着没抹蜂窝的空板算：贴着水的蜂窝线不算高光
    highlight = np.clip(now - np.maximum(empty, to_linear(clean_raw).mean(axis=2)), 0.0, 1.0) * keep

    # 厚度只认水本身。小洞（水里透明的地方）补上，环中间的大洞、盖着印刷的地方不补
    solid = cv2.morphologyEx(seed, cv2.MORPH_CLOSE, np.ones((CLOSE_PX, CLOSE_PX), np.uint8))
    count, labels, stats, _ = cv2.connectedComponentsWithStats(1 - solid, connectivity=4)
    for label in range(1, count):
        if stats[label, cv2.CC_STAT_AREA] < FILL_HOLE_PX:
            solid[labels == label] = 1
    reach = np.clip(cv2.distanceTransform(solid, cv2.DIST_L2, 5) / THICK_REACH_PX, 0.0, 1.0)
    thick = np.sqrt(np.clip(1.0 - (1.0 - reach) ** 2, 0.0, 1.0))

    x0, y0, x1, y1 = ROI
    # BGR：B 厚度，G 高光，R 透过率
    packed = np.dstack([thick, np.clip(highlight * HIGHLIGHT_CODE, 0.0, 1.0), transmit])[y0:y1, x0:x1]
    return (packed * 255.0 + 0.5).astype(np.uint8), to_linear(frame)[y0:y1, x0:x1], to_linear(clean)[y0:y1, x0:x1], transmit[y0:y1, x0:x1]


def disc_fill(packed, earlier):
    x0, y0, x1, y1 = ROI
    mask = np.zeros((y1 - y0, x1 - x0), np.uint8)
    for (center, radius) in COVER_DISCS:
        cv2.circle(mask, (int(center[0]) - x0, int(center[1]) - y0), int(radius), 1, -1)
    soft = cv2.GaussianBlur(mask.astype(np.float32), (0, 0), 3.0)[:, :, None]
    return (packed * (1.0 - soft) + earlier * soft + 0.5).astype(np.uint8)


def rect_fill(packed, patch):
    x0, y0, x1, y1 = ROI
    rx0, ry0, rx1, ry1 = EVOLUTION_RECT
    mask = np.zeros((y1 - y0, x1 - x0), np.float32)
    mask[max(ry0 - y0, 0):ry1 - y0, max(rx0 - x0, 0):rx1 - x0] = 1.0
    soft = cv2.GaussianBlur(mask, (0, 0), 3.0)[:, :, None]
    return (packed * (1.0 - soft) + patch * soft + 0.5).astype(np.uint8)


def screen_to_local(screen):
    # lab/department_section.gd 的 screen_to_local，时刻取 1 倍
    cos_yaw, sin_yaw = np.cos(STACK_YAW), np.sin(STACK_YAW)
    basis_x = np.array([cos_yaw, 0.0, -sin_yaw])
    basis_z = np.array([sin_yaw, 0.0, cos_yaw])
    tan_half = FRAME_HEIGHT * 0.5 / CAMERA[2]
    ray = np.array([(screen[0] / 1920.0 * 2.0 - 1.0) * tan_half * 1920.0 / 1080.0, (1.0 - screen[1] / 1080.0 * 2.0) * tan_half, -1.0])
    point = STACK_ORIGIN + basis_z * BACK_Z
    hit = CAMERA + ray * (np.dot(point - CAMERA, basis_z) / np.dot(ray, basis_z))
    offset = hit - STACK_ORIGIN
    return np.array([np.dot(offset, basis_x), offset[1]])


def hex_sheet():
    # 版面上的矩形和 department_section._rect 的算法一样
    a = screen_to_local(HEX_FROM)
    b = np.array([screen_to_local(HEX_TO)[0], screen_to_local((HEX_FROM[0], HEX_FROM[1] + HEX_H))[1]])
    left, right = min(a[0], b[0]), max(a[0], b[0])
    bottom, top = min(a[1], b[1]), max(a[1], b[1])
    size = (int((right - left) * HEX_PIXELS_PER_UNIT), int((top - bottom) * HEX_PIXELS_PER_UNIT))
    sampling = 2
    canvas = np.zeros((size[1] * sampling, size[0] * sampling), np.uint8)

    def to_image(screen):
        local = screen_to_local(screen)
        return ((local[0] - left) * HEX_PIXELS_PER_UNIT * sampling, (top - local[1]) * HEX_PIXELS_PER_UNIT * sampling)

    rng = np.random.default_rng(HEX_SEED)
    step_x = HEX_RADIUS_PX * 1.5
    step_y = HEX_RADIUS_PX * np.sqrt(3.0)
    line = int(round(HEX_LINE_PX * sampling))
    for column in range(-12, 8):
        for row in range(-6, 12):
            cx = HEX_ORIGIN[0] + column * step_x
            cy = HEX_ORIGIN[1] + (row + (column % 2) * 0.5) * step_y
            if not (HEX_FROM[0] < cx < HEX_TO[0] + 60.0 and -40.0 < cy < 1040.0):
                continue
            # 右半边几乎都有，往左越来越稀，左上、左下没有
            near = np.clip((cx - 1220.0) / 300.0, 0.0, 1.0)
            if rng.random() > 0.08 + 0.92 * near:
                continue
            value = int(255 * (0.45 + 0.55 * rng.random()) * (0.5 + 0.5 * near))
            corners = [(cx + HEX_RADIUS_PX * np.cos(np.radians(60.0 * k)), cy + HEX_RADIUS_PX * np.sin(np.radians(60.0 * k))) for k in range(6)]
            points = np.array([to_image(p) for p in corners], np.float32).round().astype(np.int32)
            cv2.polylines(canvas, [points], True, value, line, cv2.LINE_AA)
    alpha = cv2.resize(canvas, size, interpolation=cv2.INTER_AREA)
    write('hex_eco.png', np.dstack([np.full(alpha.shape, 255, np.uint8)] * 3 + [alpha]))


def main():
    frames = sys.argv[1]
    os.makedirs(OUT, exist_ok=True)
    # 空板上的蜂窝线抹掉：水挡住了蜂窝，不抹的话透过率里会留下蜂窝的暗影。水外面的蜂窝线差得小又细，extract 里滤掉
    clean_raw = align(read(frames, CLEAN_TIME), CLEAN_TIME)
    clean = cv2.medianBlur(clean_raw, CLEAN_MEDIAN_PX)
    sum_x = np.zeros(3)
    sum_w = 0.0
    before_discs = None
    tail = extract(frames, clean, clean_raw, EVOLUTION_FILL_TIME, evolution=False)[0]
    for i, time in enumerate(KEY_TIMES):
        packed, now, empty, transmit = extract(frames, clean, clean_raw, time)
        if time > DISC_FILL_TIME:
            packed = disc_fill(packed, before_discs)
        elif time == DISC_FILL_TIME:
            before_discs = packed
        packed = rect_fill(packed, tail)
        write('water_eco_%02d.png' % i, packed)
        # 液体的颜色：每个通道的吸收和亮度吸收的比（比尔定律的系数）
        body = (transmit > 0.45) & (transmit < 0.9)
        ratio = np.clip(now / np.maximum(empty, 1e-3), 0.05, 1.0)
        tau = -np.log(ratio[body])
        tau_luma = -np.log(transmit[body])[:, None]
        sum_x += (tau * tau_luma).sum(axis=0)
        sum_w += float((tau_luma * tau_luma).sum())
    print('吸收系数 BGR：', (sum_x / sum_w).round(3))
    hex_sheet()


if __name__ == '__main__':
    main()
