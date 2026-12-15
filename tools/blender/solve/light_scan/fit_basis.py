# 用 basis.py 的线性 EXR 解光的权重。
# 用法：fit_basis.py <目录> 帧列表 [--rgb 基底,基底]（这些基底放开三通道）[--free-albedo]（标签、方块的反照率放开）[--fix 基底=值,...] [排除的量点...]
import os, sys
import numpy as np
from scipy.optimize import least_squares
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import fit_common as FC

d = sys.argv[1]
frames = sys.argv[2].split(',')
RGBS = sys.argv[sys.argv.index('--rgb') + 1].split(',') if '--rgb' in sys.argv else []
FIX = dict((a.split('=')[0], float(a.split('=')[1])) for a in sys.argv[sys.argv.index('--fix') + 1].split(',')) if '--fix' in sys.argv else {}
FREE_ALB = '--free-albedo' in sys.argv
TINT = '--tint' in sys.argv      # 世界（穹顶、光带、主光、补光）共用一个色偏，G=1
WORLD = ('DOME', 'KEY', 'FILL', 'LOW')
OPTS = ('--rgb', '--fix')
EXCL = set(a for i, a in enumerate(sys.argv) if i >= 3 and not a.startswith('--') and sys.argv[i - 1] not in OPTS)

T = FC.targets(frames)
names = ['DOME', 'KEY', 'FILL', 'LOW', 'FLOOR', 'GOLD', 'L1']
V = {}
for fr in frames:
    V[fr] = {}
    for b in ['B0'] + names:
        p = os.path.join(d, '%s_%s.exr' % (fr, b))
        if os.path.exists(p):
            V[fr][b] = FC.probe_vals(p, fr)
present = [b for b in names if any(b in V[fr] for fr in frames)]
BASES = [b for b in present if b not in FIX]
rows = [(fr, n) for fr in frames for n in FC.USE[fr] if n in T[fr] and n not in EXCL and fr + ':' + n not in EXCL]
Tgt = np.array([T[fr][n] for fr, n in rows])
idx = {}
k = 0
for b in BASES:
    idx[b] = k
    k += 3 if b in RGBS else 1
NB = k
LABEL_P, BLOCK_P = ('label', 'pull_label'), ('block', 'pull_block', 'arr_block')


def weight(w, b):
    if b in FIX:
        return FIX[b]
    return w[idx[b]:idx[b] + 3] if b in RGBS else w[idx[b]]


def model(w):
    out = []
    for fr, n in rows:
        v = V[fr]['B0'][n].copy()
        for b in present:
            if b in V[fr]:
                t = np.array([w[-2], 1.0, w[-1]]) if TINT and b in WORLD else 1.0
                v = v + weight(w, b) * t * V[fr][b][n]
        if FREE_ALB:
            if n in LABEL_P:
                v = v * w[NB:NB + 3]
            elif n in BLOCK_P:
                v = v * w[NB + 3:NB + 6]
        out.append(v)
    return np.array(out)


nv = NB + (6 if FREE_ALB else 0) + (2 if TINT else 0)
x0 = np.full(nv, 0.3)
hi = np.full(nv, 60.0)
if FREE_ALB:
    x0[NB:NB + 6] = 1.0
    hi[NB:NB + 6] = (1.14, 1.15, 1.2, 1.7, 1.9, 2.2)   # 不超过反照率 1
if TINT:
    x0[-2:] = 1.0
    hi[-2:] = 2.0
res = least_squares(lambda w: (FC.lin2srgb(model(w)) - Tgt).ravel(), x0, bounds=(np.zeros(nv), hi), max_nfev=200)
w = res.x
m = FC.lin2srgb(model(w))
print('RMS %.2f' % np.sqrt(((m - Tgt) ** 2).mean()), {fr: round(float(np.sqrt(((m - Tgt)[[i for i, r in enumerate(rows) if r[0] == fr]] ** 2).mean())), 2) for fr in frames})
print('权重', {b: np.round(weight(w, b), 3).tolist() for b in present})
if FREE_ALB:
    print('反照率倍数 标签 %s 方块 %s' % (np.round(w[NB:NB + 3], 3), np.round(w[NB + 3:NB + 6], 3)))
if TINT:
    print('世界色偏 R %.3f G 1 B %.3f' % (w[-2], w[-1]))
for (fr, n), a, b in zip(rows, Tgt, m):
    print(' %s %-10s o %s m %s d %s RB %d/%d' % (fr, n, np.round(a).astype(int).tolist(), np.round(b).astype(int).tolist(), np.round(b - a).astype(int).tolist(), a[0] - a[2], b[0] - b[2]))
