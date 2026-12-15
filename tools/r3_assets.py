# R3 的本地素材：从原片帧抠剪影、科室字标、深色照片底，画 ∞ 标和卡片正面印刷。都写到 assets/local/index_founder/（不进仓库）。
# 用法：r3_assets.py 原片帧目录（f0001.png = 53.00s，25 fps）
# 坐标都是 1080p 原片的像素，时刻和版面见 docs/lab-notes/R3-index-founder.md。
import json
import os
import sys

import cv2
import numpy as np

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'assets', 'local', 'index_founder')
FRAME_STEP = 0.04
FIRST_TIME = 53.0
MARK_UPSCALE = 2
# 字标：名字 → [取帧时刻, 字的矩形, 方块中心, 去歪的角度（度，屏幕上逆时针为正）, 深字还是白字]
MARKS = {
    'def': (62.0, (188, 388, 316, 462), (252, 420), 0.0, 'dark'),
    'hri': (62.0, (441, 424, 562, 500), (501, 458), 0.0, 'dark'),
    'bsn': (62.0, (505, 526, 685, 623), (595, 565), 0.0, 'dark'),
    'eng': (62.0, (283, 670, 452, 770), (367, 715), 4.5, 'light'),
    'stru': (62.0, (1270, 372, 1432, 447), (1351, 410), -3.0, 'dark'),
    'scien': (62.0, (1640, 385, 1825, 452), (1737, 418), 0.0, 'dark'),
    'orig': (62.0, (1437, 508, 1660, 605), (1547, 555), 0.0, 'dark'),
    'nrg': (62.0, (1338, 632, 1475, 698), (1405, 662), 0.0, 'dark'),
    'eco': (62.0, (1573, 724, 1707, 790), (1640, 758), 0.0, 'light'),
    'cmpt': (78.0, (262, 362, 603, 578), (434, 460), 0.0, 'light'),
}
# 深字：RGB 最大分量（橙色、灰内块都很亮，不会混进来）
DARK_FROM, DARK_TO = 175.0, 60.0
# 白字：灰度
LIGHT_FROM, LIGHT_TO = 95.0, 215.0
MARK_DARK_RGB = (10, 8, 6)
MARK_LIGHT_RGB = (252, 252, 252)

# 剪影：取帧时刻（名牌已到位、卡片还没来）、屏蔽的矩形、字幕带（用上下两行插值补）
SILHOUETTE_TIME = 67.92
SILHOUETTE_BLANKS = [(0, 0, 505, 1080), (1285, 640, 1920, 775), (1500, 900, 1920, 1080)]
CAPTION_BAND = (1018, 1058)
SILHOUETTE_PAD_BOTTOM = 240
SILHOUETTE_FROM, SILHOUETTE_TO = 205.0, 130.0
SILHOUETTE_COLOR_SIGMA = 14.0
SILHOUETTE_UPSCALE = 2

# 深色照片底：科室卡的矩形、算作字（要修掉）的亮度阈值
PHOTO_TIME = 78.0
PHOTO_RECT = (226, 310, 644, 608)
PHOTO_MASK_LEVEL = 105
PHOTO_MASK_GROW = 13
PHOTO_FILL_SIGMA = 26.0

SUPERSAMPLE = 4
# ∞ 标（量自名牌上的标）：两环圆心距的一半 ÷ 环半径、线从环上离开的角度、右环的缺口、交叉后短线伸出去多远（÷ 环半径）
INFINITY_SPAN = 1.45
INFINITY_TANGENT_DEG = 46.0
INFINITY_GAP_DEG = 22.0
INFINITY_STUB = 0.28
# 字幕的横向范围，只修这一段，其余保留原来的下摆
CAPTION_X = (780, 1155)


def read_frame(frames, t):
    n = int(round((t - FIRST_TIME) / FRAME_STEP)) + 1
    return cv2.imdecode(np.fromfile(os.path.join(frames, 'f%04d.png' % n), np.uint8), cv2.IMREAD_COLOR)


def write(name, image):
    os.makedirs(OUT, exist_ok=True)
    ok, data = cv2.imencode('.png', image)
    assert ok, name
    data.tofile(os.path.join(OUT, name))


def extract_mark(frames, name, spec):
    t, rect, center, angle, kind = spec
    image = read_frame(frames, t).astype(np.float32)
    if angle != 0.0:
        # 把字摆正：绕字的中心转回去
        cx, cy = (rect[0] + rect[2]) * 0.5, (rect[1] + rect[3]) * 0.5
        matrix = cv2.getRotationMatrix2D((cx, cy), -angle, 1.0)
        image = cv2.warpAffine(image, matrix, (image.shape[1], image.shape[0]), flags=cv2.INTER_CUBIC)
    crop = image[rect[1]:rect[3], rect[0]:rect[2]]
    crop = cv2.resize(crop, None, fx=MARK_UPSCALE, fy=MARK_UPSCALE, interpolation=cv2.INTER_CUBIC)
    if kind == 'dark':
        value = crop.max(axis=2)
        alpha = np.clip((DARK_FROM - value) / (DARK_FROM - DARK_TO), 0.0, 1.0)
        rgb = MARK_DARK_RGB
    else:
        value = cv2.cvtColor(crop, cv2.COLOR_BGR2GRAY)
        alpha = np.clip((value - LIGHT_FROM) / (LIGHT_TO - LIGHT_FROM), 0.0, 1.0)
        rgb = MARK_LIGHT_RGB
    out = np.zeros(crop.shape[:2] + (4,), np.uint8)
    out[..., 0], out[..., 1], out[..., 2] = rgb[2], rgb[1], rgb[0]
    out[..., 3] = (alpha * 255.0 + 0.5).astype(np.uint8)
    write('mark_%s.png' % name, out)
    size = (rect[2] - rect[0], rect[3] - rect[1])
    offset = ((rect[0] + rect[2]) * 0.5 - center[0], (rect[1] + rect[3]) * 0.5 - center[1])
    return {'size': size, 'offset': offset}


def extract_silhouette(frames):
    image = read_frame(frames, SILHOUETTE_TIME).astype(np.float32)
    gray = cv2.cvtColor(image, cv2.COLOR_BGR2GRAY)
    alpha = np.clip((SILHOUETTE_FROM - gray) / (SILHOUETTE_FROM - SILHOUETTE_TO), 0.0, 1.0)
    for x0, y0, x1, y1 in SILHOUETTE_BLANKS:
        alpha[y0:y1, x0:x1] = 0.0
    # 字幕盖住的那几行：用上下两行插值
    top, bottom = CAPTION_BAND
    x0, x1 = CAPTION_X
    for y in range(top, bottom):
        w = (y - top + 1) / (bottom - top + 1)
        alpha[y, x0:x1] = alpha[top - 1, x0:x1] * (1.0 - w) + alpha[bottom, x0:x1] * w
        image[y, x0:x1] = image[top - 1, x0:x1] * (1.0 - w) + image[bottom, x0:x1] * w
    # 往下补：腿伸出画面，放大以后不能露底
    alpha = np.vstack([alpha, np.repeat(alpha[-1:], SILHOUETTE_PAD_BOTTOM, axis=0)])
    image = np.vstack([image, np.repeat(image[-1:], SILHOUETTE_PAD_BOTTOM, axis=0)])
    # 颜色只留低频（半透明的手、发梢偏亮的那层），网点在着色器里画
    inside = (alpha > 0.9).astype(np.float32)
    weight = cv2.GaussianBlur(inside, (0, 0), SILHOUETTE_COLOR_SIGMA) + 1e-4
    color = cv2.GaussianBlur(image * inside[..., None], (0, 0), SILHOUETTE_COLOR_SIGMA) / weight[..., None]
    alpha = cv2.resize(alpha, None, fx=SILHOUETTE_UPSCALE, fy=SILHOUETTE_UPSCALE, interpolation=cv2.INTER_CUBIC)
    alpha = np.clip((alpha - 0.5) * 1.6 + 0.5, 0.0, 1.0)
    color = cv2.resize(color, (alpha.shape[1], alpha.shape[0]), interpolation=cv2.INTER_LINEAR)
    out = np.dstack([np.clip(color, 0, 255), alpha * 255.0]).astype(np.uint8)
    write('silhouette.png', out)


def extract_photo(frames):
    image = read_frame(frames, PHOTO_TIME)
    x0, y0, x1, y1 = PHOTO_RECT
    crop = image[y0:y1, x0:x1]
    gray = cv2.cvtColor(crop, cv2.COLOR_BGR2GRAY)
    mask = (gray > PHOTO_MASK_LEVEL).astype(np.uint8) * 255
    mask = cv2.dilate(mask, np.ones((PHOTO_MASK_GROW, PHOTO_MASK_GROW), np.uint8))
    # 字盖住的地方用周围的低频补（不用 inpaint：会把字边的亮色拖进来），颗粒从没修过的地方借
    keep = (mask == 0).astype(np.float32)
    image_f = crop.astype(np.float32)
    weight = cv2.GaussianBlur(keep, (0, 0), PHOTO_FILL_SIGMA) + 1e-4
    low = cv2.GaussianBlur(image_f * keep[..., None], (0, 0), PHOTO_FILL_SIGMA) / weight[..., None]
    noise = image_f - cv2.GaussianBlur(image_f, (0, 0), 2.0)
    rng = np.random.default_rng(3)
    grain = rng.normal(0.0, float(noise[mask == 0].std()), crop.shape[:2])
    out = image_f.copy()
    out[mask > 0] = low[mask > 0] + grain[mask > 0][..., None]
    write('dark_photo.png', np.clip(out, 0, 255).astype(np.uint8))


def draw_infinity(canvas, cx, cy, radius, stroke, color, marks=True):
    """画两个环相切、中间交叉的 ∞ 标：radius 是环的中线半径，stroke 是线宽。右环靠交叉处断开一点。"""
    span = radius * INFINITY_SPAN
    left, right = (cx - span, cy), (cx + span, cy)
    pts_left = []
    pts_right = []
    tangent = INFINITY_TANGENT_DEG
    # 左环的缺口朝右，右环的缺口朝左
    for a in np.arange(tangent, 360.0 - tangent + 0.1, 3.0):
        pts_left.append((left[0] + radius * np.cos(np.radians(a)), left[1] - radius * np.sin(np.radians(a))))
    # 右环：上面留一个缺口，交叉的那条线到这里断开
    for a in np.arange(tangent + INFINITY_GAP_DEG, 360.0 - tangent + 0.1, 3.0):
        pts_right.append((right[0] - radius * np.cos(np.radians(a)), right[1] - radius * np.sin(np.radians(a))))
    for pts in (pts_left, pts_right):
        cv2.polylines(canvas, [np.array(pts, np.int32)], False, color, int(stroke), cv2.LINE_AA)
    # 交叉的两条线：一条从左环上面到右环下面（完整），一条从左环下面走过交叉点就断开
    ca, sa = np.cos(np.radians(tangent)), np.sin(np.radians(tangent))
    upper_left = (int(left[0] + radius * ca), int(left[1] - radius * sa))
    lower_right = (int(right[0] - radius * ca), int(right[1] + radius * sa))
    lower_left = (int(left[0] + radius * ca), int(left[1] + radius * sa))
    cv2.line(canvas, upper_left, lower_right, color, int(stroke), cv2.LINE_AA)
    stop = (int(cx + radius * INFINITY_STUB), int(cy - radius * INFINITY_STUB))
    cv2.line(canvas, lower_left, stop, color, int(stroke), cv2.LINE_AA)
    if not marks:
        return
    arm = radius * 0.46
    bar = radius * 0.2
    cv2.rectangle(canvas, (int(left[0] - arm), int(left[1] - bar)), (int(left[0] + arm), int(left[1] + bar)), color, -1)
    cv2.rectangle(canvas, (int(left[0] - bar), int(left[1] - arm)), (int(left[0] + bar), int(left[1] + arm)), color, -1)
    cv2.rectangle(canvas, (int(right[0] - arm), int(right[1] - bar)), (int(right[0] + arm), int(right[1] + bar)), color, -1)


def finish_white(canvas):
    """灰度画布 → 白字 RGBA，超采样缩回来抗锯齿"""
    small = cv2.resize(canvas, None, fx=1.0 / SUPERSAMPLE, fy=1.0 / SUPERSAMPLE, interpolation=cv2.INTER_AREA)
    out = np.zeros(small.shape[:2] + (4,), np.uint8)
    out[..., :3] = 255
    out[..., 3] = small
    return out


def draw_mark():
    width, height = 1024, 512
    canvas = np.zeros((height * SUPERSAMPLE, width * SUPERSAMPLE), np.uint8)
    radius = 160 * SUPERSAMPLE
    draw_infinity(canvas, width * SUPERSAMPLE // 2, height * SUPERSAMPLE // 2, radius, 78 * SUPERSAMPLE, 255)
    write('infinity.png', finish_white(canvas))


def draw_card_face():
    # 卡片正面的印刷，比例和卡片一样（w : h = 1 : 0.84）。A 姿势量的：∞ 中心 (0.39, 0.45)，长 0.58 宽；下面一排点；左边竖着一张小标签；两个角上的小件
    width, height = 1024, 860
    ss = 2
    logo = np.zeros((height * ss, width * ss), np.uint8)
    radius = int(0.105 * width * ss)
    draw_infinity(logo, int(0.39 * width * ss), int(0.45 * height * ss), radius, int(0.05 * width * ss), 255)
    for i in range(5):
        center = (int((0.30 + i * 0.05) * width * ss), int(0.72 * height * ss))
        cv2.circle(logo, center, int(0.008 * width * ss), 255, -1, cv2.LINE_AA)
    logo = cv2.resize(logo, (width, height), interpolation=cv2.INTER_AREA)
    out = np.zeros((height, width, 4), np.float32)
    out[..., 0:3] = 250.0
    out[..., 3] = logo.astype(np.float32) * 0.97
    # 标签：浅灰纸条 + 几点深色
    def block(x0, y0, x1, y1, bgr, a):
        p0 = (int(x0 * width), int(y0 * height))
        p1 = (int(x1 * width), int(y1 * height))
        out[p0[1]:p1[1], p0[0]:p1[0], 0:3] = bgr
        out[p0[1]:p1[1], p0[0]:p1[0], 3] = a
    block(0.055, 0.26, 0.105, 0.62, (238, 240, 240), 235.0)
    for y in (0.30, 0.36, 0.42):
        block(0.066, y, 0.094, y + 0.016, (175, 175, 175), 170.0)
    block(0.07, 0.54, 0.09, 0.565, (70, 70, 70), 220.0)
    # 角上的小件和螺丝
    block(0.05, 0.015, 0.09, 0.06, (180, 182, 182), 230.0)
    cv2.circle(out, (int(0.968 * width), int(0.038 * height)), int(0.012 * width), (120.0, 122.0, 122.0, 240.0), -1, cv2.LINE_AA)
    write('card_face.png', np.clip(out, 0, 255).astype(np.uint8))


def main():
    frames = sys.argv[1]
    table = {}
    for name, spec in MARKS.items():
        table[name] = extract_mark(frames, name, spec)
    extract_silhouette(frames)
    extract_photo(frames)
    draw_mark()
    draw_card_face()
    print(json.dumps(table, indent=0))


if __name__ == '__main__':
    main()
