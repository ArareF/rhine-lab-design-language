# R2 开场阵列段（20.84–23.84s）：写相机关键帧、外扩的盒子、干净图集（docs/lab-notes/R2-opening.md）。
# 相机是看片定的关键帧，不是解算：盒面长边的灭点（按屏幕上各处的斜率量，见笔记）、盒距像素、参考点的屏幕位置。焦距和 23.84 一样，最后一帧严格等于 motion_24_27_quick2.json 第一帧。
# 运行：python tools/blender/solve/write_opening_array.py [--final]（在项目根目录）。图集（原片衍生）写到 assets/local/opening/。
import json
import os
import sys

import cv2
import numpy as np

MOTION = 'tools/blender/shots/motion_24_27_quick2.json'
OUT = 'tools/blender/shots/opening_array.json'
V_META = 'assets/local/cassette/bake_motion_v_quick_lf.json'
V_ATLAS = 'assets/local/cassette/bake_motion_v_quick_lf.png'
CLEAN_ATLAS = 'assets/local/opening/bake_clean.png'
CLEAN_EXTRA = 'assets/local/opening/bake_clean_extra.png'
T0, DT, T_END = 20.84, 0.04, 23.84
PITCH_PC = 257.0
ROW_PC = 3298.0
# 干净图集的来源：平的排布（shots/opening_flat.json）快速烘的 8 块，没有 V 形的影、没有导光。烘法见笔记
FLAT_META = 'assets/local/cassette/bake_opening_flat_base.json'
FLAT_ATLAS = 'assets/local/cassette/bake_opening_flat_base.png'
# 平的排布用 23.84 那套灯烘出来偏暗（盒子挡光）：原片这一段灯更亮（灯光是动画的），不改灯重烘，显示线性值整体乘这个倍数（BGR），22.44s 量的盒面中值
CLEAN_GAIN_BGR = (2.46, 2.35, 2.27)
# 乘完再把反差收一点（以盒面中值为中心的幂）：平的排布烘出来暗处太深，原片这段反差低
CLEAN_CONTRAST = 0.8
CLEAN_MID_LINEAR = 0.28
# 上限（显示线性值，BGR）：乘完小方块、盒顶会发白，原片的方块读成米白（22.4s 约 245,230,215）
CLEAN_CAP_BGR = (0.68, 0.79, 0.9)
# 图集里没烘的地方（盒背等 V 形时看不到的面）填这个 BGR：相机转到别处时会露出来，读成发亮的端面
UNBAKED_FILL = (196, 214, 228)
CLEAN_TILE_PX = 256
EXTRA_TILE_PX = 256
# 正式烘焙版（docs/lab-notes/R8-final-bake.md）：带 --final 时读正式的动画文件、V 图集、平排布（tile 512），写带 _final 的干净图集，tile 边长跟着变。
# 相机、外扩盒子（OUT）和快速版是同一份几何，照样写。不带 --final 就是快速版，原样
FINAL_SUFFIX = '_final'
FINAL_TILE_PX = 512
if '--final' in sys.argv:
    MOTION = 'tools/blender/shots/motion_24_27%s.json' % FINAL_SUFFIX
    V_META = 'assets/local/cassette/bake_motion_v%s_lf.json' % FINAL_SUFFIX
    V_ATLAS = 'assets/local/cassette/bake_motion_v%s_lf.png' % FINAL_SUFFIX
    CLEAN_ATLAS = 'assets/local/opening/bake_clean%s.png' % FINAL_SUFFIX
    CLEAN_EXTRA = 'assets/local/opening/bake_clean_extra%s.png' % FINAL_SUFFIX
    FLAT_META = 'assets/local/cassette/bake_opening_flat%s_base.json' % FINAL_SUFFIX
    FLAT_ATLAS = 'assets/local/cassette/bake_opening_flat%s_base.png' % FINAL_SUFFIX
    CLEAN_TILE_PX = FINAL_TILE_PX
ROWS = range(-4, 7)
KS = range(-50, 51)
SMOOTH_FRAMES = 2.0
ROLL_FROM = 23.0
# 关键帧：时刻, 灭点 x, y（相对画面中心，px）, 盒距（px）, 参考点屏幕 x, y（参考点是抽出盒左上）
KEYS = [
    (20.84, 10.0, -2050.0, 58.0, 700.0, 470.0),
    (21.3, 10.0, -2050.0, 60.0, 700.0, 480.0),
    (21.7, 30.0, -2050.0, 62.0, 700.0, 490.0),
    (22.0, 400.0, -2400.0, 64.0, 700.0, 500.0),
    (22.2, 650.0, -2700.0, 68.0, 700.0, 510.0),
    (22.4, 700.0, -2770.0, 70.0, 700.0, 510.0),
    (22.8, 750.0, -2700.0, 71.0, 700.0, 510.0),
    (23.0, 1200.0, -2500.0, 72.0, 700.0, 500.0),
    (23.2, 2140.0, -2630.0, 74.0, None, None),
    (23.4, 2300.0, -2400.0, 76.0, None, None),
]


def rotation_from_vp(vx, vy, f):
    dx = np.array([vx, vy, f], float)
    dx /= np.linalg.norm(dx)
    # 滚转：世界 y 轴的屏幕方向和 23.84 一样几乎竖直
    up = np.array([0.0, 1.0, 0.0])
    dy = up - dx * up.dot(dx)
    dy /= np.linalg.norm(dy)
    dz = np.cross(dx, dy)
    return np.stack([dx, dy, dz], 1)


def apply_gain(image):
    c = image.astype(np.float32) / 255.0
    linear = np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4) * np.array(CLEAN_GAIN_BGR, np.float32)
    mid = CLEAN_MID_LINEAR * np.array(CLEAN_GAIN_BGR, np.float32)
    linear = mid * np.power(np.maximum(linear, 1e-5) / mid, CLEAN_CONTRAST)
    linear = np.minimum(linear, np.array(CLEAN_CAP_BGR, np.float32))
    encoded = np.where(linear <= 0.0031308, linear * 12.92, 1.055 * linear ** (1 / 2.4) - 0.055)
    return (encoded * 255.0 + 0.5).astype(np.uint8)


def main():
    motion = json.load(open(MOTION))
    f = motion['f_px']
    first = motion['frames'][0]
    pulled = motion['pulled']
    anchor = np.array([pulled['dx'], first['pulled_dy'], pulled['dz']])
    R_end, _ = cv2.Rodrigues(np.array(first['rvec'], float))
    t_end = np.array(first['tvec'], float)
    c_end = R_end @ anchor + t_end
    u_end = f * c_end[0] / c_end[2] + 960
    v_end = f * c_end[1] / c_end[2] + 540
    d_end = R_end[:, 0]
    vx_end, vy_end = f * d_end[0] / d_end[2], f * d_end[1] / d_end[2]
    pitch_end = PITCH_PC * np.linalg.norm(R_end[:2, 2]) * f / c_end[2]
    print('23.84: 灭点', vx_end, vy_end, '盒距', pitch_end, '参考点', u_end, v_end)

    times = np.arange(int(round((T_END - T0) / DT)) + 1) * DT + T0
    table = []
    for key in KEYS:
        row = list(key)
        if row[4] is None:
            row[4], row[5] = u_end, v_end
        table.append(row)
    table.append([T_END, vx_end, vy_end, pitch_end, u_end, v_end])
    table = np.array(table, float)
    curves = np.stack([np.interp(times, table[:, 0], table[:, i]) for i in range(1, 6)], 1)
    # 关键帧折线抹平，最后一帧不动
    smooth = curves.copy()
    radius = int(SMOOTH_FRAMES * 3)
    kernel = np.exp(-0.5 * (np.arange(-radius, radius + 1) / SMOOTH_FRAMES) ** 2)
    kernel /= kernel.sum()
    for i in range(5):
        padded = np.pad(curves[:, i], radius, mode='edge')
        smooth[:, i] = np.convolve(padded, kernel, mode='valid')
    tail = np.clip((T_END - times) / 0.2, 0, 1)[:, None]
    curves = smooth * tail + curves * (1 - tail)

    roll_end = cv2.Rodrigues(rotation_from_vp(vx_end, vy_end, f).T @ R_end)[0]
    frames = []
    for i, t in enumerate(times):
        vx, vy, pitch_px, u, v = curves[i]
        if i == len(times) - 1:
            frames.append({'t': round(float(t), 3), 'rvec': first['rvec'], 'tvec': first['tvec'], 'f_px': f})
            continue
        # 灭点定不了绕长边的那点滚转：结尾前慢慢转到 23.84 的
        R = rotation_from_vp(vx, vy, f) @ cv2.Rodrigues(roll_end * np.clip((t - ROLL_FROM) / (T_END - ROLL_FROM), 0.0, 1.0))[0]
        z = PITCH_PC * np.linalg.norm(R[:2, 2]) * f / pitch_px
        camera_point = np.array([(u - 960) / f * z, (v - 540) / f * z, z])
        tvec = camera_point - R @ anchor
        rvec, _ = cv2.Rodrigues(R)
        frames.append({'t': round(float(t), 3), 'rvec': rvec.ravel().tolist(), 'tvec': tvec.tolist(), 'f_px': f})

    # 外扩的盒子：定稿排布里没有（或没烘）的都补上，排、k 的规律和定稿一样
    meta = json.load(open(V_META))
    plates = motion['plates']
    tile_of = meta['tile_of_plate']
    drawn = {(p['r'], p['k']) for p, tile in zip(plates, tile_of) if tile >= 0}
    dz_row = {}
    for r in set(p['r'] for p in plates):
        q = [p for p in plates if p['r'] == r]
        dz_row[r] = float(np.median([p['dz'] + p['k'] * PITCH_PC for p in q]))
    fallback_dz = dz_row[1]
    extra = []
    for r in ROWS:
        for k in KS:
            if (r, k) in drawn:
                continue
            extra.append({'r': r, 'k': k, 'dx': (1 - r) * ROW_PC, 'dy': 0.0, 'dz': dz_row.get(r, fallback_dz) - k * PITCH_PC})
    json.dump({'t0': T0, 'dt': DT, 'f_px': f, 'pulled': pulled, 'plates': extra, 'frames': frames}, open(OUT, 'w'), separators=(',', ':'))

    # 干净图集：网格、tile 序号和定稿 V 一样，每块都换成 CLEAN_TILES 之一
    atlas = cv2.imdecode(np.fromfile(FLAT_ATLAS, np.uint8), cv2.IMREAD_COLOR)
    flat_meta = json.load(open(FLAT_META))
    fx, fy = flat_meta['grid']
    gx, gy = meta['grid']
    ts = atlas.shape[1] // fx
    clean_tiles = sorted(t for t in flat_meta['tile_of_plate'] if t >= 0)
    clean_small = []
    for tile in clean_tiles:
        cell = atlas[(tile // fx) * ts:(tile // fx + 1) * ts, (tile % fx) * ts:(tile % fx + 1) * ts]
        unbaked = cell.sum(2) == 0
        cell = apply_gain(cell)
        cell[unbaked] = UNBAKED_FILL
        clean_small.append(cv2.resize(cell, (CLEAN_TILE_PX, CLEAN_TILE_PX), interpolation=cv2.INTER_AREA))
    out = np.zeros((gy * CLEAN_TILE_PX, gx * CLEAN_TILE_PX, 3), np.uint8)
    for i in range(gx * gy):
        out[(i // gx) * CLEAN_TILE_PX:(i // gx + 1) * CLEAN_TILE_PX, (i % gx) * CLEAN_TILE_PX:(i % gx + 1) * CLEAN_TILE_PX] = clean_small[i % len(clean_small)]
    os.makedirs(os.path.dirname(CLEAN_ATLAS), exist_ok=True)
    open(CLEAN_ATLAS, 'wb').write(cv2.imencode('.png', out)[1].tobytes())
    json.dump(meta, open(CLEAN_ATLAS[:-4] + '.json', 'w'))
    strip = np.hstack(clean_small)
    open(CLEAN_EXTRA, 'wb').write(cv2.imencode('.png', strip)[1].tobytes())
    json.dump({'grid': [len(clean_tiles), 1], 'tile': [CLEAN_TILE_PX, CLEAN_TILE_PX], 'plates': len(extra), 'tile_of_plate': [(e['k'] * 3 + e['r'] * 5) % len(clean_tiles) for e in extra]}, open(CLEAN_EXTRA[:-4] + '.json', 'w'))
    print('外扩盒子', len(extra), '帧', len(frames))


if __name__ == '__main__':
    sys.exit(main())
