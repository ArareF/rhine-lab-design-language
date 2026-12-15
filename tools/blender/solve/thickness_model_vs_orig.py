# 端面剖面对比：原片和模型都按解出的机位拉直到"距预测背线 d 像素"，取中值
# 用法：thickness_model_vs_orig.py <帧号> <原片.png> <模型.png>
import json, os, sys
import cv2
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
H = json.load(open(os.path.join(HERE, '..', 'shots', 'holdout.json'), encoding='utf-8'))
T = 150.0
k, fo, fm = sys.argv[1], sys.argv[2], sys.argv[3]


def rd(p):
    return cv2.imdecode(np.fromfile(p, dtype=np.uint8), cv2.IMREAD_COLOR).astype(np.float32).mean(axis=2)


h = H[k]
f = h['f_px']
K = np.array([[f, 0, 960], [0, f, 540], [0, 0, 1]], float)


def pr(x, y, hh):
    p, _ = cv2.projectPoints(np.array([[x, y, -hh]], float), np.array(h['rvec']), np.array(h['tvec']), K, None)
    return p[0, 0]


Yv = np.linspace(0, 2000, 51)
P0 = np.array([pr(0, v, 0) for v in Yv])
Pf = np.array([pr(0, v, T) for v in Yv])
ys = np.arange(int(P0[:, 1].min()) + 70, int(P0[:, 1].max()) - 60)
xb = np.interp(ys, P0[:, 1], P0[:, 0])
xf = np.interp(ys, Pf[:, 1], Pf[:, 0])
print('T=150 对应宽度 %.1f px，接缝 h=78 在 %.1f px' % (np.median(xf - xb), np.median(xf - xb) * 78 / T))
dd = np.arange(-4, 62, 2.0)
mx = (xb[:, None] + dd[None, :]).astype(np.float32)
my = np.repeat(ys[:, None], len(dd), axis=1).astype(np.float32)
print('d      ', ' '.join('%4d' % d for d in dd))
for name, p in (('orig', fo), ('model', fm)):
    im = rd(p)
    if im.shape[:2] != (1080, 1920):
        im = cv2.resize(im, (1920, 1080), interpolation=cv2.INTER_CUBIC)
    print('%-7s' % name, ' '.join('%4d' % v for v in np.median(cv2.remap(im, mx, my, cv2.INTER_CUBIC), axis=0)))
