# 26s 抽出盒沿 y 的亮度和 R−B，查亮带用：pull_profile.py 图...
import json, os, sys
import numpy as np, cv2
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import probes3 as P
S = json.load(open('./tools/blender/shots/0026.json', encoding='utf-8'))
p = S['pulled']
K = np.array([[S['f_px'], 0, 960], [0, S['f_px'], 540], [0, 0, 1]], float)
def uv(x, y, h):
    q, _ = cv2.projectPoints(np.array([[x + p['dx'], y + p['dy'], -h + p['dz']]], float), np.array(S['rvec'], float), np.array(S['tvec'], float), K, None)
    return q[0, 0]
o = P.rd(P.FR['26'])
ms = [(a, cv2.resize(P.rd(a), (1920, 1080), interpolation=cv2.INTER_CUBIC)) for a in sys.argv[1:]]
def smp(im, u, v, r=1):
    u, v = int(u), int(v)
    return np.median(im[v-r:v+r+1, u-r:u+r+1].reshape(-1, 3), axis=0)[::-1]
for x in (1400, 2000, 2600):
    print('x', x)
    ys = (40, 80, 120, 160, 190, 200, 210, 220, 240, 260, 300, 340, 400, 500, 600)
    print('  y    ', ' '.join('%6d' % y for y in ys))
    print('  原片 ', ' '.join('%3d/%-2d' % (smp(o, *uv(x, y, 150)).mean(), smp(o, *uv(x, y, 150))[0]-smp(o, *uv(x, y, 150))[2]) for y in ys))
    for n, m in ms:
        print('  模型 ', ' '.join('%3d/%-2d' % (smp(m, *uv(x, y, 150)).mean(), smp(m, *uv(x, y, 150))[0]-smp(m, *uv(x, y, 150))[2]) for y in ys))
