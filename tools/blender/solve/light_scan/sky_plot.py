# 配方第七轮阶段 4：把解出来的天空画成经纬图。横轴方位（中间是盒背 +Y，两头是盒面正前方，look.direction 的约定），纵轴仰角。
# 每行一个世界，左边亮度（同一个刻度），右边冷暖（R/B，红暖蓝冷，暗处压暗）。打叉的是相机在哪，打圈的是视线穿过盒子继续走的方向。
# 用法：sky_plot.py 输出.jpg "标题=文件.json" ...   文件是 fit_sky.py 的权重（DOME、K_*），或者带 "cones" 的：{"cones": [[az, el, in, out, [r, g, b]], ...], "dome": [r, g, b]}
import json
import math
import os
import sys

import cv2
import numpy as np

W, H = 520, 260
PEAK = 8.0
GAMMA = 1 / 2.2
K_CONE = (12.0, 38.0)
CAMERA = (-112.3, 19.3)      # s4 算的：相机相对阵列中心的方位、仰角（26.0s）
THROUGH = (66.1, -17.4)      # 画面中心的视线穿过盒子继续走的方向
ELEVATIONS = (60, 30, 0, -30, -60)
JPEG_QUALITY = 93


def direction(az, el):
    a, e = math.radians(az), math.radians(el)
    return np.array((math.sin(a) * math.cos(e), math.cos(a) * math.cos(e), math.sin(e)))


def smoothstep(x, a, b):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def to_pixel(az, el):
    return int((az + 180) / 360 * W), int((90 - el) / 180 * H)


AZ = np.radians((np.arange(W) + 0.5) / W * 360 - 180)
EL = np.radians(90 - (np.arange(H) + 0.5) / H * 180)
AZG, ELG = np.meshgrid(AZ, EL)
D = np.stack((np.sin(AZG) * np.cos(ELG), np.cos(AZG) * np.cos(ELG), np.sin(ELG)), -1)


def world(spec):
    total = np.zeros((H, W, 3))
    cones = [tuple(c) for c in spec.get('cones', [])]
    for name, value in spec.items():
        if name.startswith('K_'):
            _, a, e = name.split('_')
            cones.append((float(a), float(e), K_CONE[0], K_CONE[1], value))
    for az, el, a_in, a_out, color in cones:
        total += smoothstep(D @ direction(az, el), math.cos(math.radians(a_out)), math.cos(math.radians(a_in)))[..., None] * np.array(color)
    dome = spec.get('dome', spec.get('DOME'))
    if dome:
        total += np.array(dome)
    return total


def mark(view, title):
    for x, y, text in ((6, 14, title),):
        cv2.putText(view, text, (x, y + 1), cv2.FONT_HERSHEY_SIMPLEX, 0.42, (0, 0, 0), 2, cv2.LINE_AA)
        cv2.putText(view, text, (x, y), cv2.FONT_HERSHEY_SIMPLEX, 0.42, (255, 255, 255), 1, cv2.LINE_AA)
    for el in ELEVATIONS:
        y = to_pixel(0, el)[1]
        cv2.line(view, (0, y), (W, y), (90, 90, 90), 1)
    for az in (-90, 0, 90):
        x = to_pixel(az, 0)[0]
        cv2.line(view, (x, 0), (x, H), (90, 90, 90), 1)
    for az, label in ((-90, '-X'), (0, 'back'), (90, '+X')):
        x = to_pixel(az, 0)[0]
        cv2.putText(view, label, (x + 3, H - 6), cv2.FONT_HERSHEY_SIMPLEX, 0.36, (220, 220, 220), 1, cv2.LINE_AA)
    cv2.putText(view, 'front', (3, H - 6), cv2.FONT_HERSHEY_SIMPLEX, 0.36, (220, 220, 220), 1, cv2.LINE_AA)
    cv2.drawMarker(view, to_pixel(*CAMERA), (0, 255, 255), cv2.MARKER_TILTED_CROSS, 12, 1, cv2.LINE_AA)
    cv2.circle(view, to_pixel(*THROUGH), 6, (0, 255, 0), 1, cv2.LINE_AA)
    return view


def main():
    rows = []
    for item in sys.argv[2:]:
        title, path = item.split('=', 1)
        total = world(json.load(open(path, encoding='utf-8')))
        luminance = np.clip(total / PEAK, 0, 1) ** GAMMA
        warm = np.log(np.maximum(total[..., 0], 1e-3) / np.maximum(total[..., 2], 1e-3))
        strength = np.clip(total.mean(-1) / (0.1 * PEAK), 0.1, 1)[..., None]
        warm_view = np.stack((np.clip(0.5 + warm, 0, 1), np.full(warm.shape, 0.15), np.clip(0.5 - warm, 0, 1)), -1) * strength
        left = mark((luminance * 255).astype(np.uint8)[..., ::-1].copy(), title)
        right = mark((warm_view * 255).astype(np.uint8)[..., ::-1].copy(), title + '  warm/cool')
        rows.append(np.hstack((left, np.full((H, 4, 3), 255, np.uint8), right)))
        rows.append(np.full((4, 2 * W + 4, 3), 255, np.uint8))
    ok, buf = cv2.imencode('.jpg', np.vstack(rows[:-1]), [cv2.IMWRITE_JPEG_QUALITY, JPEG_QUALITY])
    open(sys.argv[1], 'wb').write(buf.tobytes())


main()
