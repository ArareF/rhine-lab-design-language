# SCIEN 地形图的本地素材：把原片按「地面坐标」矫正、去掉转动，抠出棕色的覆盖度和深色核心，写成一张图集（assets/local/departments/stain_scien.png，不进仓库）。
# 用法：r4_scien_stain.py 原片帧目录（f0001.png = 180.00s，25 fps）
# 地面坐标和转角的量法见 docs/lab-notes/R4-scien.md。图集横排 KEY_TIMES 个格子，R 是覆盖度，G 是深色核心，着色器在相邻两格之间混。
import os
import sys

import cv2
import numpy as np

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'assets', 'local', 'departments', 'stain_scien.png')
FIRST_TIME = 180.0
FRAME_STEP = 0.04
# 188.0s 网格四角的屏幕点（左上、右上、右下、左下），对应地面坐标 (±1, ±1)
GRID_CORNERS_188 = np.float32([(1117, 537), (1610, 552), (1599, 815), (1085, 775)])
GROUND_SQUARE = np.float32([(-1, -1), (1, -1), (1, 1), (-1, 1)])
# 面板的推近：以屏幕 x=810、y=540 为中心，每秒放大 0.22%（和 scien.gd 的 drift_per_sec 一致）
DRIFT_PER_SEC = 0.0022
DRIFT_PIVOT = (810.0, 540.0)
T_REF = 188.0
# 地面转角（度，图像坐标）：每秒一格估出来的
SPIN_KEYS = [(185.4, 50.0), (186.0, 37.0), (187.0, 17.0), (188.0, -0.5), (201.0, -229.0)]
# 每个格子：取哪一刻、前后多长时间取中值（帧数固定）。圈、进度条不跟着转，就被中值去掉了；定位针（194.2 以后）的身子相对地面在扫，窗口要长一点
KEY_TIMES = [(185.6, 0.6), (187.2, 0.8), (189.0, 1.0), (191.5, 1.0), (194.0, 0.8), (197.0, 3.6), (199.6, 2.8)]
WINDOW_FRAMES = 9
CELL = 512
# 地面坐标的范围：±1 是网格，棕色不出这个方块
GROUND_REACH = 1.1
# 底的 R−B 大约 5，棕色最浓约 80（185s 刚出来时约 50，所以这张图本身就带着「颜色慢慢变深」）
WARM_FROM, WARM_TO = 12.0, 82.0
# 深色核心：红通道从棕色的亮度掉到核心的亮度
CORE_FROM, CORE_TO = 198.0, 128.0
# 网格线的宽度（格子像素），灰度形态学去掉
LINE_KERNEL = 7
SOFT_SIGMA = 1.8


def read(frames, time):
    index = int(round((time - FIRST_TIME) / FRAME_STEP)) + 1
    return cv2.imdecode(np.fromfile(os.path.join(frames, 'f%04d.png' % index), np.uint8), cv2.IMREAD_COLOR)


def ground_to_screen(time):
    homography = cv2.getPerspectiveTransform(GROUND_SQUARE, GRID_CORNERS_188).astype(np.float64)
    zoom = (1.0 + DRIFT_PER_SEC * (time - T_REF))
    drift = np.array([[zoom, 0, DRIFT_PIVOT[0] * (1 - zoom)], [0, zoom, DRIFT_PIVOT[1] * (1 - zoom)], [0, 0, 1]])
    return drift @ homography


def spin_at(time):
    return float(np.interp(time, [k[0] for k in SPIN_KEYS], [k[1] for k in SPIN_KEYS]))


def derotated(frames, time):
    """这一刻的画面，变到不转的地面坐标里（CELL 见方）"""
    pixel_to_ground = np.array([[GROUND_REACH * 2 / CELL, 0, -GROUND_REACH], [0, GROUND_REACH * 2 / CELL, -GROUND_REACH], [0, 0, 1]])
    angle = np.radians(spin_at(time))
    # 图像里逆时针 angle 的逆变换
    c, s = np.cos(angle), np.sin(angle)
    rotate = np.array([[c, -s, 0], [s, c, 0], [0, 0, 1]])
    matrix = ground_to_screen(time) @ rotate @ pixel_to_ground
    return cv2.warpPerspective(read(frames, time), matrix, (CELL, CELL), flags=cv2.WARP_INVERSE_MAP | cv2.INTER_AREA)


def cell(frames, center, window):
    times = [min(center + (i - WINDOW_FRAMES // 2) * window / WINDOW_FRAMES, 201.0) for i in range(WINDOW_FRAMES)]
    stack = np.stack([derotated(frames, round(t / FRAME_STEP) * FRAME_STEP) for t in times]).astype(np.float32)
    image = np.median(stack, axis=0)
    blue, red = image[:, :, 0], image[:, :, 2]
    warm = red - blue
    kernel = np.ones((LINE_KERNEL, LINE_KERNEL), np.uint8)
    # 网格线是灰的：在暖度里是暗线，闭运算填上；在红通道里也是暗线，同样闭运算
    warm = cv2.morphologyEx(warm, cv2.MORPH_CLOSE, kernel)
    red = cv2.morphologyEx(red, cv2.MORPH_CLOSE, kernel)
    cover = np.clip((warm - WARM_FROM) / (WARM_TO - WARM_FROM), 0, 1)
    core = np.clip((CORE_FROM - red) / (CORE_FROM - CORE_TO), 0, 1) * (cover > 0.2)
    cover = cv2.GaussianBlur(cover, (0, 0), SOFT_SIGMA)
    core = cv2.GaussianBlur(core, (0, 0), SOFT_SIGMA * 2)
    return cover, core


def main():
    frames = sys.argv[1]
    atlas = np.zeros((CELL, CELL * len(KEY_TIMES), 3), np.uint8)
    for i, (time, window) in enumerate(KEY_TIMES):
        cover, core = cell(frames, time, window)
        atlas[:, i * CELL:(i + 1) * CELL, 2] = (cover * 255).astype(np.uint8)
        atlas[:, i * CELL:(i + 1) * CELL, 1] = (core * 255).astype(np.uint8)
    ok, data = cv2.imencode('.png', atlas)
    if not ok:
        raise RuntimeError('编码失败')
    with open(OUT, 'wb') as handle:
        handle.write(data.tobytes())


if __name__ == '__main__':
    main()
