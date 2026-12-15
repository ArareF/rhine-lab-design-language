# 配方第七轮阶段 4：按现在的淡出把原片反算回无淡出，解全球面每区的权重（非负，RGB 分开），看光从哪来。基底是 sky_render.py --basis 的线性 EXR。
# 残差按"套上淡出、编码成 8 位以后"的差来算：淡出把对比度压了 (1 − f)，在无淡出的线性值上直接拟合，f 大的地方噪声放大、暗处权重太小。
# 用法（从项目根目录）：
#   fit_sky.py 基底目录 --out 结果.json [--preview 线性叠加.png] [--nofade 无淡出.png] [--bases DOME,K_0_30,...] [--ridge 0.002] [--fix GOLD=1,LABEL=1] [--fade "9 个数"]
#       [--pulled --pulled-weight 2] [--face-weight block=4,end=2] [--greedy N --keep GOLD] [--search "A1,A2;B1,B2"]
#   --bases 不给就用目录里所有的 DOME、K_*，加 GOLD、LABEL。--fix：这些基底的权重固定，不参与解（三个通道同一个数，或 GOLD=1:0.7:0.42 分通道）
#   --preview、--nofade 放大到 1920×1080，可以直接给 face_stats.py、grid_eval.py、baked_fade_fit.py。天空图用 sky_plot.py 画
import argparse
import glob
import itertools
import json
import math
import os
import sys

os.environ['OPENCV_IO_ENABLE_OPENEXR'] = '1'
import cv2
import numpy as np
from scipy.optimize import nnls

HERE = os.path.dirname(os.path.abspath(__file__))
sys.dont_write_bytecode = True
sys.path.insert(0, HERE)
from recipe7_common import FRAME, fade_at, fade_recipe, to_encoded, to_linear

UI_RECTS = [(40, 345, 105, 235), (950, 1300, 495, 555), (70, 100, 465, 585), (430, 455, 560, 580), (935, 960, 465, 585),
            (1295, 1320, 465, 585), (935, 1920, 592, 608), (880, 1050, 1015, 1060), (1570, 1880, 945, 975)]
PULLED_MASK = 'captures/recipe7/stage1/pulled_mask.png'
F_MAX = 0.75          # f 再大的地方反算不可靠，也不算
STRIDE = 2            # 基底分辨率上每隔几个像素取一个
B0_MIN = 0.02         # 相机直接看到背景的像素不算
IRLS_ROUNDS = 3
MIN_LIGHT = 1e-3
FACE_CODES = dict(top=[0], end=[1], front=[2], block=[3, 4])


def read_exr(path):
    im = cv2.imread(path, cv2.IMREAD_UNCHANGED)
    if im is None:
        raise IOError(path)
    return np.clip(im[..., :3], 0, None)[..., ::-1].astype(np.float32)  # RGB


def read_image(path):
    return cv2.imdecode(np.fromfile(path, np.uint8), cv2.IMREAD_COLOR)[..., ::-1].astype(np.float32) / 255


def write_png(path, rgb):
    ok, buf = cv2.imencode('.png', np.clip(rgb[..., ::-1] * 255 + 0.5, 0, 255).astype(np.uint8))
    open(path, 'wb').write(buf.tobytes())


def face_labels(W, H):
    # 每个像素属于哪块盒子哪个面（path_common.raster 的编码：除 16 的余数是面）。放到基底的分辨率
    sys.path.insert(0, os.path.normpath(os.path.join(HERE, '..')))
    import path_common as C
    shot = C.load_shot()
    labels = np.zeros((C.FRAME_H, C.FRAME_W), np.int32)
    C.raster((shot['rvec'], shot['tvec'], shot['f_px']), shot['plates'], labels=labels, pulled=shot['pulled'])
    return cv2.resize(labels, (W, H), interpolation=cv2.INTER_NEAREST)


def irls_slope(model, bg, fv):
    # 残差权重：d(sRGB(fade(m)))/dm。out = bg·(m/bg)^(1−f)，d out/d m = (1−f)·out/m；sRGB'(out) ≈ 1.055/2.4·out^(1/2.4−1)
    out = bg * np.power(np.maximum(model, MIN_LIGHT) / bg, 1 - fv)
    return (1 - fv) * out / np.maximum(model, MIN_LIGHT) * 1.055 / 2.4 * np.power(np.maximum(out, 0.003), 1 / 2.4 - 1)


def solve(names, A, target, offset, slope, ridge):
    # 每个通道一个非负最小二乘。返回总残差和权重
    weights = np.zeros((len(names), 3))
    cost = 0.0
    for c in range(3):
        matrix = np.stack([A[n][:, c] * slope[:, c] for n in names], 1).astype(np.float64)
        rhs = ((target[:, c] - offset[:, c]) * slope[:, c]).astype(np.float64)
        damp = math.sqrt(ridge * np.mean(np.sum(matrix * matrix, 0)))
        weights[:, c], norm = nnls(np.vstack((matrix, damp * np.eye(len(names)))), np.concatenate((rhs, np.zeros(len(names)))), maxiter=20 * len(names))
        cost += norm * norm
    return cost, weights


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('dir')
    parser.add_argument('--out')
    parser.add_argument('--preview')
    parser.add_argument('--nofade', help='线性叠加的结果，不套淡出，给 baked_fade_fit.py')
    parser.add_argument('--film', default='reference/frames/pv_0026.png')
    parser.add_argument('--bases')
    parser.add_argument('--ridge', type=float, default=0.002)
    parser.add_argument('--fix', default='')
    parser.add_argument('--greedy', type=int, default=0, help='逐盏加，最多几盏')
    parser.add_argument('--search', default='', help='候选组：A1,A2;B1,B2，每组挑一个。这些名字也要列在 --bases 里')
    parser.add_argument('--search-top', type=int, default=6)
    parser.add_argument('--pulled-weight', type=float, default=1.0)
    parser.add_argument('--pulled', action='store_true', help='抽出盒也算（不淡出）')
    parser.add_argument('--face-weight', default='', help='按面的权重，如 block=4,end=2')
    parser.add_argument('--keep', default='', help='逐盏加时一开始就有的基底，逗号分隔')
    parser.add_argument('--fade', default=None, help='9 个数：中心 u v、半轴右左上下、指数、起止半径，不给就读配方')
    args = parser.parse_args()
    names = args.bases.split(',') if args.bases else ['DOME'] + sorted(os.path.basename(p)[:-4] for p in glob.glob(os.path.join(args.dir, 'K_*.exr'))) + ['GOLD', 'LABEL']
    fixed = {}
    for item in filter(None, args.fix.split(',')):
        key, value = item.split('=')
        values = [float(v) for v in value.split(':')]
        fixed[key] = values * 3 if len(values) == 1 else values
    b0 = read_exr(os.path.join(args.dir, 'B0.exr'))
    H, W = b0.shape[:2]
    film_full = read_image(args.film)
    film = cv2.resize(film_full, (W, H), interpolation=cv2.INTER_AREA)
    mask_full = read_image(PULLED_MASK)[..., 1]
    pulled = cv2.resize(mask_full, (W, H), interpolation=cv2.INTER_AREA) > 0.01
    p = fade_recipe()
    if args.fade:
        v = [float(a) for a in args.fade.split()]
        p.update(center=v[:2], axes=v[2:6], power=v[6], range=v[7:9])
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    f = fade_at((xx + 0.5) / W, 1 - (yy + 0.5) / H, p).astype(np.float32)
    ui = np.zeros((H, W), bool)
    s = W / FRAME[0]
    for x0, x1, y0, y1 in UI_RECTS:
        ui[int(y0 * s):int(y1 * s) + 1, int(x0 * s):int(x1 * s) + 1] = True
    valid = (f < F_MAX) & ~pulled & ~ui & (b0.max(-1) < B0_MIN)
    fit_f = f.copy()
    inside = np.zeros((H, W), bool)
    if args.pulled:
        # 抽出盒也进来（不淡出）：简化成几盏光时它不能变差
        inside = cv2.erode((cv2.resize(mask_full, (W, H), interpolation=cv2.INTER_AREA) > 0.99).astype(np.uint8), np.ones((3, 3), np.uint8)) > 0
        valid |= inside & ~ui
        fit_f[inside] = 0.0
    valid &= (np.arange(H)[:, None] % STRIDE == 0) & (np.arange(W)[None, :] % STRIDE == 0)
    bg = to_linear(np.array(p['color'], np.float32))
    film_lin = to_linear(film)
    fv = fit_f[valid][:, None]
    # 方块、近端面像素少，按面给权重，否则解的时候没人管它们
    pixel_weight = np.ones((valid.sum(), 1), np.float32)
    if args.face_weight:
        labels = face_labels(W, H)
        pixel_weight = np.ones(labels.shape, np.float32)
        for item in args.face_weight.split(','):
            name, value = item.split('=')
            pixel_weight[np.isin(labels % 16, FACE_CODES[name]) & (labels > 0)] = float(value)
        pixel_weight[inside] = args.pulled_weight
        pixel_weight = pixel_weight[valid][:, None]
    # 反算：out = bg·(light/bg)^(1−f) → light = bg·(out/bg)^(1/(1−f))
    target = bg * np.power(np.maximum(film_lin[valid], 1e-4) / bg, 1 / (1 - fv))
    images = {n: read_exr(os.path.join(args.dir, n + '.exr')) for n in names + list(fixed)}
    A = {n: images[n][valid] for n in images}
    solve_names = [n for n in names if n not in fixed]
    offset = sum((np.array(fixed[n], np.float32) * A[n] for n in fixed), np.zeros_like(target))
    if args.search:
        # 每组候选挑一个（分号隔开组，逗号隔开候选），所有组合都解一遍，留最好的
        groups = [g.split(',') for g in args.search.split(';')]
        slope0 = irls_slope(np.maximum(target, MIN_LIGHT), bg, fv) * pixel_weight
        scored = []
        for combo in itertools.product(*groups):
            names_now = [n for n in solve_names if n not in sum(groups, [])] + list(combo)
            cost, w = solve(names_now, A, target, offset, slope0, args.ridge)
            scored.append((cost, combo))
        scored.sort(key=lambda s: s[0])
        for cost, combo in scored[:args.search_top]:
            print('%.4f %s' % (cost, ' '.join(combo)))
        solve_names = [n for n in solve_names if n not in sum(groups, [])] + list(scored[0][1])
    if args.greedy:
        # 逐盏加：每步试所有候选，留残差降得最多的。看几盏光够
        chosen = [n for n in args.keep.split(',') if n]
        slope0 = irls_slope(np.maximum(target, MIN_LIGHT), bg, fv) * pixel_weight
        for step in range(args.greedy):
            best = None
            for n in solve_names:
                if n in chosen:
                    continue
                trial = chosen + [n]
                cost, _ = solve(trial, A, target, offset, slope0, args.ridge)
                if best is None or cost < best[0]:
                    best = (cost, n)
            chosen.append(best[1])
            _, w = solve(chosen, A, target, offset, slope0, args.ridge)
            total = offset + np.stack([sum(w[i, c] * A[n][:, c] for i, n in enumerate(chosen)) for c in range(3)], 1)
            err = (to_encoded(bg * np.power(np.maximum(total, MIN_LIGHT) / bg, 1 - fv)) - film[valid]) * 255
            print('%2d 盏 +%-11s |dL| %.2f  R−B 差 %.2f  | %s' % (len(chosen), best[1], np.abs(err.mean(1)).mean(), (err[:, 0] - err[:, 2]).mean(),
                  '; '.join('%s %.2f,%.2f,%.2f' % (n, w[i, 0], w[i, 1], w[i, 2]) for i, n in enumerate(chosen))))
        solve_names = chosen
    weights = np.zeros((len(solve_names), 3))
    model = np.maximum(target, MIN_LIGHT)
    for _ in range(IRLS_ROUNDS):
        _, weights = solve(solve_names, A, target, offset, irls_slope(model, bg, fv) * pixel_weight, args.ridge)
        model = offset + np.stack([sum(weights[i, c] * A[n][:, c] for i, n in enumerate(solve_names)) for c in range(3)], 1)
    out = bg * np.power(np.maximum(model, MIN_LIGHT) / bg, 1 - fv)
    err = (to_encoded(out) - film[valid]) * 255
    print('像素 %d，线性叠加、套淡出后对原片：|dL| %.2f，dL %.2f，R−B 差 %.2f' % (valid.sum(), np.abs(err.mean(1)).mean(), err.mean(), (err[:, 0] - err[:, 2]).mean()))
    result = {n: [round(float(v), 4) for v in weights[i]] for i, n in enumerate(solve_names)}
    result.update(fixed)
    # 画面上的亮度有多少来自哪一片（线性值的平均）
    share = {}
    for n, v in result.items():
        part = float((np.array(v, np.float32) * A[n]).mean())
        if n.startswith('K_'):
            _, a, e = n.split('_')
            a, e = float(a), float(e)
            group = '后半球(|方位|<90)' if abs(a) < 90 else ('正侧(|方位|=90)' if abs(a) == 90 else '前半球(|方位|>90)')
            share[group] = share.get(group, 0.0) + part
        else:
            share[n] = share.get(n, 0.0) + part
    whole = sum(share.values())
    print('亮度来源：' + '，'.join('%s %.0f%%' % (k, 100 * v / whole) for k, v in sorted(share.items(), key=lambda kv: -kv[1])))
    order = sorted(result, key=lambda n: -np.mean(result[n]))
    for n in order:
        if max(result[n]) > 0.005:
            v = result[n]
            print('  %-12s %.3f %.3f %.3f  R/B %.2f' % (n, v[0], v[1], v[2], v[0] / max(v[2], 1e-3)))
    if args.out:
        json.dump(result, open(args.out, 'w', encoding='utf-8'), indent=0)
    if args.preview:
        # 线性叠加的结果套上淡出，放大到 1920×1080，可以直接给 face_stats.py、grid_eval.py。抽出盒不淡出，背景取 B0
        total = b0 + sum(np.array(result[n], np.float32) * images[n] for n in result)
        faded = bg * np.power(np.maximum(total, MIN_LIGHT) / bg, 1 - f[..., None])
        keep = (cv2.resize(mask_full, (W, H), interpolation=cv2.INTER_AREA))[..., None]
        shown = to_encoded(total * keep + faded * (1 - keep))
        write_png(args.preview, cv2.resize(shown.astype(np.float32), FRAME, interpolation=cv2.INTER_LINEAR))
    if args.nofade:
        total = b0 + sum(np.array(result[n], np.float32) * images[n] for n in result)
        write_png(args.nofade, cv2.resize(to_encoded(total).astype(np.float32), FRAME, interpolation=cv2.INTER_LINEAR))


if __name__ == '__main__':
    main()
