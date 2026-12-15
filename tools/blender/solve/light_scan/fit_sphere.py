# 反向打光：用 sphere_basis.py 的线性 EXR，解世界在各方向上的亮度（非负），看哪个方向的光能同时解释 26、28、31s。
# 用法：fit_sphere.py <目录> 帧列表 [--rgb]（--rgb：每个方向的颜色也放开）[--no 26]
import os, sys, glob, re, json
os.environ['OPENCV_IO_ENABLE_OPENEXR'] = '1'
import cv2
import numpy as np
from scipy.optimize import lsq_linear, least_squares
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import probes3 as P

d = sys.argv[1]
frames = sys.argv[2].split(',')
RGB = '--rgb' in sys.argv
OPTS = ('--reg', '--only', '--ban', '--groups')
EXCL = set(a for i, a in enumerate(sys.argv) if i >= 3 and not a.startswith('--') and sys.argv[i - 1] not in OPTS)


def lin2srgb(x):
    x = np.clip(x, 1e-6, None)
    return np.where(x <= 0.0031308, x * 12.92, 1.055 * np.power(x, 1 / 2.4) - 0.055) * 255


def srgb2lin(c):
    c = np.asarray(c, float) / 255
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def load(p):
    im = cv2.imread(p, cv2.IMREAD_UNCHANGED)
    if im is None:
        raise IOError(p)
    return np.clip(im[:, :, :3], 0, None)[:, :, ::-1]


def regions(fr, shape):
    s = shape[1] / 1920.0
    R = {}
    if fr == '26':
        for n, r in P.R26.items():
            R[n] = tuple(int(v * s) for v in r)
    else:
        for n, Pt in P.BOX_PTS.items():
            u, v = P.proj(fr, Pt)
            if not (0 <= u < 1920 and 0 <= v < 1080):
                continue
            rr = 2 if n.startswith(('end', 'top')) else 4
            R[n] = (int((u - rr) * s), int((v - rr) * s), max(int((u + rr) * s), int((u - rr) * s) + 1), max(int((v + rr) * s), int((v - rr) * s) + 1))
    return R


USE = {'26': ['pull_face', 'pull_end', 'pull_block', 'pull_label', 'arr_deep', 'arr_block', 'screwA', 'screwB', 'mid', 'll_warm', 'll_end'],
       '28': ['cover_R', 'cover_LL', 'cover_LR', 'border', 'block', 'label', 'ring', 'hole', 'end_b', 'end_c', 'top_b', 'top_c'],
       '31': ['cover_R', 'cover_LL', 'cover_LR', 'border', 'block', 'label', 'ring', 'hole', 'end_b', 'end_c', 'top_b', 'top_c']}
T = {}
for fr in frames:
    o = P.rd(P.FR[fr])
    if fr == '26':
        T[fr] = {n: P.boxmed(o, r) for n, r in P.R26.items()}
    else:
        T[fr] = {}
        for n, Pt in P.BOX_PTS.items():
            u, v = P.proj(fr, Pt)
            if 0 <= u < 1920 and 0 <= v < 1080:
                T[fr][n] = P.med(o, u, v, 2 if n.startswith(('end', 'top')) else 4)


def probe_vals(path, fr):
    im = load(path)
    R = regions(fr, im.shape)
    return {n: np.median(im[r[1]:r[3], r[0]:r[2]].reshape(-1, 3), axis=0) for n, r in R.items()}


names = sorted({os.path.basename(p).split('_', 1)[1][:-4] for p in glob.glob(os.path.join(d, '%s_K_*.exr' % frames[0]))})
ONLY = sys.argv[sys.argv.index('--only') + 1].split(',') if '--only' in sys.argv else None
BAN = sys.argv[sys.argv.index('--ban') + 1].split(',') if '--ban' in sys.argv else []
if ONLY is not None:
    names = [n for n in names if n in ONLY]
names = [n for n in names if n not in BAN]
# --groups 'B=K_a+K_b;C=K_c'：把几个方向并成一个基底（同一个权重）
GROUPS = dict(g.split('=') for g in sys.argv[sys.argv.index('--groups') + 1].split(';')) if '--groups' in sys.argv else {}
allnames = sorted({os.path.basename(p).split('_', 1)[1][:-4] for p in glob.glob(os.path.join(d, '%s_K_*.exr' % frames[0]))})
BASES = ['D'] + names + list(GROUPS)
V = {fr: {b: probe_vals(os.path.join(d, '%s_%s.exr' % (fr, b)), fr) for b in ['B0', 'D'] + allnames} for fr in frames}
for fr in frames:
    for g, members in GROUPS.items():
        V[fr][g] = {n: sum(V[fr][m][n] for m in members.split('+')) for n in V[fr]['D']}
FREE_ALB = '--free-albedo' in sys.argv    # 标签、方块的反照率放开（三通道各一个倍数，所有帧共用）

rows = [(fr, n) for fr in frames for n in USE[fr] if n in T[fr] and n not in EXCL and fr + ':' + n not in EXCL]


NB = len(BASES) * (3 if RGB else 1)
LABEL_P, BLOCK_P = ('label', 'pull_label'), ('block', 'pull_block', 'arr_block')


def model(w):
    # w: 每个基底 1 个（灰）或 3 个（RGB）权重，后面可选 6 个反照率倍数
    out = []
    for fr, n in rows:
        v = V[fr]['B0'][n].copy()
        for i, b in enumerate(BASES):
            v = v + (w[3 * i:3 * i + 3] if RGB else w[i]) * V[fr][b][n]
        if FREE_ALB:
            if n in LABEL_P:
                v = v * w[NB:NB + 3]
            elif n in BLOCK_P:
                v = v * w[NB + 3:NB + 6]
        out.append(v)
    return np.array(out)


Tgt = np.array([T[fr][n] for fr, n in rows])


REG = float(sys.argv[sys.argv.index('--reg') + 1]) if '--reg' in sys.argv else 0.5
DD = 3 if RGB else 1


def resid(w):
    r = (lin2srgb(model(w)) - Tgt).ravel()
    return np.concatenate([r, REG * w[DD:NB]])   # 正则只罚方向光，不罚均匀穹顶：能用穹顶解释的就不加方向光


nv = NB + (6 if FREE_ALB else 0)
x0 = np.full(nv, 0.05)
x0[:3 if RGB else 1] = 0.8
hi = np.full(nv, 60.0)
if FREE_ALB:
    x0[NB:] = 1.0
    hi[NB:] = (1.14, 1.15, 1.2, 1.7, 1.9, 2.2)   # 不超过反照率 1
res = least_squares(resid, x0, bounds=(np.zeros(nv), hi), max_nfev=200)
w = res.x
if FREE_ALB:
    print('反照率倍数 标签 %s 方块 %s' % (np.round(w[NB:NB + 3], 3), np.round(w[NB + 3:NB + 6], 3)))
m = lin2srgb(model(w))
print('RMS %.2f' % np.sqrt(((m - Tgt) ** 2).mean()), {fr: round(float(np.sqrt(((m - Tgt)[[i for i, r in enumerate(rows) if r[0] == fr]] ** 2).mean())), 2) for fr in frames})
print('权重（穹顶 D 和各方向白光）：')
if RGB:
    print('  D', np.round(w[:3], 3))
    for i, b in enumerate(BASES[1:]):
        if w[3 * (i + 1):3 * (i + 1) + 3].max() > 0.02:
            print('  ', b, np.round(w[3 * (i + 1):3 * (i + 1) + 3], 2))
else:
    print('  D %.3f' % w[0])
    for i, b in sorted(enumerate(BASES[1:]), key=lambda t: -w[t[0] + 1]):
        if w[i + 1] > 0.02:
            print('   %s %.2f' % (b, w[i + 1]))
for (fr, n), a, b in zip(rows, Tgt, m):
    print(' %s %-10s o %s m %s d %s RB %d/%d' % (fr, n, np.round(a).astype(int).tolist(), np.round(b).astype(int).tolist(), np.round(b - a).astype(int).tolist(), a[0] - a[2], b[0] - b[2]))
