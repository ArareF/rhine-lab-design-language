# 每个基底的局部对比度（std/mean，线性 G，窗口 60px@960）。basis_contrast.py 目录 [名字...]
import os, sys
os.environ['OPENCV_IO_ENABLE_OPENEXR'] = '1'
import cv2
import numpy as np
sys.path.insert(0, './tools/blender/solve/light_scan')
import fit_common as FC
import probes3 as P
d = sys.argv[1]
names = sys.argv[2:] or ['DOME', 'KEY', 'FILL', 'SIDE', 'TOP']


def lin(c):
    c = np.asarray(c, np.float32) / 255
    return np.where(c <= .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4)


WIN = {'中上': (620, 230, 780, 300), '中间': (500, 300, 680, 400), '中下': (430, 400, 620, 500), '右中': (700, 320, 860, 420), '左下': (150, 400, 330, 500)}
o = cv2.resize(lin(P.rd(P.FR['26'])[..., ::-1].astype(np.float32)), (960, 540), interpolation=cv2.INTER_AREA)
ims = {n: FC.load(os.path.join(d, '26_%s.exr' % n)).astype(np.float32) for n in names}
print('%-8s' % '窗口', ' '.join('%-11s' % n for n in ['原片'] + names))
for w, (x0, y0, x1, y1) in WIN.items():
    def m(im):
        g = cv2.GaussianBlur(im, (0, 0), 1.5)[y0:y1, x0:x1, 1]
        return '%.3f/%.3f' % (g.mean(), g.std() / max(g.mean(), 1e-5))
    print('%-8s' % w, ' '.join('%-11s' % m(i) for i in [o] + [ims[n] for n in names]))
