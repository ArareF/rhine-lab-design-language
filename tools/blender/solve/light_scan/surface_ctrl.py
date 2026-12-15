# 盒面特征的残余平移：量机位在盒面上的平面误差。卷盘剪影的残余要扣掉这一项才是深度造成的。
# 用法：surface_ctrl.py 帧 模型.png
import os, sys
os.environ['OPENCV_IO_ENABLE_OPENEXR'] = '1'
import cv2
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import probes3 as P

Z = 1.0
WIN = {'label': (324, 185, 864, 429), 'block': (110, 0, 300, 135), 'screw_TR': (2800, 10, 3000, 200), 'screw_BL': (0, 1800, 200, 2000), 'corner_LT': (0, 0, 110, 130),
       'edge_T': (1200, 0, 1900, 60), 'edge_B': (900, 1950, 1700, 2010), 'edge_R': (2950, 700, 3010, 1400)}
SEARCH = 40


def rect(k, im, hp=150):
    src = np.float32([P.proj(k, (x, y, hp)) for x, y in ((0, 0), (3000, 0), (3000, 2000), (0, 2000))])
    dst = np.float32([[60, 60], [3060, 60], [3060, 2060], [60, 2060]])
    M = cv2.getPerspectiveTransform(src, dst)
    return cv2.warpPerspective(im, M, (3120, 2120), flags=cv2.INTER_LINEAR)


def band(g):
    return cv2.GaussianBlur(g, (0, 0), 2.0) - cv2.GaussianBlur(g, (0, 0), 20.0)


def run(k, mp):
    o = P.rd(P.FR[k]).mean(axis=2).astype(np.float32)
    m = P.rd(mp).mean(axis=2).astype(np.float32)
    if m.shape != o.shape:
        m = cv2.resize(m, (o.shape[1], o.shape[0]), interpolation=cv2.INTER_CUBIC)
    ro, rm = band(rect(k, o)), band(rect(k, m))
    for n, (x0, y0, x1, y1) in WIN.items():
        x0, y0, x1, y1 = [v + 60 for v in (x0, y0, x1, y1)]
        t = ro[y0:y1, x0:x1]
        sx0, sy0 = max(x0 - SEARCH, 0), max(y0 - SEARCH, 0)
        s = rm[sy0:y1 + SEARCH, sx0:x1 + SEARCH]
        res = cv2.matchTemplate(s, t, cv2.TM_CCOEFF_NORMED)
        _, mx, _, loc = cv2.minMaxLoc(res)
        print(k, '%-9s 模型要平移 (%+5.1f,%+5.1f) PC, NCC %.2f' % (n, x0 - sx0 - loc[0], y0 - sy0 - loc[1], mx))


if __name__ == '__main__':
    run(sys.argv[1], sys.argv[2])
