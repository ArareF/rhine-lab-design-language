# array_motion 的屏幕淡出轨道和图集混合（方案和记录见 docs/lab-notes/array-motion.md M2）。模型、分数和 light_scan/baked_fade_fit.py 一样，这里逐时刻拟合。
# 先截三串（Timeline 的 sequence_dir，绝对路径）：
#   godot ... --shot=array_motion --node.Timeline:sequence_dir=<A> --node.Timeline:fade_enabled=false --node.Timeline:atlas_mix_override=0.0   只看 V，无淡出
#   godot ... --shot=array_motion --node.Timeline:sequence_dir=<B> --node.Timeline:fade_enabled=false --node.Timeline:atlas_mix_override=1.0   只看锥，无淡出
#   godot ... --shot=array_motion --node.Timeline:sequence_dir=<C> --node.Timeline:fade_enabled=false --node.Array:visible=false               只有抽出盒（从分数里扣掉）
#   godot ... --shot=array_motion --node.Timeline:sequence_dir=<U> --node.Timeline:fade_enabled=false --node.Timeline:atlas_mix_override=2.0   只看盒子升走以后，无淡出
# 混合在这里离线做：同一个像素的两张图按显示线性值混，和着色器的 mix 一样（盒子的边上差一点）。
# 用法（目录都是 原片帧 A B C U 五个）：
#   motion_fade_fit.py mix 原片帧 A B C U [--times 24.24,24.36,...] [--second]  每个时刻试一串 atlas_mix，每个都重拟合淡出，打印分数，线性混和对数混都试。--second 试 1–2（锥 → 升走以后）
#   都可以带 --suffix _quick（读写 motion_24_27_quick.json、motion_tracks_quick.json）；fit 可以带 --from 秒（这之前不重拟合）
#   motion_fade_fit.py fit 原片帧 A B C U [--write]                        关键时刻按 motion_24_27.json 的 atlas_mix 拟合（两遍，第二遍拉向第一遍平滑的结果），平滑，--write 写进 shots/motion_tracks.json 的 fade
#   motion_fade_fit.py check 原片帧 A B C U [--times ...]                  不拟合，用文件里的轨道算分数（留出帧）
#   motion_fade_fit.py pulled 原片帧 A B C U [--write]                     抽出盒的 fade_strength：形状用阵列这一刻的，只解强度（盒面露出来的部分，扣掉标签和 UI）。--write 写 tracks 的 pulled_fade
# 简并：半轴和范围可以一起缩放，所以范围固定（FADE_RANGE），只解中心、四个半轴、指数，再做平滑。
import json
import multiprocessing
import os
import sys

import cv2
import numpy as np
from scipy.optimize import minimize

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, 'light_scan'))
import baked_fade_fit as FF
import path_common as C

MOTION_FILE = os.path.join(C.ROOT, 'tools', 'blender', 'shots', 'motion_24_27.json')
TRACKS_FILE = os.path.join(C.ROOT, 'tools', 'blender', 'shots', 'motion_tracks.json')
FIRST_FRAME_TIME = 23.84
FRAME_STEP = 0.04
# 两张静帧量到的范围都在这附近（0.043–0.901、0.038–0.890）
FADE_RANGE = (0.04, 0.90)
# 拟合的关键时刻（秒，取不小于它的第一帧）：每 0.2s，运动快的地方密一点。留出帧（24.12、24.52、24.72、25.12、25.72、26.72、27.12、27.32）不在里面
KEY_TIMES = (23.84, 24.0, 24.2, 24.4, 24.6, 24.68, 24.8, 24.88, 25.0, 25.2, 25.4, 25.6, 25.8, 26.0, 26.2, 26.4, 26.6, 26.8, 26.88, 26.96, 27.04, 27.2, 27.4, 27.6, 27.8, 28.0, 28.2)
HOLDOUT_TIMES = (24.12, 24.52, 24.72, 25.12, 25.72, 26.72, 27.12, 27.32)
MIX_CANDIDATES = (0.0, 0.2, 0.4, 0.6, 0.8, 1.0)
DEFAULT_MIX_TIMES = (24.24, 24.36, 24.48, 24.6, 24.72, 24.84, 24.96)
ITERATIONS = 500
# mix 模式只比较比例，迭代少一点（比例之间热启动）；并行几个进程
MIX_ITERATIONS = 200
MAX_WORKERS = 8
# 轨道的平滑（Whittaker，三阶差分，按帧）：半轴、中心、指数。第二遍拟合的 prior 平滑得更重，写轨道时轻一点
SMOOTH_FADE = 20.0
SMOOTH_PRIOR = 400.0
SECOND_ITERATIONS = 300
# 第二遍里拉向 prior 的权重（分数单位 / 对数参数的平方）
PRIOR_WEIGHT = 2.0
# 抽出盒的强度：试的范围、平滑；露出来的盒面少于这么多像素（1/3 分辨率）的时刻不量，用相邻的
PULLED_STRENGTHS = np.arange(0.0, 1.201, 0.02)
PULLED_MIN_PIXELS = 1500
PULLED_SMOOTH = 200.0
# 分数 = |dL| + 这个权重 × |R−B 差|：|dL| 对强度很平（0.3 和 0.44 差 0.1），冷暖差得多（用户看的是黄不黄）
PULLED_WARM_WEIGHT = 0.5
# 盒面算"露出来"：只有抽出盒的图和全部的图差多少以内（8 位，低通后）；比背景差多少算盒子；往里收多少像素避开边
PULLED_OCCLUDED_DIFF = 6
PULLED_BOX_DIFF = 3
PULLED_ERODE_PX = 7
PULLED_BLUR_SIGMA = 1.5


def frame_of(time):
    return int(np.ceil((time - FIRST_FRAME_TIME) / FRAME_STEP - 1e-6)) + 1


def visible_pulled(whole, only_pulled):
    """只有抽出盒的图，把被阵列挡住的部分换成背景：盒子沉在阵列里的时候，它的轮廓比露出来的大得多，那些像素是阵列，要算分，也要淡出。"""
    bg = np.array(FF.BG_RGB[::-1], np.float32) / 255
    diff = cv2.GaussianBlur(np.abs(whole - only_pulled).max(-1) * 255, (0, 0), PULLED_BLUR_SIGMA)
    box = (np.abs(only_pulled - bg).max(-1) * 255 > PULLED_BOX_DIFF) & (diff < PULLED_OCCLUDED_DIFF)
    # 阵列的颜色碰巧和盒子一样的地方也会算成露出来，只留最大的一块
    count, labels, stats, _ = cv2.connectedComponentsWithStats(box.astype(np.uint8), connectivity=8)
    if count > 1:
        box = labels == 1 + int(np.argmax(stats[1:, cv2.CC_STAT_AREA]))
    return np.where(box[..., None], only_pulled, bg)


def load_problem(dirs, index, mix, log_mix=False):
    film_dir, a_dir, b_dir, c_dir, u_dir = dirs
    film = FF.read('%s/f%03d.png' % (film_dir, index))
    first, second = (a_dir, b_dir) if mix <= 1.0 else (b_dir, u_dir)
    a = FF.to_linear(FF.read('%s/f%03d.png' % (first, index)))
    b = FF.to_linear(FF.read('%s/f%03d.png' % (second, index)))
    mix = mix if mix <= 1.0 else mix - 1.0
    if log_mix:
        mixed = np.exp((1.0 - mix) * np.log(np.maximum(a, 1e-4)) + mix * np.log(np.maximum(b, 1e-4)))
    else:
        mixed = (1.0 - mix) * a + mix * b
    return FF.FadeProblem(FF.to_encoded(mixed), film, visible_pulled(FF.read('%s/f%03d.png' % (a_dir, index)), FF.read('%s/f%03d.png' % (c_dir, index))), C.UI_RECTS)


def full(x):
    return list(x) + list(FADE_RANGE)


def fit(problem, start, iterations=ITERATIONS):
    def score(x):
        if min(x[2:6]) <= 0.05 or x[6] < 1:
            return 1e3
        return problem.score(full(x))

    result = minimize(score, start, method='Nelder-Mead', options=dict(maxiter=iterations, xatol=1e-3, fatol=1e-3))
    return result.x, result.fun


def whittaker(values, gaps, smooth):
    from scipy.sparse import diags, eye
    from scipy.sparse.linalg import spsolve
    n = len(values)
    weight = np.ones(n)
    weight[list(gaps)] = 0.0
    d = eye(n, format='csr')
    for _ in range(3):
        d = d[1:] - d[:-1]
    w = diags(weight)
    return spsolve((w + smooth * d.T @ d).tocsc(), w @ np.nan_to_num(values))


def mix_one_time(job):
    """一个时刻：每个混合比例都重拟合淡出（前一个比例热启动），返回打印的行。"""
    dirs, frame, index, offset = job
    lines = []
    for log_mix in (False, True):
        cells = []
        best = None
        start = frame['fade'][:7]
        for mix in [v + offset for v in MIX_CANDIDATES]:
            problem = load_problem(dirs, index, mix, log_mix)
            start, value = fit(problem, start, MIX_ITERATIONS)
            m = problem.measure(problem.render(full(start)))
            cells.append('%.1f：%.2f（%.2f、%.3f、%+.1f）' % (mix, value, *m))
            if best is None or value < best[0]:
                best = (value, mix)
        lines.append('%.2f %.3f %s 最好 %.1f | %s' % (frame['t'], frame['atlas_mix'], '对数' if log_mix else '线性', best[1], ' '.join(cells)))
    return lines


def run_mix(dirs, times, motion, offset):
    print('时刻 文件里的 atlas_mix | 每个混合比例：分数（|dL|、对比度对数差、R−B 差）')
    jobs = [(dirs, motion['frames'][frame_of(t) - 1], frame_of(t), offset) for t in times]
    with multiprocessing.Pool(min(len(jobs), MAX_WORKERS)) as pool:
        for lines in pool.imap(mix_one_time, jobs):
            print(chr(10).join(lines), flush=True)


def fit_key(job):
    """一个关键时刻拟合一次。prior 不是空的话，分数里加一项，拉向 prior（对数空间，半轴、指数；中心直接比）。"""
    dirs, index, mix, start, prior, iterations = job
    problem = load_problem(dirs, index, mix)
    if prior is None:
        x, value = fit(problem, start, iterations)
    else:
        def score(x):
            if min(x[2:6]) <= 0.05 or x[6] < 1:
                return 1e3
            return problem.score(full(x)) + PRIOR_WEIGHT * float(np.sum((to_track(x) - to_track(prior)) ** 2))
        result = minimize(score, start, method='Nelder-Mead', options=dict(maxiter=iterations, xatol=1e-3, fatol=1e-3))
        x, value = result.x, problem.score(full(result.x))
    return index, x, value, problem.measure(problem.render(full(x)))


def to_track(x):
    """平滑用的空间：中心不变，半轴、指数取对数（要保持正的，缩放的变化也更均匀）。"""
    y = np.array(x, float)
    y[2:7] = np.log(np.maximum(y[2:7], 1e-3))
    return y


def from_track(y):
    x = np.array(y, float)
    x[2:7] = np.exp(x[2:7])
    return x


def smooth_track(fitted, n, smooth):
    """{帧号: 7 个参数} → n×7，关键帧之外是空的，平滑时跳过。"""
    series = np.full((n, 7), np.nan)
    for index, x in fitted.items():
        series[index - 1] = to_track(x)
    gaps = [i for i in range(n) if np.isnan(series[i, 0])]
    # 头尾的帧不是关键帧时按关键帧外推不可靠，whittaker 的三阶差分会接着走，这里关键帧盖住了两头
    track = np.stack([whittaker(series[:, j], gaps, smooth) for j in range(7)], axis=1)
    return np.array([from_track(v) for v in track])


def run_fit(dirs, motion, write, tracks_file, from_time=None):
    frames = motion['frames']
    n = len(frames)
    all_indices = [frame_of(t) for t in KEY_TIMES]
    # --from：这一刻之前不重拟合，关键帧用文件里的值接上
    indices = [i for i in all_indices if from_time is None or frames[i - 1]['t'] >= from_time]
    kept = [(i, np.array(frames[i - 1]['fade'][:7])) for i in all_indices if i not in indices]
    with multiprocessing.Pool(MAX_WORKERS) as pool:
        # 第一遍：每个时刻各自拟合，起点是文件里现在的轨道
        first = pool.map(fit_key, [(dirs, i, frames[i - 1]['atlas_mix'], frames[i - 1]['fade'][:7], None, ITERATIONS) for i in indices])
        for index, x, value, m in first:
            print('第一遍 f%03d %.2f mix %.2f 分数 %.2f（|dL| %.2f，对比度对数差 %.3f，R−B 差 %+.2f）%s' % (index, frames[index - 1]['t'], frames[index - 1]['atlas_mix'], value, *m, np.round(x, 3).tolist()), flush=True)
        # 第二遍：分数很平，相邻时刻会跳到不同的解。拉向第一遍平滑的结果再拟合一次
        prior = smooth_track(dict(kept) | {index: x for index, x, _, _ in first}, n, SMOOTH_PRIOR)
        second = pool.map(fit_key, [(dirs, i, frames[i - 1]['atlas_mix'], prior[i - 1], prior[i - 1], SECOND_ITERATIONS) for i in indices])
    fitted = dict(kept)
    for index, x, value, m in second:
        fitted[index] = x
        print('第二遍 f%03d %.2f 分数 %.2f（|dL| %.2f，对比度对数差 %.3f，R−B 差 %+.2f）%s' % (index, frames[index - 1]['t'], value, *m, np.round(x, 3).tolist()), flush=True)
    smooth = smooth_track(fitted, n, SMOOTH_FADE)
    for index in sorted(indices):
        problem = load_problem(dirs, index, frames[index - 1]['atlas_mix'])
        print('平滑后 f%03d %.2f：|dL| %.2f，对比度对数差 %.3f，R−B 差 %+.2f %s' % (index, frames[index - 1]['t'], *problem.measure(problem.render(full(smooth[index - 1]))), np.round(smooth[index - 1], 3).tolist()))
    if write:
        with open(tracks_file, encoding='utf-8') as fh:
            tracks = json.load(fh)
        tracks['fade'] = [dict(t=frames[i]['t'], fade=[round(float(v), 4) for v in full(smooth[i])]) for i in range(n)]
        with open(tracks_file, 'w', encoding='utf-8') as fh:
            json.dump(tracks, fh, ensure_ascii=False, indent=1)
        print('写好', tracks_file)


def pulled_mask(film, a, c, frame, f_px):
    """1/3 分辨率的盒面：是盒子、没被阵列挡、不是标签、不是 UI。"""
    H, W = film.shape[:2]
    bg = np.array(FF.BG_RGB[::-1], np.float32) / 255
    box = (np.abs(c - bg).max(-1) * 255 > PULLED_BOX_DIFF).astype(np.uint8)
    box = cv2.erode(box, np.ones((PULLED_ERODE_PX, PULLED_ERODE_PX), np.uint8))
    diff = cv2.GaussianBlur(np.abs(a - c).max(-1) * 255, (0, 0), PULLED_BLUR_SIGMA)
    mask = (box > 0) & (diff < PULLED_OCCLUDED_DIFF)
    for x0, x1, y0, y1 in C.UI_RECTS:
        mask[y0:y1, x0:x1] = False
    plate = dict(dx=frame['pulled_dx'], dy=frame['pulled_dy'], dz=frame['pulled_dz'], shear_x=frame['pulled_shear_x'], shear_z=frame['pulled_shear_z'])
    cam = (np.array(frame['rvec']), np.array(frame['tvec']), f_px)
    label = [(C.LABEL_X0, C.LABEL_Y0, C.BOX_T), (C.LABEL_X1, C.LABEL_Y0, C.BOX_T), (C.LABEL_X1, C.LABEL_Y1, C.BOX_T), (C.LABEL_X0, C.LABEL_Y1, C.BOX_T)]
    hole = np.zeros((H, W), np.uint8)
    cv2.fillConvexPoly(hole, np.round(C.project(cam, C.plate_points(plate, label))).astype(np.int32), 1)
    mask &= cv2.dilate(hole, np.ones((9, 9), np.uint8)) == 0
    return cv2.resize(mask.astype(np.float32), (W // FF.DOWNSCALE, H // FF.DOWNSCALE), interpolation=cv2.INTER_AREA) > 0.99


def run_pulled(dirs, motion, write, tracks_file):
    frames = motion['frames']
    n = len(frames)
    film_dir, a_dir, b_dir, c_dir, _ = dirs
    series = np.full(n, np.nan)
    print('时刻 盒面像素 强度（分数最小）→ |dL|、R−B 差；文件里现在的强度 → |dL|、R−B 差')
    for index in [frame_of(t) for t in KEY_TIMES]:
        frame = frames[index - 1]
        film = FF.read('%s/f%03d.png' % (film_dir, index))
        a = FF.read('%s/f%03d.png' % (a_dir, index))
        c = FF.read('%s/f%03d.png' % (c_dir, index))
        mask = pulled_mask(film, a, c, frame, float(motion['f_px']))
        problem = FF.FadeProblem(c, film, c, C.UI_RECTS)
        pixels = int(mask.sum())
        if pixels < PULLED_MIN_PIXELS:
            print('%.2f %d 太少，不量' % (frame['t'], pixels))
            continue
        f = problem.fade_of(frame['fade'])[..., None]

        def out_of(strength):
            return FF.to_encoded(problem.bg_linear * np.power(np.maximum(problem.N, 1e-4) / problem.bg_linear, 1 - strength * f))

        def errors(strength):
            out = out_of(strength)
            warm = ((out[..., 2] - out[..., 0]) - (problem.F[..., 2] - problem.F[..., 0]))[mask].mean() * 255
            return float(np.abs((FF.luma(out) - FF.luma(problem.F)) * 255)[mask].mean()), float(warm)

        best = min(PULLED_STRENGTHS, key=lambda s: errors(s)[0] + PULLED_WARM_WEIGHT * abs(errors(s)[1]))
        series[index - 1] = best
        print('%.2f %d %.2f → %.2f、%+.1f；%.2f → %.2f、%+.1f' % (frame['t'], pixels, best, *errors(best), frame['pulled_fade'], *errors(frame['pulled_fade'])), flush=True)
    gaps = [i for i in range(n) if np.isnan(series[i])]
    smooth = np.clip(whittaker(series, gaps, PULLED_SMOOTH), 0.0, None)
    print('平滑后：', ' '.join('%.2f:%.2f' % (frames[i]['t'], smooth[i]) for i in range(0, n, 5)))
    if write:
        with open(tracks_file, encoding='utf-8') as fh:
            tracks = json.load(fh)
        tracks['pulled_fade'] = [dict(t=frames[i]['t'], v=round(float(smooth[i]), 4)) for i in range(n)]
        with open(tracks_file, 'w', encoding='utf-8') as fh:
            json.dump(tracks, fh, ensure_ascii=False, indent=1)
        print('写好', tracks_file)


def run_check(dirs, times, motion):
    print('时刻 帧 mix |dL| 对比度对数差 R−B 差（文件里的轨道）')
    for time in times:
        index = frame_of(time)
        frame = motion['frames'][index - 1]
        problem = load_problem(dirs, index, frame['atlas_mix'])
        print('%.2f f%03d %.2f  %.2f %.3f %+.2f' % (frame['t'], index, frame['atlas_mix'], *problem.measure(problem.render(frame['fade']))))


def main():
    argv = sys.argv[1:]

    def option(name, default):
        return argv[argv.index(name) + 1] if name in argv else default

    mode = argv[0]
    dirs = argv[1:6]
    suffix = option('--suffix', '')
    with open(MOTION_FILE.replace('.json', suffix + '.json'), encoding='utf-8') as fh:
        motion = json.load(fh)
    tracks_file = TRACKS_FILE.replace('.json', suffix + '.json')
    if mode == 'mix':
        run_mix(dirs, [float(v) for v in option('--times', ','.join(str(t) for t in DEFAULT_MIX_TIMES)).split(',')], motion, 1.0 if '--second' in argv else 0.0)
    elif mode == 'fit':
        run_fit(dirs, motion, '--write' in argv, tracks_file, float(option('--from', '-1')) if '--from' in argv else None)
    elif mode == 'pulled':
        run_pulled(dirs, motion, '--write' in argv, tracks_file)
    elif mode == 'check':
        run_check(dirs, [float(v) for v in option('--times', ','.join(str(t) for t in HOLDOUT_TIMES)).split(',')], motion)


if __name__ == '__main__':
    main()
