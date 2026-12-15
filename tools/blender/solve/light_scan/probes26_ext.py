# 抽出盒和阵列的扩展量点：pin26.py 图...
import json, os, sys
import numpy as np, cv2
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import probes3 as P
S = json.load(open('./tools/blender/shots/0026.json', encoding='utf-8'))
PL = {(p['r'], p['k']): p for p in S['plates']}; PL[('pull', 0)] = S['pulled']
K = np.array([[S['f_px'], 0, 960], [0, S['f_px'], 540], [0, 0, 1]], float)
def uv(r, k, x, y, h):
    p = PL[(r, k)]
    q, _ = cv2.projectPoints(np.array([[x + p['dx'], y + p['dy'], -h + p['dz']]], float), np.array(S['rvec'], float), np.array(S['tvec'], float), K, None)
    return q[0, 0]
EXT = {}
for n, (x, y) in dict(pbd_b=(2000, 80), pin_a=(1400, 300), pin_b=(2000, 300), pin_c=(2600, 300), pin_d=(2600, 640)).items():
    EXT[n] = uv('pull', 0, x, y, 150)
for k in (1, 2, 3, 5, 8):
    EXT['end_k%d' % k] = uv(1, k, 0, 400, 75)
for k in (1, 2, 3):
    EXT['endlo_k%d' % k] = uv(1, k, 0, 650, 50)
for k in (2, 4, 6, 8):
    EXT['top_k%d' % k] = uv(1, k, 1200, 0, 75)
    EXT['faceA_k%d' % k] = uv(1, k, 800, 60, 150)
for k in (1, 3, 5):
    EXT['faceB_k%d' % k] = uv(1, k, 120, 400, 150)
o = P.rd(P.FR['26'])
ms = [cv2.resize(P.rd(a), (1920, 1080), interpolation=cv2.INTER_CUBIC) for a in sys.argv[1:]]
def smp(im, u, v, r=2):
    u, v = int(u), int(v)
    return np.median(im[v-r:v+r+1, u-r:u+r+1].reshape(-1, 3), axis=0)[::-1]
for n, (u, v) in EXT.items():
    a = smp(o, u, v)
    print('%-9s o (%3d,%3d,%3d) %2d' % (n, *a, a[0]-a[2]), ' | '.join('d %+3d,%+3d,%+3d RB %2d' % (*(smp(m, u, v)-a), smp(m, u, v)[0]-smp(m, u, v)[2]) for m in ms))
