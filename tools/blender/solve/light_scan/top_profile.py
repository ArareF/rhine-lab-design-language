# 顶面沿 h 的剖面：bake_lines_0026.json 的 top_profile 就是它量出来的。从项目根目录跑：
#   top_profile.py [没有线、没有纹的 Godot 截图（读 _base 图集），默认 captures/recipe7/stage5/base_nolines.png] [输出 JSON]
# 每块盒子每 200 PC 一个窗口，原片（25.60 关键帧和 26.0 的平均）减我们，ln 线性值，减窗口均值，除 (1 − f)，f<0.6 的窗口取中值。r=1 只用暗谷（k≥3、x<2100）。
# 抽出盒只用 26.0（关键帧里它的位置另有偏移），没有淡出。h<7.5 是轮廓边上和后面的盒子混在一起，写进配置时用 h=7.5 的值。
import json
import os
import sys
import numpy as np
import cv2

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import grain_stats as G
import bake_lines as LN

KEYFRAME = ('reference/frames/pv_0025_60.png', 25.60)
FILM = 'reference/frames/pv_0026.png'
H_STEP = 2.5
X_RANGE = (300, 2900)
WINDOW_PC = 200
SAMPLE_PC = 3.0
F_MAX = 0.6
OCCLUDED_MAX = 0.02    # 窗口里被挡住的比例上限
VALLEY = dict(k_min=3, x_max=2100)
SLOPE_H = (20.0, 140.0)  # 算冷暖斜率的 h 范围，两头有棱
hs = np.arange(0.0, 150.0 + H_STEP / 2, H_STEP)


def linear(value):
    value = np.clip(value / 255.0, 1e-4, 1.0)
    return np.where(value <= 0.04045, value / 12.92, ((value + 0.055) / 1.055) ** 2.4)


def window(image, cam, moved, owner, rk, x0):
    index = G.index_of[rk]
    plate = moved[index]
    x, h = np.meshgrid(np.arange(x0, x0 + WINDOW_PC, SAMPLE_PC), hs)
    q = G.P.project(cam, np.stack((x.ravel() + plate['dx'], np.full(x.size, plate['dy']), plate['dz'] - h.ravel()), 1)).reshape(x.shape + (2,)).astype(np.float32)
    px = np.round(q).astype(np.int32)
    if not ((px[..., 0] >= 0) & (px[..., 0] < 1920) & (px[..., 1] >= 0) & (px[..., 1] < 1080)).all():
        return None
    if (owner[px[..., 1], px[..., 0]] != index).mean() > OCCLUDED_MAX or G.ui_map[px[..., 1], px[..., 0]].any():
        return None
    return np.log(linear(np.median(cv2.remap(image, q[..., 0], q[..., 1], cv2.INTER_CUBIC), axis=1)))


def rgb(path):
    return cv2.imdecode(np.fromfile(path, np.uint8), cv2.IMREAD_COLOR).astype(np.float32)


base_path = sys.argv[1] if len(sys.argv) > 1 else 'captures/recipe7/stage5/base_nolines.png'
key, film, base = rgb(KEYFRAME[0]), rgb(FILM), rgb(base_path)
cam_key, offsets_key = G.camera(KEYFRAME[1])
owner_key, moved_key = G.owner_map(cam_key, offsets_key)
cam, offsets = G.camera(None)
owner, moved = G.owner_map(cam, offsets)
fade = LN.fade_recipe()
rows, slopes = {}, {}
for row in (0, 1, 2):
    profiles, slope = [], []
    for plate in G.shot['plates']:
        if plate['r'] != row or (row == 1 and plate['k'] < VALLEY['k_min']):
            continue
        rk = (plate['r'], plate['k'])
        for x0 in range(X_RANGE[0], X_RANGE[1], WINDOW_PC):
            if row == 1 and x0 >= VALLEY['x_max']:
                continue
            a = window(key, cam_key, moved_key, owner_key, rk, x0)
            b = window(film, cam, moved, owner, rk, x0)
            c = window(base, cam, moved, owner, rk, x0)
            if a is None or b is None or c is None:
                continue
            f = float(LN.plate_fade(plate, np.array([x0 + WINDOW_PC / 2.0]), np.array([0.0]), np.array([75.0]), G.shot, fade)[0])
            if f > F_MAX:
                continue
            mean = 0.5 * (a + b)
            gray = mean.mean(1)
            d = gray - c.mean(1)
            profiles.append((d - d.mean()) / (1.0 - f))
            m = (hs >= SLOPE_H[0]) & (hs <= SLOPE_H[1])
            g = gray[m] - gray[m].mean()
            slope.append([float((mean[m, ch] - mean[m, ch].mean()) @ g / (g @ g)) for ch in (2, 1, 0)])
    rows[str(row)] = [round(float(v), 3) for v in np.median(profiles, axis=0)]
    slopes[str(row)] = np.round(np.median(slope, axis=0), 2).tolist()
    print('r=%d 窗口 %d 冷暖斜率 R G B %s' % (row, len(profiles), slopes[str(row)]))
pulled = []
for x0 in range(500, 2600, WINDOW_PC):
    b = window(film, cam, moved, owner, (None, None), x0)
    c = window(base, cam, moved, owner, (None, None), x0)
    if b is not None and c is not None:
        d = b.mean(1) - c.mean(1)
        pulled.append(d - d.mean())
rows['pulled'] = [round(float(v), 3) for v in np.median(pulled, axis=0)]
text = json.dumps(dict(h=[float(h) for h in hs], rows=rows, slopes=slopes))
if len(sys.argv) > 2:
    open(sys.argv[2], 'w', encoding='utf-8').write(text)
else:
    print(text)
