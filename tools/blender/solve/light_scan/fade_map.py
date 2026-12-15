# 用局部对比度估原片的淡出：线性 G 通道里，原片 std / 无淡出模型 std ≈ 1−f。fade_map.py 基底目录 结果.json [--as SIDE=...]
import json, os, sys
os.environ['OPENCV_IO_ENABLE_OPENEXR'] = '1'
import cv2
import numpy as np
sys.path.insert(0, './tools/blender/solve/light_scan')
import fit_common as FC
import probes3 as P
d, jf = sys.argv[1], sys.argv[2]
ALT = dict(a.split('=') for a in (sys.argv[sys.argv.index('--as') + 1] if '--as' in sys.argv else '').split(',') if a)
J = json.load(open(jf))
LIGHTS = [k for k in J if k != 'FADE']
S = 0
for n in LIGHTS:
    S = S + J[n]['w'] * np.array(J[n]['col'], np.float32) * FC.load(os.path.join(d, ALT.get(n, '26_%s.exr' % n))).astype(np.float32)
H, W = S.shape[:2]


def lin(c):
    c = np.asarray(c, np.float32) / 255
    return np.where(c <= .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4)


o = cv2.resize(lin(P.rd(P.FR['26'])[..., ::-1].astype(np.float32)), (W, H), interpolation=cv2.INTER_AREA)
sig = 1.5
S2 = cv2.GaussianBlur(S, (0, 0), sig)[..., 1]
O2 = cv2.GaussianBlur(o, (0, 0), sig)[..., 1]
UI = [(0, 60, 360, 240), (940, 500, 1300, 560), (540, 585, 1920, 610), (1560, 930, 1880, 990), (870, 1010, 1050, 1065), (70, 460, 100, 560), (430, 460, 460, 560), (930, 460, 960, 580), (1290, 460, 1320, 580)]
M = np.ones((H, W), bool)
s = W / 1920
for (x0, y0, x1, y1) in UI:
    M[int(y0 * s):int(y1 * s) + 2, int(x0 * s):int(x1 * s) + 2] = False
F = J['FADE']
yy, xx = np.mgrid[0:H, 0:W]
r = np.sqrt((((xx + .5) / W - F['cu']) / F['au']) ** 2 + ((1 - (yy + .5) / H - F['cv']) / F['av']) ** 2)
t = np.clip((r - F['r0']) / (F['r1'] - F['r0']), 0, 1)
f = t * t * (3 - 2 * t)
G = 12
print('格 %dx%d：原片 std/模型 std（当前椭圆的 1−f）' % (W // 16, H // 9))
pts = []
for j in range(9):
    row = []
    for i in range(16):
        y0, y1, x0, x1 = j * H // 9, (j + 1) * H // 9, i * W // 16, (i + 1) * W // 16
        mm = M[y0:y1, x0:x1] & (S2[y0:y1, x0:x1] > 1e-3)
        if mm.mean() < .6:
            row.append('  --   ')
            continue
        a, b = O2[y0:y1, x0:x1][mm].std(), S2[y0:y1, x0:x1][mm].std()
        ra = a / max(b, 1e-4)
        row.append('%.2f/%.2f' % (ra, 1 - f[y0:y1, x0:x1].mean()))
        pts.append(((x0 + x1) / 2 / W, 1 - (y0 + y1) / 2 / H, ra, b))
    print(' '.join(row))
np.save(jf + '.pts.npy', np.array(pts))
