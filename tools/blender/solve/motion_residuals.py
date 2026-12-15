# array_motion 的几何验收（方案见 docs/lab-notes/array-motion.md）：把 shots/motion_24_27.json 逐时刻投回原片，量全部盒子的残差（path_residuals.py 的量法），
# 抽出盒单独一张表（窗口 NCC，加跟踪点相对投影的差），出叠加图（红 = 盒子，蓝 = 抽出盒）。
# 用法：motion_residuals.py 帧目录 [--times 24.0,24.24,...] [--overlay 输出目录] [--motion 文件] [--tracks a.json,b.json] [--godot Godot帧目录]
#   时刻取不小于它的第一帧（和 ffmpeg -ss 一样），文件的最后一帧总是量。--tracks 是 track_camera.py 的输出，后面的覆盖前面的
#   --godot 是 Timeline 逐帧截图的目录（--node.Timeline:sequence_dir=）：再比三张表，真渲染对原片的分格边缘偏移（和解算用的光栅无关），每 0.2s 的光（|dL|、P5…P95、R−B、对比度比，留出帧单独标），相邻帧亮度差（看跳变）
import json
import os
import sys

import numpy as np
import cv2

import path_common as C
import solve_path as SP

MOTION_FILE = os.path.join(C.ROOT, 'tools', 'blender', 'shots', 'motion_24_27.json')
DEFAULT_TIMES = (24.0, 24.24, 24.48, 24.72, 24.96, 25.2, 25.5, 26.0, 26.5, 26.88, 27.0, 27.12)
FIRST_FRAME_TIME = 23.84
FRAME_STEP = 0.04
STRONG_CORR = 0.6         # 表里单列的窗口：相关低的（多是远端）偏 4–6 像素，是 NCC 的噪声
OUTLINE = (40, 40, 230)
OUTLINE_PULLED = (230, 160, 30)
# 抽出盒的窗口（盒子上的 PC 范围）：近端的方块、标签
PULLED_WINDOWS = (
    dict(name='方块', x=(-30, 330), y=(-20, 170), h=(-20, 170), anchor=(150.0, 60.0, 120.0)),
    dict(name='标签', x=(C.LABEL_X0 - 20, C.LABEL_X1 + 20), y=(C.LABEL_Y0 - 20, C.LABEL_Y1 + 20), h=(C.BOX_T - 5, C.BOX_T + 5), anchor=(0.5 * (C.LABEL_X0 + C.LABEL_X1), 0.5 * (C.LABEL_Y0 + C.LABEL_Y1), C.BOX_T)),
)
PULLED_RADIUS = 12
PULLED_MIN_CORR = 0.4
# Godot 帧对原片：分格的边缘 NCC
GRID_CELL_PX = 120
GRID_SEARCH_PX = 12
GRID_MIN_CORR = 0.5
GRID_STRONG_CORR = 0.7
GRID_MIN_EDGE_STD = 2.0
GRID_EDGE_LEVEL = 4.0
GRID_MIN_EDGE_AREA = 0.03
GRID_BLUR_PX = 1.5
UI_MARGIN_PX = 12
CURVE_BLUR_PX = 4
# 光的表：每 0.2s，加上拟合淡出没用的留出帧（motion_fade_fit.py 的 HOLDOUT_TIMES），对比度比的量法同 light_scan/grid_eval.py
LIGHT_STEP_S = 0.2
LIGHT_HOLDOUTS = (24.12, 24.52, 24.72, 25.12, 25.72, 26.72, 27.12, 27.32)
LIGHT_GRID = (8, 6)
LIGHT_HIGHPASS_SIGMA = 12
LIGHT_MIN_STD = 0.3


def outline(labels):
    gx = labels[:, 1:] != labels[:, :-1]
    gy = labels[1:, :] != labels[:-1, :]
    mask = np.zeros(labels.shape, bool)
    mask[:, 1:] |= gx
    mask[1:, :] |= gy
    return mask


def pulled_windows(cam, plates, pulled, frame_e):
    """抽出盒的窗口：每个窗口 (名字, du, dv, corr)。"""
    model_e = C.edge(C.raster(cam, plates, pulled=pulled))
    result = []
    for window in PULLED_WINDOWS:
        m = C.match_plate(cam, pulled, window, frame_e, model_e, PULLED_RADIUS, PULLED_MIN_CORR)
        if m is not None:
            result.append((window['name'], m[0], m[1], m[2]))
    return result


def pulled_features(cam, pulled, entry):
    """跟踪点相对投影的差（原片 − 投影）：点数、|du|、|dv|。"""
    rows = [a for a in entry['features'] if a[0] == SP.PULLED_OWNER] if entry else []
    if not rows:
        return None
    rows = np.array(rows)
    e = rows[:, 4:6] - C.project(cam, C.plate_points(pulled, rows[:, 1:4]))
    return len(rows), float(np.abs(e[:, 0]).mean()), float(np.abs(e[:, 1]).mean())


def grid_edges(image):
    gray = cv2.GaussianBlur(cv2.cvtColor(image, cv2.COLOR_BGR2GRAY).astype(np.float32), (0, 0), GRID_BLUR_PX)
    edges = cv2.magnitude(cv2.Sobel(gray, cv2.CV_32F, 1, 0), cv2.Sobel(gray, cv2.CV_32F, 0, 1))
    for x0, x1, y0, y1 in C.UI_RECTS:
        edges[max(y0 - UI_MARGIN_PX, 0):y1 + UI_MARGIN_PX, max(x0 - UI_MARGIN_PX, 0):x1 + UI_MARGIN_PX] = 0
    return edges


def grid_offsets(film, ours):
    """分格找 Godot 帧在原片里的位置：[(du, dv, corr)]。"""
    a, b = grid_edges(film), grid_edges(ours)
    result = []
    for y in range(GRID_SEARCH_PX, C.FRAME_H - GRID_CELL_PX - GRID_SEARCH_PX, GRID_CELL_PX):
        for x in range(GRID_SEARCH_PX, C.FRAME_W - GRID_CELL_PX - GRID_SEARCH_PX, GRID_CELL_PX):
            template = b[y:y + GRID_CELL_PX, x:x + GRID_CELL_PX]
            if template.std() < GRID_MIN_EDGE_STD or (template > GRID_EDGE_LEVEL).mean() < GRID_MIN_EDGE_AREA:
                continue
            search = a[y - GRID_SEARCH_PX:y + GRID_CELL_PX + GRID_SEARCH_PX, x - GRID_SEARCH_PX:x + GRID_CELL_PX + GRID_SEARCH_PX]
            if search.std() < 1e-3:
                continue
            res = cv2.matchTemplate(search, template, cv2.TM_CCOEFF_NORMED)
            _, peak, _, loc = cv2.minMaxLoc(res)
            if peak >= GRID_MIN_CORR:
                sx, sy = C.subpixel(res, loc)
                result.append((loc[0] - GRID_SEARCH_PX + sx, loc[1] - GRID_SEARCH_PX + sy, peak))
    return np.array(result).reshape(-1, 3)


def light_table(frames_dir, godot_dir, count):
    """每 0.2s 和留出帧：|dL|、P5…P95、R−B 差、分格对比度比的中值（我们 / 原片，遮 UI）。"""
    last = FIRST_FRAME_TIME + (count - 1) * FRAME_STEP
    times = sorted(set(round(24.0 + n * LIGHT_STEP_S, 2) for n in range(int((last - 24.0) / LIGHT_STEP_S + 1.5))) | set(LIGHT_HOLDOUTS))
    mask = np.ones((C.FRAME_H, C.FRAME_W), bool)
    for x0, x1, y0, y1 in C.UI_RECTS:
        mask[y0:y1, x0:x1] = False
    print()
    print('| 时刻 | \\|dL\\| | P5…P95 | R−B 差 | 对比度比（中值，P10…P90） | |')
    print('|---|---|---|---|---|---|')
    gx, gy = LIGHT_GRID
    for time in times:
        index = int(np.ceil((time - FIRST_FRAME_TIME) / FRAME_STEP - 1e-6)) + 1
        film = C.read_image('%s/f%03d.png' % (frames_dir, index)).astype(np.float32)
        ours = C.read_image('%s/f%03d.png' % (godot_dir, index)).astype(np.float32)
        lf, lo = film.mean(2), ours.mean(2)
        d = (lo - lf)[mask]
        warm = ((ours[..., 2] - ours[..., 0]) - (film[..., 2] - film[..., 0]))[mask].mean()
        hf = lf - cv2.GaussianBlur(lf, (0, 0), LIGHT_HIGHPASS_SIGMA)
        ho = lo - cv2.GaussianBlur(lo, (0, 0), LIGHT_HIGHPASS_SIGMA)
        ratios = []
        for j in range(gy):
            for i in range(gx):
                y0, y1, x0, x1 = j * C.FRAME_H // gy, (j + 1) * C.FRAME_H // gy, i * C.FRAME_W // gx, (i + 1) * C.FRAME_W // gx
                m = mask[y0:y1, x0:x1]
                ratios.append(ho[y0:y1, x0:x1][m].std() / max(hf[y0:y1, x0:x1][m].std(), LIGHT_MIN_STD))
        print('| %.2f | %.2f | %.1f…%.1f | %+.2f | %.2f（%.2f…%.2f） | %s |' % (FIRST_FRAME_TIME + (index - 1) * FRAME_STEP, np.abs(d).mean(), np.percentile(d, 5), np.percentile(d, 95), warm, np.median(ratios), np.percentile(ratios, 10), np.percentile(ratios, 90), '留出' if time in LIGHT_HOLDOUTS else ''))


def godot_tables(frames_dir, godot_dir, indices, count):
    print()
    print('| 时刻 | 格数 | \\|du\\|、\\|dv\\| 中值 | 相关 ≥ %.1f：格数、\\|du\\|、\\|dv\\| 中值 |' % GRID_STRONG_CORR)
    print('|---|---|---|---|')
    for index in indices:
        cells = grid_offsets(C.read_image('%s/f%03d.png' % (frames_dir, index)), C.read_image('%s/f%03d.png' % (godot_dir, index)))
        strong = cells[cells[:, 2] >= GRID_STRONG_CORR]
        strong_text = '%d、%.2f、%.2f' % (len(strong), np.median(np.abs(strong[:, 0])), np.median(np.abs(strong[:, 1]))) if len(strong) else '0'
        print('| %.2f | %d | %.2f、%.2f | %s |' % (FIRST_FRAME_TIME + (index - 1) * FRAME_STEP, len(cells), np.median(np.abs(cells[:, 0])), np.median(np.abs(cells[:, 1])), strong_text))
    mask = np.ones((C.FRAME_H, C.FRAME_W), bool)
    for x0, x1, y0, y1 in C.UI_RECTS:
        mask[max(y0 - UI_MARGIN_PX, 0):y1 + UI_MARGIN_PX, max(x0 - UI_MARGIN_PX, 0):x1 + UI_MARGIN_PX] = False

    def luma(path):
        return cv2.GaussianBlur(cv2.cvtColor(C.read_image(path), cv2.COLOR_BGR2GRAY).astype(np.float32), (0, 0), CURVE_BLUR_PX)

    light_table(frames_dir, godot_dir, count)
    print()
    print('相邻帧亮度差（低通，遮掉 UI），时刻 原片 我们：')
    previous = None
    for index in range(1, count + 1):
        current = luma('%s/f%03d.png' % (frames_dir, index)), luma('%s/f%03d.png' % (godot_dir, index))
        if previous:
            print('%.2f %.2f %.2f' % (FIRST_FRAME_TIME + (index - 1) * FRAME_STEP, np.abs(current[0] - previous[0])[mask].mean(), np.abs(current[1] - previous[1])[mask].mean()))
        previous = current


def main():
    argv = sys.argv[1:]

    def option(name, default):
        return argv[argv.index(name) + 1] if name in argv else default

    frames_dir = argv[0]
    with open(option('--motion', MOTION_FILE), encoding='utf-8') as fh:
        motion = json.load(fh)
    frames = motion['frames']
    tracks = {}
    for path in [p for p in option('--tracks', '').split(',') if p]:
        with open(path, encoding='utf-8') as fh:
            tracks.update(json.load(fh))
    times = [float(v) for v in option('--times', ','.join(str(t) for t in DEFAULT_TIMES)).split(',')]
    overlay_dir = option('--overlay', '')
    indices = [int(np.ceil((time - FIRST_FRAME_TIME) / FRAME_STEP - 1e-6)) + 1 for time in times]
    if len(frames) not in indices:
        indices.append(len(frames))
    table = ['| 时刻 | 帧 | 量到的盒子 / 看得到的 | \\|du\\|、\\|dv\\| 均值 | P95、最大 | 超过 3 px | 相关 ≥ 0.6 的窗口：个数、\\|du\\|、\\|dv\\| |', '|---|---|---|---|---|---|---|']
    pulled_table = ['| 时刻 | dy | 跟踪点：个数、\\|du\\|、\\|dv\\| | 窗口：du、dv（相关） |', '|---|---|---|---|']
    for index in indices:
        frame = frames[index - 1]
        image = C.read_image('%s/f%03d.png' % (frames_dir, index))
        frame_e = C.frame_edge(image)
        cam = (np.array(frame['rvec'], float), np.array(frame['tvec'], float), float(motion['f_px']))
        plates = [dict(p, dy=v) for p, v in zip(motion['plates'], frame['dy'])]
        pulled = dict(dx=frame['pulled_dx'], dy=frame['pulled_dy'], dz=frame['pulled_dz'], shear_x=frame['pulled_shear_x'], shear_z=frame['pulled_shear_z'])
        obs, visible = SP.measure(cam, plates, pulled, frame_e)
        s = SP.summarize(obs, visible)
        strong = [o for o in obs if o[4] >= STRONG_CORR]
        strong_text = '%d、%.2f、%.2f' % (len(strong), np.abs([o[2] for o in strong]).mean(), np.abs([o[3] for o in strong]).mean()) if strong else '0'
        if s['windows']:
            table.append('| %.2f | f%03d | %d / %d | %.2f、%.2f | %.1f、%.1f | %.0f%% | %s |' % (frame['t'], index, s['plates'], s['visible'], s['mean_du'], s['mean_dv'], s['p95'], s['max'], 100 * s['over3'], strong_text))
        else:
            table.append('| %.2f | f%03d | 0 / %d | | | | |' % (frame['t'], index, s['visible']))
        windows = pulled_windows(cam, plates, pulled, frame_e)
        windows_text = '，'.join('%s %+.1f %+.1f（%.2f）' % w for w in windows) or '量不到'
        features = pulled_features(cam, pulled, tracks.get('f%03d' % index))
        features_text = '%d、%.2f、%.2f' % features if features else ''
        pulled_table.append('| %.2f | %.0f | %s | %s |' % (frame['t'], frame['pulled_dy'], features_text, windows_text))
        if overlay_dir:
            labels = np.zeros((C.FRAME_H, C.FRAME_W), np.int32)
            C.raster(cam, plates, labels=labels, pulled=pulled)
            mask = outline(labels)
            pulled_id = (C.plate_key_index(dict(r=1, k=0)) + 1) * 16
            is_pulled = (labels >= pulled_id) & (labels < pulled_id + 16)
            result = image.copy()
            result[mask] = OUTLINE
            result[mask & is_pulled] = OUTLINE_PULLED
            C.write_image(os.path.join(overlay_dir, 'overlay_%.2f.jpg' % frame['t']), result, 88)
    print('\n'.join(table))
    print()
    print('\n'.join(pulled_table))
    godot_dir = option('--godot', '')
    if godot_dir:
        godot_tables(frames_dir, godot_dir, indices, len(frames))


if __name__ == '__main__':
    main()
