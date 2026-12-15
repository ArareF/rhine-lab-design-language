# 第四轮最后用的权重解算：Box（28、31s）和 Shot_0026（26s）分开解，环境光（穹顶、补光、下方光）和主光各有自己的颜色。
# 26s 除了原来的量点，还加上阵列的端面、顶面、板面和抽出盒内区，防止只对几个点。标签、方块的颜色可以按世界分开解（--opaque）。
# 用法：fit5.py <basis.py 的目录> [--amb26 r,b]（固定 26s 环境光颜色） [--key-tint r,b] [--opaque] [--all] [--box-key]（Box 也解主光）
import json, os, sys
os.environ['OPENCV_IO_ENABLE_OPENEXR'] = '1'
import cv2
import numpy as np
from scipy.optimize import least_squares
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import fit_common as FC
import probes3 as P

d = sys.argv[1]
SHOT = json.load(open('./tools/blender/shots/0026.json', encoding='utf-8'))
PL = {(p['r'], p['k']): p for p in SHOT['plates']}
PL[('pull', 0)] = SHOT['pulled']
Km = np.array([[SHOT['f_px'], 0, 960], [0, SHOT['f_px'], 540], [0, 0, 1]], float)


def uv(r, k, x, y, h):
    p = PL[(r, k)]
    q, _ = cv2.projectPoints(np.array([[x + p['dx'], y + p['dy'], -h + p['dz']]], float), np.array(SHOT['rvec'], float), np.array(SHOT['tvec'], float), Km, None)
    return q[0, 0]


EXT = {}
for k in (1, 2, 3, 5, 8):
    EXT['end_k%d' % k] = uv(1, k, 0, 400, 75)
for k in (1, 2, 3):
    EXT['endlo_k%d' % k] = uv(1, k, 0, 650, 50)
for k in (2, 4, 6, 8):
    EXT['top_k%d' % k] = uv(1, k, 1200, 0, 75)
    EXT['faceA_k%d' % k] = uv(1, k, 800, 60, 150)
for k in (1, 3, 5):
    EXT['faceB_k%d' % k] = uv(1, k, 120, 400, 150)
for n, (x, y) in dict(pin_a=(1400, 300), pin_b=(2000, 300), pin_c=(2600, 300), pbd_b=(2000, 80), pin_d=(2600, 640)).items():
    EXT[n] = uv('pull', 0, x, y, 150)


def ext_vals(im):
    s = im.shape[1] / 1920.0
    return {n: np.median(im[max(int(v * s) - 1, 0):int(v * s) + 2, max(int(u * s) - 1, 0):int(u * s) + 2].reshape(-1, 3), axis=0) for n, (u, v) in EXT.items()}


frames = ['28', '31', '26'] if os.path.exists(os.path.join(d, '31_DOME.exr')) else ['28', '26']
T = FC.targets(frames)
o26 = P.rd(P.FR['26'])
for n, (u, v) in EXT.items():
    T['26'][n] = np.median(o26[int(v) - 1:int(v) + 2, int(u) - 1:int(u) + 2].reshape(-1, 3), axis=0)[::-1]


def vals(fr, b):
    p = os.path.join(d, '%s_%s.exr' % (fr, b))
    v = FC.probe_vals(p, fr)
    if fr == '26':
        v.update(ext_vals(FC.load(p)))
    return v


def arg(n, default=None):
    return [float(v) for v in sys.argv[sys.argv.index(n) + 1].split(',')] if n in sys.argv else default


V = {fr: {b: vals(fr, b) for b in ['B0', 'DOME', 'KEY', 'FILL', 'LOW']} for fr in frames if fr != '26'}
V['26'] = {b: vals('26', b) for b in ['B0', 'DOME', 'KEY', 'FILL', 'GOLD', 'L1', 'L2', 'L3']}
rows = [(fr, n) for fr in frames if fr != '26' for n in FC.USE[fr] if n in T[fr]]
Tgt = np.array([T[fr][n] for fr, n in rows])
LABEL_P, BLOCK_P = ('label', 'pull_label'), ('block', 'pull_block', 'arr_block')
EPS = 1e-4
KT = arg('--key-tint')
A6 = arg('--amb26')
OP = '--opaque' in sys.argv


# Box：x = dome key fill low | 环境 r b | 主光 r b | 标签 3 | 方块 3
def box_model(x):
    ta, tk = np.array([x[4], 1, x[5]]), np.array([x[6], 1, x[7]])
    out = []
    for fr, n in rows:
        v = V[fr]['B0'][n] + (x[0] * V[fr]['DOME'][n] + x[2] * V[fr]['FILL'][n] + x[3] * V[fr]['LOW'][n]) * ta + x[1] * V[fr]['KEY'][n] * tk
        if n in LABEL_P:
            v = v * x[8:11]
        elif n in BLOCK_P:
            v = v * x[11:14]
        out.append(v)
    return np.array(out)


def box_resid(x):
    m = FC.lin2srgb(box_model(x))
    extra = []
    for fr in frames:
        if fr != '26':
            idx = {n: i for i, (f, n) in enumerate(rows) if f == fr}
            extra.append((m[idx['cover_R']] - m[idx['border']]) - (Tgt[idx['cover_R']] - Tgt[idx['border']]))
    return np.concatenate([(m - Tgt).ravel(), np.concatenate(extra)])


bL = [0, 0, .3, 0, .5, .5, .5, .5] + [.5] * 6
bH = [3, 10 if '--box-key' in sys.argv else EPS, .3 + EPS, 10, 1.5, 1.5, 1.5, 1.5, 1.5, 1.5, 1.5, 2, 2, 2]
x0 = [.5, EPS / 2, .3, .2, 1, 1, 1, 1] + [1] * 6
x = least_squares(box_resid, x0, bounds=(bL, bH), max_nfev=300).x
m = FC.lin2srgb(box_model(x))
print('BOX dome %.3f key %.3f fill %.3f low %.3f | 环境 %.3f,1,%.3f | 标签 %s 方块 %s | rms %.2f' % (x[0], x[1], x[2], x[3], x[4], x[5], np.round(x[8:11], 3), np.round(x[11:14], 3), np.sqrt(((m - Tgt) ** 2).mean())))
print('  ' + ' '.join('%s %+.0f,%+.0f,%+.0f' % (n.replace('cover', 'c'), *(b - a)) for (fr, n), a, b in zip(rows, Tgt, m) if fr == '28'))
AL, AB = x[8:11], x[11:14]
rows6 = FC.USE['26'] + list(EXT)
T6 = np.array([T['26'][n] for n in rows6])
W6 = np.array([{'mid': .7, 'll_warm': .6, 'll_end': .6, 'pin_a': 1.5, 'pin_b': 1.5, 'pin_c': 1.5, 'pbd_b': 1.5}.get(n, .6 if n in EXT else 1) for n in rows6])[:, None]


# Shot：y = dome key fill | 标签灯 导光条 端面灯 走道灯（基底按 100W，已带灯的颜色）| 环境 r b | 主光 r b | 标签色 rgb | 方块色 rgb
def shot_model(y):
    ta, tk = np.array([y[7], 1, y[8]]), np.array([y[9], 1, y[10]])
    V6 = V['26']
    out = []
    for n in rows6:
        v = V6['B0'][n] + (y[0] * V6['DOME'][n] + y[2] * V6['FILL'][n]) * ta + y[1] * V6['KEY'][n] * tk + y[3] * V6['L1'][n] + y[4] * V6['GOLD'][n] + y[5] * V6['L2'][n] + y[6] * V6['L3'][n]
        if n in LABEL_P:
            v = v * AL * y[11:14]
        elif n in BLOCK_P:
            v = v * AB * y[14:17]
        out.append(v)
    return np.array(out)


yL = [0, 0, 0, 0, 0, 0, 0] + (A6 or [.7, .7]) + (KT or [.4, .4]) + ([.6, .8, .6, .6, .8, .6] if OP else [1] * 6)
yH = [3, 60, 10, 5, 10, 10, 3] + ([A6[0] + EPS, A6[1] + EPS] if A6 else [1.3, 1.3]) + ([KT[0] + EPS, KT[1] + EPS] if KT else [1.6, 1.6]) + ([1.4, 1.4, 1.6, 1.4, 1.4, 1.6] if OP else [1 + EPS] * 6)
y0 = [.2, 12, 3, .4, 1.3, 1.3, .28] + yL[7:11] + [1] * 6
y = least_squares(lambda y: ((FC.lin2srgb(shot_model(y)) - T6) * W6).ravel(), y0, bounds=(yL, yH), max_nfev=300).x
m6 = FC.lin2srgb(shot_model(y))
print('SHOT dome %.3f key %.2f fill %.2f 标签灯 %.0fW 导光条 %.2f 端面灯 %.0fW 走道灯 %.0fW | 环境 %.3f,1,%.3f | 主光 %.3f,1,%.3f | 标签 %s 方块 %s | rms %.2f' % (y[0], y[1], y[2], y[3] * 100, y[4], y[5] * 100, y[6] * 100, y[7], y[8], y[9], y[10], np.round(y[11:14], 3), np.round(y[14:17], 3), np.sqrt(((m6 - T6) ** 2).mean())))
for n, a, b in zip(rows6, T6, m6):
    if '--all' in sys.argv or n in FC.USE['26'] or n.startswith('p'):
        print('  %-10s o %s m %s d %s RB %d/%d' % (n, np.round(a).astype(int).tolist(), np.round(b).astype(int).tolist(), np.round(b - a).astype(int).tolist(), a[0] - a[2], b[0] - b[2]))
