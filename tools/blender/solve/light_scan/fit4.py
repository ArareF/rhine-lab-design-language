# 第四轮的权重解算：Box（28、31s）和 Shot_0026（26s）分开解亮度和世界色偏。26s 除了原来的量点，还加上阵列的端面、顶面、板面，防止只对几个点。
# 用法：fit4.py <basis.py 的目录> [--box-only] [--shot-only] [--fix-tint r,b] [--fix-box-tint r,b]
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
Km = np.array([[SHOT['f_px'], 0, 960], [0, SHOT['f_px'], 540], [0, 0, 1]], float)


def uv(r, k, x, y, h):
    p = PL[(r, k)]
    q, _ = cv2.projectPoints(np.array([[x + p['dx'], y + p['dy'], -h + p['dz']]], float), np.array(SHOT['rvec'], float), np.array(SHOT['tvec'], float), Km, None)
    return q[0, 0]


# 阵列的扩展量点：(名字, 1920 坐标)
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
PL[('pull', 0)] = SHOT['pulled']
for n, (x, y) in dict(pin_a=(1400, 300), pin_b=(2000, 300), pin_c=(2600, 300), pbd_b=(2000, 80), pin_d=(2600, 640)).items():
    EXT[n] = uv('pull', 0, x, y, 150)


def ext_vals(im):
    s = im.shape[1] / 1920.0
    out = {}
    for n, (u, v) in EXT.items():
        x, y = int(u * s), int(v * s)
        out[n] = np.median(im[max(y - 1, 0):y + 2, max(x - 1, 0):x + 2].reshape(-1, 3), axis=0)
    return out


frames = ['28', '31', '26'] if os.path.exists(os.path.join(d, '31_DOME.exr')) else ['28', '26']
T = FC.targets(frames)
o26 = P.rd(P.FR['26'])
for n, (u, v) in EXT.items():
    x, y = int(u), int(v)
    T['26'][n] = np.median(o26[y - 1:y + 2, x - 1:x + 2].reshape(-1, 3), axis=0)[::-1]


def vals(fr, b):
    p = os.path.join(d, '%s_%s.exr' % (fr, b))
    v = FC.probe_vals(p, fr)
    if fr == '26':
        v.update(ext_vals(FC.load(p)))
    return v


BOXB = ['DOME', 'KEY', 'FILL', 'LOW']
V = {fr: {b: vals(fr, b) for b in ['B0'] + BOXB} for fr in frames if fr != '26'}
EXTRA = [b for b in ('L2', 'L3') if os.path.exists(os.path.join(d, '26_%s.exr' % b))]
V['26'] = {b: vals('26', b) for b in ['B0', 'DOME', 'KEY', 'FILL', 'GOLD', 'L1'] + EXTRA}
rows = [(fr, n) for fr in frames if fr != '26' for n in FC.USE[fr] if n in T[fr]]
Tgt = np.array([T[fr][n] for fr, n in rows])
LABEL_P, BLOCK_P = ('label', 'pull_label'), ('block', 'pull_block', 'arr_block')


def box_model(x):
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


def box_resid(x):
    m = FC.lin2srgb(box_model(x))
    r = (m - Tgt).ravel()
    extra = []
    for fr in frames:
        if fr == '26':
            continue
        idx = {n: i for i, (f, n) in enumerate(rows) if f == fr}
        extra.append((m[idx['cover_R']] - m[idx['border']]) - (Tgt[idx['cover_R']] - Tgt[idx['border']]))
    return np.concatenate([r, np.concatenate(extra)])


lo = [0, 0, 0.3, 0, .5, .5, .5, .5, .5, .5, .5, .5]
hi = [3, 10, 0.3001, 10, 1.5, 1.5, 1.5, 1.5, 1.5, 2, 2, 2]
r = least_squares(box_resid, [.9, .3, .3, .2, 1, 1, 1, 1, 1, 1, 1, 1], bounds=(lo, hi), max_nfev=200)
x = r.x
m = FC.lin2srgb(box_model(x))
print('BOX dome %.3f key %.3f fill %.3f low %.3f | 色偏 %.3f,1,%.3f | 标签倍数 %s | 方块倍数 %s | rms %.2f' % (x[0], x[1], x[2], x[3], x[4], x[5], np.round(x[6:9], 3), np.round(x[9:12], 3), np.sqrt(((m - Tgt) ** 2).mean())))
print('  ' + ' '.join('%s %+.0f,%+.0f,%+.0f' % (n.replace('cover', 'c'), *(b - a)) for (fr, n), a, b in zip(rows, Tgt, m) if fr == '28'))
print('  RB cover ' + ' '.join('%d' % (b[0] - b[2]) for (fr, n), b in zip(rows, m) if fr == '28' and n.startswith('cover')))

AL, AB = x[6:9], x[9:12]
rows6 = FC.USE['26'] + list(EXT)
T6 = np.array([T['26'][n] for n in rows6])
W6 = np.array([{'mid': .7, 'll_warm': .6, 'll_end': .6, 'pin_a': 1.5, 'pin_b': 1.5, 'pin_c': 1.5, 'pbd_b': 1.5}.get(n, .6 if n in EXT else 1) for n in rows6])[:, None]


def shot_model(y):
    t = np.array([y[5], 1, y[6]])
    V6 = V['26']
    out = []
    for n in rows6:
        v = V6['B0'][n] + (y[0] * V6['DOME'][n] + y[1] * V6['KEY'][n] + y[2] * V6['FILL'][n]) * t + y[3] * V6['L1'][n] + y[4] * V6['GOLD'][n]
        for i, b in enumerate(EXTRA):
            v = v + y[7 + i] * V6[b][n]
        if n in LABEL_P:
            v = v * AL
        elif n in BLOCK_P:
            v = v * AB
        out.append(v)
    return np.array(out)


ne = len(EXTRA)
# --shot-tint r,b：固定 Shot 的世界色偏
if '--shot-tint' in sys.argv:
    a_, b_ = [float(v) for v in sys.argv[sys.argv.index('--shot-tint') + 1].split(',')]
    TB = ([a_, b_], [a_ + 1e-4, b_ + 1e-4])
else:
    TB = ([.7, .7], [1.3, 1.3])
r2 = least_squares(lambda y: ((FC.lin2srgb(shot_model(y)) - T6) * W6).ravel(), [.3, 8, 2, .5, 1] + TB[0] + [.3] * ne, bounds=([0, 0, 0, 0, 0] + TB[0] + [0] * ne, [3, 60, 10, 5, 10] + TB[1] + [10] * ne), max_nfev=200)
y = r2.x
m6 = FC.lin2srgb(shot_model(y))
print('SHOT dome %.3f key %.2f fill %.2f L1 %.0fW gold %.2f 色偏 %.3f,1,%.3f rms %.2f %s' % (y[0], y[1], y[2], y[3] * 100, y[4], y[5], y[6], np.sqrt(((m6 - T6) ** 2).mean()), {b: round(float(y[7 + i] * 100)) for i, b in enumerate(EXTRA)}))
for n, a, b in zip(rows6, T6, m6):
    print('  %-10s o %s m %s d %s RB %d/%d' % (n, np.round(a).astype(int).tolist(), np.round(b).astype(int).tolist(), np.round(b - a).astype(int).tolist(), a[0] - a[2], b[0] - b[2]))
