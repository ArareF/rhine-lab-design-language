# 定稿世界的权重：先用 28、31s 解 Box 的四个亮度、世界色偏和标签、方块的反照率倍数，再固定这些解 26s 的亮度、局部光和导光条。
# 用法：fit_final.py <basis.py 的目录>。打印的是相对当前配方的结果：BOX、SHOT、tint、标签和方块的倍数。
import os, sys
import numpy as np
from scipy.optimize import least_squares
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import fit_common as FC

d = sys.argv[1]
T = FC.targets(['28', '31', '26'])
BOXB = ['DOME', 'KEY', 'FILL', 'LOW']
V = {fr: {b: FC.probe_vals(os.path.join(d, '%s_%s.exr' % (fr, b)), fr) for b in ['B0'] + BOXB} for fr in ('28', '31')}
V['26'] = {b: FC.probe_vals(os.path.join(d, '26_%s.exr' % b), '26') for b in ['B0', 'DOME', 'KEY', 'FILL', 'GOLD', 'L1']}
rows = [(fr, n) for fr in ('28', '31') for n in FC.USE[fr] if n in T[fr]]
Tgt = np.array([T[fr][n] for fr, n in rows])
LABEL_P, BLOCK_P = ('label', 'pull_label'), ('block', 'pull_block', 'arr_block')


def box_model(x):
    # x: dome key fill low tr tb lr lg lb br bg bb
    t = np.array([x[4], 1, x[5]])
    out = []
    for fr, n in rows:
        v = V[fr]['B0'][n] + sum(x[i] * t * V[fr][b][n] for i, b in enumerate(BOXB))
        if n in LABEL_P:
            v = v * x[6:9]
        elif n in BLOCK_P:
            v = v * x[9:12]
        out.append(v)
    return np.array(out)


# 内区比边框亮、比标签亮这两个关系另外加权
def box_resid(x):
    m = FC.lin2srgb(box_model(x))
    r = (m - Tgt).ravel()
    extra = []
    for fr in ('28', '31'):
        idx = {n: i for i, (f, n) in enumerate(rows) if f == fr}
        extra.append((m[idx['cover_R']] - m[idx['border']]) - (Tgt[idx['cover_R']] - Tgt[idx['border']]))
    return np.concatenate([r, np.concatenate(extra)])


lo = [0, 0, 0, 0, .5, .5, .5, .5, .5, .5, .5, .5]
hi = [3, 10, 5, 10, 2, 2, 1.3, 1.3, 1.3, 2, 2, 2]
r = least_squares(box_resid, [.85, .95, .3, .32, 1, 1, 1, 1, 1, 1, 1, 1], bounds=(lo, hi), max_nfev=200)
x = r.x
m = FC.lin2srgb(box_model(x))
print('BOX dome %.3f key %.3f fill %.3f low %.3f | 色偏 R %.3f B %.3f | 标签倍数 %s | 方块倍数 %s' % (x[0], x[1], x[2], x[3], x[4], x[5], np.round(x[6:9], 3), np.round(x[9:12], 3)))
print('Box rms %.2f' % np.sqrt(((m - Tgt) ** 2).mean()))
for (fr, n), a, b in zip(rows, Tgt, m):
    if fr == '28':
        print(' %s %-10s o %s m %s d %s RB %d/%d' % (fr, n, np.round(a).astype(int).tolist(), np.round(b).astype(int).tolist(), np.round(b - a).astype(int).tolist(), a[0] - a[2], b[0] - b[2]))

t = np.array([x[4], 1, x[5]])
AL, AB = x[6:9], x[9:12]
rows26 = FC.USE['26']
Tgt26 = np.array([T['26'][n] for n in rows26])
W26 = np.array([{'mid': .7, 'll_warm': .6, 'll_end': .6}.get(n, 1) for n in rows26])[:, None]


def shot_model(y):
    # y: dome key fill L1(×100W) gold
    out = []
    for n in rows26:
        V6 = V['26']
        v = V6['B0'][n] + (y[0] * V6['DOME'][n] + y[1] * V6['KEY'][n] + y[2] * V6['FILL'][n]) * t + y[3] * V6['L1'][n] + y[4] * V6['GOLD'][n]
        if n in LABEL_P:
            v = v * AL
        elif n in BLOCK_P:
            v = v * AB
        out.append(v)
    return np.array(out)


r2 = least_squares(lambda y: ((FC.lin2srgb(shot_model(y)) - Tgt26) * W26).ravel(), [.3, 12, 2.8, .7, 1], bounds=([0, 0, 0, 0, 0], [2, 40, 10, 5, 10]), max_nfev=200)
y = r2.x
m6 = FC.lin2srgb(shot_model(y))
print('SHOT dome %.3f key %.2f fill %.2f L1 %.0fW gold %.2f rms %.2f' % (y[0], y[1], y[2], y[3] * 100, y[4], np.sqrt(((m6 - Tgt26) ** 2).mean())))
for n, a, b in zip(rows26, Tgt26, m6):
    print('  %-10s o %s m %s d %s RB %d/%d' % (n, np.round(a).astype(int).tolist(), np.round(b).astype(int).tolist(), np.round(b - a).astype(int).tolist(), a[0] - a[2], b[0] - b[2]))
