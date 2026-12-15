# 00:26 全图拟合：把淡出放进模型，final = (1−a·f)·Σ w_i c_i B_i + a·f·BG + B0。
# B_i 是无淡出的线性基底（basis.py，配方里把 FOG 的 r0、r1 设得很大），a 是阵列覆盖图（抽出盒不淡），f 是屏幕椭圆。
# 误差算在 sRGB 上，两项：模糊后（σ≈3px@1920）的像素差，加上高通后的差（管局部对比度，淡出才不会被用来抬亮度）。掩掉 UI 文字和黑方块。
# 每盏光的颜色按通道解，比值有界。
# 用法：fit_full.py <基底目录> [--lights DOME,KEY,FILL,SIDE,L1,L3,GOLD] [--as SIDE=文件名,...] [--fix L1=0.4,...] [--fade cu,cv,av,r0,r1] [--no-fade-fit]
#                  [--hp 权重] [--col 下限,上限] [--init 结果.json] [--out 预测图.jpg] [--json 结果.json] [--grid] [--probe 权重] [--show-probes]
# --probe：再加一项量点残差（方块、端面、顶面这些面积小、全图误差管不到的地方），量点和 evalx.py 一样。
import json, os, sys
os.environ['OPENCV_IO_ENABLE_OPENEXR'] = '1'
import cv2
import numpy as np
from scipy.optimize import least_squares
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import fit_common as FC
import probes3 as P

d = sys.argv[1]


def opt(n, default=None):
    return sys.argv[sys.argv.index(n) + 1] if n in sys.argv else default


LIGHTS = opt('--lights', 'DOME,KEY,FILL,SIDE,L1,L3,GOLD').split(',')
COL_LO, COL_HI = [float(v) for v in opt('--col', '0.6,1.5').split(',')]
HP_W = float(opt('--hp', '1.5'))
FIX = {a.split('=')[0]: float(a.split('=')[1]) for a in opt('--fix', '').split(',') if a}
BG = np.array([((c / 255 + .055) / 1.055) ** 2.4 for c in (235, 230, 226)])
# UI：文字、黑方块、细线（1920×1080 坐标）
UI = [(0, 60, 360, 240), (940, 500, 1300, 560), (540, 585, 1920, 610), (1560, 930, 1880, 990), (870, 1010, 1050, 1065), (70, 460, 100, 560), (430, 460, 460, 560), (930, 460, 960, 580), (1290, 460, 1320, 580)]


def lin(c):
    c = np.asarray(c, np.float32) / 255
    return np.where(c <= .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4)


ALT = dict(a.split('=') for a in opt('--as', '').split(',') if a)
base = {n: FC.load(os.path.join(d, ALT.get(n, '26_%s.exr' % n))).astype(np.float32) for n in LIGHTS + ['B0']}
H0, W0_ = base['B0'].shape[:2]
A = np.clip(FC.load(os.path.join(d, '26_A.exr')).astype(np.float32).mean(axis=2), 0, 1)
A = np.minimum(A, np.clip(1 - base['B0'][..., 1] / BG[1], 0, 1))
o = P.rd(P.FR['26'])[..., ::-1]
ol = lin(o.astype(np.float32))
GW, GH = 480, 270


def small(a, sig_px):
    # 按 1920 宽度的 σ 模糊，再缩到拟合网格
    s_ = sig_px * a.shape[1] / 1920
    return cv2.resize(cv2.GaussianBlur(a, (0, 0), s_), (GW, GH), interpolation=cv2.INTER_AREA)


ol = small(ol, 3.0)
cov = 1 - small(np.clip(base['B0'][..., 1] / BG[1], 0, 1), 3.0)
B = np.stack([small(base[n], 3.0) for n in LIGHTS], axis=0)
B0 = small(base['B0'], 3.0)
Aa = small(A, 3.0)[..., None]
M = np.ones((GH, GW), np.float32)
s = GW / 1920
for (x0, y0, x1, y1) in UI:
    M[int(y0 * s):int(y1 * s) + 2, int(x0 * s):int(x1 * s) + 2] = 0
M[cov < .98] = 0
sel = M > 0
T = FC.lin2srgb(ol).astype(np.float32)
HP_SIG = 10.0
den = cv2.GaussianBlur(M, (0, 0), HP_SIG)[..., None]


def hp(im):
    return im - cv2.GaussianBlur(im * M[..., None], (0, 0), HP_SIG) / np.maximum(den, 1e-3)


Thp = hp(T)
PROBE_W = float(opt('--probe', '0'))
S_ = json.load(open('./tools/blender/shots/0026.json', encoding='utf-8'))
PL = {(p_['r'], p_['k']): p_ for p_ in S_['plates']}
PL[('pull', 0)] = S_['pulled']
Km = np.array([[S_['f_px'], 0, 960], [0, S_['f_px'], 540], [0, 0, 1]], float)


def uv_(r_, k_, x_, y_, h_):
    p_ = PL[(r_, k_)]
    q_, _ = cv2.projectPoints(np.array([[x_ + p_['dx'], y_ + p_['dy'], -h_ + p_['dz']]], float), np.array(S_['rvec'], float), np.array(S_['tvec'], float), Km, None)
    return q_[0, 0]


PR = {}
for n_, (x_, y_) in dict(pin_a=(1400, 300), pin_b=(2000, 300), pin_c=(2600, 300), pin_d=(2600, 640), p_top=(2000, 80)).items():
    PR[n_] = uv_('pull', 0, x_, y_, 150)
PR['p_blktop'] = uv_('pull', 0, 200, 0, 120)
PR['p_blkfrt'] = uv_('pull', 0, 200, 60, 145)
PR['p_label'] = uv_('pull', 0, 640, 350, 150)
for k_ in (1, 2, 3, 5, 8, 12):
    PR['teeth_k%d' % k_] = uv_(1, k_, 0, 250, 50)
for k_ in (1, 2, 3, 5, 8):
    PR['tlow_k%d' % k_] = uv_(1, k_, 0, 450, 50)
for k_ in (1, 3, 5, 8):
    PR['band2_k%d' % k_] = uv_(1, k_, 0, 250, 110)
for k_ in (2, 4, 6, 8):
    PR['top_k%d' % k_] = uv_(1, k_, 1200, 0, 75)
    PR['faceA_k%d' % k_] = uv_(1, k_, 800, 60, 150)
for k_ in (1, 3, 5):
    PR['faceB_k%d' % k_] = uv_(1, k_, 120, 400, 150)
for k_ in (1, 2, 3, 5, 8):
    PR['btop_k%d' % k_] = uv_(1, k_, 200, 0, 120)
    PR['bfrt_k%d' % k_] = uv_(1, k_, 200, 60, 145)
PN = list(PR)
PXY = np.array([PR[n_] for n_ in PN]) * GW / 1920
PX, PY = np.clip(PXY[:, 0].astype(int), 0, GW - 1), np.clip(PXY[:, 1].astype(int), 0, GH - 1)
# 方块、标签的底色另外定，不让它们牵着光走
PW = np.array([[0.0 if n_.startswith(('btop', 'bfrt', 'p_blk', 'p_label')) else 1.0] for n_ in PN], np.float32)
# 量点用更小的模糊：直接在 960 宽的基底上取（σ≈1px）
SB = 960 / 1920
PX2, PY2 = np.clip((PXY[:, 0] * 2).astype(int), 0, 959), np.clip((PXY[:, 1] * 2).astype(int), 0, 539)
ol2 = cv2.GaussianBlur(cv2.resize(lin(o.astype(np.float32)), (960, 540), interpolation=cv2.INTER_AREA), (0, 0), 1.0)
TP = FC.lin2srgb(ol2[PY2, PX2]).astype(np.float32)
BP = np.stack([cv2.GaussianBlur(base[n_], (0, 0), 1.0)[PY2, PX2] for n_ in LIGHTS], axis=0)
B0P = cv2.GaussianBlur(base['B0'], (0, 0), 1.0)[PY2, PX2]
AP = cv2.GaussianBlur(A, (0, 0), 1.0)[PY2, PX2][:, None]
y2, x2 = np.mgrid[0:GH, 0:GW]
u, v = (x2 + .5) / GW, 1 - (y2 + .5) / GH
FADE0 = dict(cu=0.53, cv=0.37, av=0.431, r0=0.40, r1=1.25)
if opt('--fade'):
    FADE0 = dict(zip(('cu', 'cv', 'av', 'r0', 'r1'), [float(v_) for v_ in opt('--fade').split(',')]))
AU = 0.56
nL = len(LIGHTS)


def fade(q, u_, v_):
    r = (np.abs((u_ - q[0]) / q[5]) ** q[6] + np.abs((v_ - q[1]) / q[2]) ** q[6]) ** (1 / q[6])
    t = np.clip((r - q[3]) / np.maximum(q[4], 1e-3), 0, 1)
    return t * t * (3 - 2 * t)


def unpack(x):
    return x[:nL], np.stack([x[nL:2 * nL], np.ones(nL), x[2 * nL:3 * nL]], axis=1), x[3 * nL:3 * nL + 7]


def model(x):
    w, c, q = unpack(x)
    S = np.einsum('l,lc,lyxc->yxc', w, c, B, optimize=True)
    f = fade(q, u, v)[..., None] * Aa
    return (1 - f) * S + f * BG + B0


def probe_model(x):
    w, c, q = unpack(x)
    S = np.einsum('l,lc,lpc->pc', w, c, BP, optimize=True)
    f = fade(q, (PX2 + .5) / 960, 1 - (PY2 + .5) / 540)[:, None] * AP
    return FC.lin2srgb((1 - f) * S + f * BG + B0P).astype(np.float32)


def resid(x):
    m = FC.lin2srgb(model(x)).astype(np.float32)
    parts = [(m - T)[sel].ravel(), HP_W * (hp(m) - Thp)[sel].ravel()]
    if PROBE_W > 0:
        parts.append(PROBE_W * ((probe_model(x) - TP) * PW).ravel())
    return np.concatenate(parts)


W0 = dict(DOME=.3, KEY=8, FILL=2, SIDE=5, TOP=2, L1=.3, GOLD=1.2, L2=.3, L3=.1)
HI = dict(DOME=3, KEY=60, FILL=10, SIDE=40, TOP=20, L1=3, GOLD=6, L2=5, L3=2)
x0 = [W0[n] for n in LIGHTS] + [1.0] * nL + [1.0] * nL + [FADE0['cu'], FADE0['cv'], FADE0['av'], FADE0['r0'], FADE0['r1'] - FADE0['r0'], AU, 2.0]
if opt('--init'):
    J = json.load(open(opt('--init')))
    for i, n in enumerate(LIGHTS):
        if n in J:
            x0[i], x0[nL + i], x0[2 * nL + i] = J[n]['w'], J[n]['col'][0], J[n]['col'][2]
    if not opt('--fade'):
        F = J['FADE']
        x0[3 * nL:] = [F['cu'], F['cv'], F['av'], F['r0'], F['r1'] - F['r0'], F['au'], F.get('p', 2.0)]
COLOF = {a.split('=')[0]: [float(v_) for v_ in a.split('=')[1].split(':')] for a in opt('--colof', '').split(',') if a}
clo = [COLOF.get(n, (COL_LO, COL_HI))[0] for n in LIGHTS]
chi = [COLOF.get(n, (COL_LO, COL_HI))[1] for n in LIGHTS]
lo = [0] * nL + clo + clo + [.2, .05, .2, 0, .1, .3, 1.5]
hi = [HI[n] for n in LIGHTS] + chi + chi + [.9, .8, 1.2, 2.5, 3, 1.5, 8]
for i, n in enumerate(LIGHTS):
    if n in FIX:
        x0[i], lo[i], hi[i] = FIX[n], FIX[n] - 1e-5, FIX[n] + 1e-5
    if n + '_MIN' in FIX:
        lo[i], x0[i] = FIX[n + '_MIN'], max(x0[i], FIX[n + '_MIN'] + 1e-3)
if '--no-fade-fit' in sys.argv:
    for i in range(3 * nL, 3 * nL + 7):
        lo[i], hi[i] = x0[i] - 1e-4, x0[i] + 1e-4
x0 = [min(max(a, b + 1e-6), c - 1e-6) for a, b, c in zip(x0, lo, hi)]
r = least_squares(resid, x0, bounds=(lo, hi), max_nfev=40, x_scale=[max(v_, .1) for v_ in x0])
x = r.x
w, c, q = unpack(x)
m = FC.lin2srgb(model(x)).astype(np.float32)
print('像素 %d，全图 RMS %.2f，高通 RMS %.2f' % (sel.sum(), np.sqrt(((m - T)[sel] ** 2).mean()), np.sqrt(((hp(m) - Thp)[sel] ** 2).mean())))
out = {}
for i, n in enumerate(LIGHTS):
    print('%-5s 权重 %7.3f 颜色 %.3f,1,%.3f' % (n, w[i], c[i, 0], c[i, 2]))
    out[n] = dict(w=float(w[i]), col=[float(c[i, 0]), 1.0, float(c[i, 2])])
print('淡出 cu %.3f cv %.3f au %.3f av %.3f r0 %.3f r1 %.3f p %.2f' % (q[0], q[1], q[5], q[2], q[3], q[3] + q[4], q[6]))
out['FADE'] = dict(cu=float(q[0]), cv=float(q[1]), au=float(q[5]), av=float(q[2]), r0=float(q[3]), r1=float(q[3] + q[4]), p=float(q[6]))
dl = (m - T)[sel].mean(axis=1)
drb = ((m[..., 0] - m[..., 2]) - (T[..., 0] - T[..., 2]))[sel]
print('L 差 中值 %.1f P5 %.1f P95 %.1f；R−B 差 中值 %.1f P5 %.1f P95 %.1f' % (np.median(dl), *np.percentile(dl, [5, 95]), np.median(drb), *np.percentile(drb, [5, 95])))
if '--show-probes' in sys.argv or PROBE_W > 0:
    pm = probe_model(x)
    print('量点 |差|>8 的：' + ' '.join('%s %+.0f,%+.0f,%+.0f' % (n_, *(b_ - a_)) for n_, a_, b_ in zip(PN, TP, pm) if np.abs(b_ - a_).max() > 8))
    print('量点 RMS %.2f，超差 %d/%d' % (np.sqrt(((pm - TP) ** 2).mean()), (np.abs(pm - TP).max(axis=1) > 8).sum(), len(PN)))
    for pre_, names_ in (('方块前脸', ('bfrt', 'p_blkfrt')), ('方块顶面', ('btop', 'p_blktop')), ('标签', ('p_label',))):
        idx = [i_ for i_, n_ in enumerate(PN) if n_.startswith(names_)]
        print('  %s 需要的底色倍数（中值）' % pre_, np.round(np.median(lin(TP[idx]) / lin(pm[idx]), axis=0), 3))
if '--grid' in sys.argv:
    # 分格局部对比度：模型/原片
    Lm, Lt = m.mean(axis=2), T.mean(axis=2)
    for j in range(5):
        row = []
        for i in range(8):
            y0, y1, x0_, x1 = j * GH // 5, (j + 1) * GH // 5, i * GW // 8, (i + 1) * GW // 8
            ss = sel[y0:y1, x0_:x1]
            if ss.mean() < .3:
                row.append(' -- ')
                continue
            a, b = Lt[y0:y1, x0_:x1][ss], Lm[y0:y1, x0_:x1][ss]
            row.append('%.2f' % ((np.percentile(b, 95) - np.percentile(b, 5)) / max(np.percentile(a, 95) - np.percentile(a, 5), 1)))
        print(' '.join(row))
if opt('--json'):
    json.dump(out, open(opt('--json'), 'w'), indent=1)
if opt('--out'):
    img = np.vstack([T, m]).clip(0, 255).astype(np.uint8)[..., ::-1]
    img = cv2.resize(img, None, fx=2, fy=2, interpolation=cv2.INTER_LINEAR)
    ok, buf = cv2.imencode('.jpg', img, [cv2.IMWRITE_JPEG_QUALITY, 90])
    open(opt('--out'), 'wb').write(buf.tobytes())
