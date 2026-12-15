# 留出帧探针：hprobes.py 帧号 渲染.png
import cv2, numpy as np, os, json, sys
SP = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def rd(p):
    return cv2.imdecode(np.fromfile(p, dtype=np.uint8), cv2.IMREAD_COLOR)


H = json.load(open('./tools/blender/shots/holdout.json', encoding='utf-8'))
PTS = {'cover_top': (1500, 120, 150), 'cover_right': (2700, 1000, 150), 'cover_lowleft': (450, 1500, 150), 'block_front': (202, 60, 141), 'label_blank': (640, 350, 150),
       'bigreel_ring': (1245 + 420, 1003, 150), 'bigreel_hole': (1245, 1003, 150), 'smallreel_ring': (2171 + 240, 670, 150), 'margin_left': (100, 500, 150)}


def proj(k, P):
    h = H[k]
    f = h['f_px']
    K = np.array([[f, 0, 960], [0, f, 540], [0, 0, 1]], float)
    p, _ = cv2.projectPoints(np.array([[P[0], P[1], -P[2]]], float), np.array(h['rvec'], float), np.array(h['tvec'], float), K, None)
    return p[0, 0]


def med(im, u, v, r=4):
    u, v = int(round(u)), int(round(v))
    return np.median(im[v - r:v + r + 1, u - r:u + r + 1].reshape(-1, 3), axis=0)[::-1]


k = sys.argv[1]
o = rd(os.path.join(SP, 'seq2', 'h%s.png' % k))
m = rd(sys.argv[2])
if m.shape[:2] != o.shape[:2]:
    m = cv2.resize(m, (o.shape[1], o.shape[0]), interpolation=cv2.INTER_CUBIC)
res = {}
for n, P in PTS.items():
    u, v = proj(k, P)
    a = med(o, u, v)
    b = med(m, u, v)
    res[n] = (a, b)
    print('%-14s orig %-16s lum=%5.1f R-B=%3d | model %-16s lum=%5.1f R-B=%3d' % (n, tuple(int(x) for x in a), a.mean(), a[0] - a[2], tuple(int(x) for x in b), b.mean(), b[0] - b[2]))
c = res['cover_right']
bk = res['block_front']
print('cover-block: orig %.1f model %.1f' % (c[0].mean() - bk[0].mean(), c[1].mean() - bk[1].mean()))
print('hole-ring:   orig %.1f model %.1f' % (res['bigreel_hole'][0].mean() - res['bigreel_ring'][0].mean(), res['bigreel_hole'][1].mean() - res['bigreel_ring'][1].mean()))
