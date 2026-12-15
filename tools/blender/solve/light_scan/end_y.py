# 端面沿 y、沿 h 的亮度和 R−B：endy.py 图...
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
o = P.rd(P.FR['26'])
ms = [cv2.resize(P.rd(a), (1920, 1080), interpolation=cv2.INTER_CUBIC) for a in sys.argv[1:]]
def smp(im, u, v, r=1):
    u, v = int(u), int(v)
    return np.median(im[v-r:v+r+1, u-r:u+r+1].reshape(-1, 3), axis=0)[::-1]
for r, k in ((1, 1), (1, 2), (1, 3), (1, 4)):
    for h in (35, 110):
        for nm, im in [('o', o)] + [('m%d' % i, m) for i, m in enumerate(ms)]:
            row = []
            for y in (150, 250, 350, 450, 550, 650, 750, 850):
                u, v = uv(r, k, 0, y, h)
                a = smp(im, u, v)
                row.append('%3d/%-2d' % (a.mean(), a[0] - a[2]))
            print('k%d h%3d %-3s' % (k, h, nm), ' '.join(row))
# 28s、31s：盒子端面
for fr in ('28', '31'):
    im = P.rd(P.FR[fr])
    for x in (0, 3000):
        for h in (35, 110):
            row = []
            for y in (100, 300, 500, 700, 900, 1100, 1300, 1500, 1700, 1900):
                u, v = P.proj(fr, (x, y, h))
                if 2 <= u < 1918 and 2 <= v < 1078:
                    a = smp(im, u, v)
                    row.append('%3d/%-2d' % (a.mean(), a[0] - a[2]))
                else:
                    row.append('  -   ')
            print(fr, 'x%4d h%3d' % (x, h), ' '.join(row))
