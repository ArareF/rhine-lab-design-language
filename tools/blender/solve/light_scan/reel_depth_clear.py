# 清晰态的卷盘深度：33s（斜看）和 35s（近正视）都能直接看到卷盘，没有磨砂模糊。
# 两帧都校正到盒面（h=150），卷盘相对盒面的平移就是视差，由已知机位反解高度 h。
import json, os, sys
os.environ['OPENCV_IO_ENABLE_OPENEXR'] = '1'
import cv2
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import probes3 as P

SP = P.SP
Z = 1.0
FR = {'33': SP + '/seq2/h33.png', '35': SP + '/seq2/h35.png'}


def homog(k, hp=150):
    src = np.float32([P.proj(k, (x, y, hp)) for x, y in ((0, 0), (3000, 0), (3000, 2000), (0, 2000))])
    dst = np.float32([[0, 0], [3000 * Z, 0], [3000 * Z, 2000 * Z], [0, 2000 * Z]])
    return cv2.getPerspectiveTransform(src, dst)


def rect(k):
    im = cv2.imdecode(np.fromfile(FR[k], dtype=np.uint8), cv2.IMREAD_COLOR).mean(axis=2).astype(np.float32)
    return cv2.warpPerspective(im, homog(k), (int(3000 * Z), int(2000 * Z)), flags=cv2.INTER_CUBIC)


def band(g):
    return cv2.GaussianBlur(g, (0, 0), 2.0) - cv2.GaussianBlur(g, (0, 0), 25.0)


def apparent(k, X, Y, h):
    # 高度 h 的点投到图上，再映射回盒面平面
    uv = np.float32([[P.proj(k, (X, Y, h))]])
    q = cv2.perspectiveTransform(uv, homog(k))[0, 0] / Z
    return q


a = band(rect('33'))
b = band(rect('35'))
for name, (x0, y0, x1, y1), (cx, cy) in (('small', (1800, 300, 2550, 1040), (2172, 672)), ('big_top', (800, 440, 1720, 900), (1248, 1006)), ('fins', (330, 680, 720, 1270), (500, 1000))):
    # 35s 的窗口当模板，在 33s 里搜
    tpl = b[int(y0 * Z):int(y1 * Z), int(x0 * Z):int(x1 * Z)]
    pad = 200
    sx0, sy0 = max(int((x0 - pad) * Z), 0), max(int((y0 - pad) * Z), 0)
    srch = a[sy0:int((y1 + pad) * Z), sx0:int((x1 + pad) * Z)]
    res = cv2.matchTemplate(srch, tpl, cv2.TM_CCOEFF_NORMED)
    _, mx, _, loc = cv2.minMaxLoc(res)
    dx = (loc[0] + sx0) / Z - x0
    dy = (loc[1] + sy0) / Z - y0
    print('%-8s 33s 相对 35s 平移 (%+6.1f,%+6.1f) PC, NCC %.3f' % (name, dx, dy, mx))
    for h in (128, 110, 103, 90, 78, 60, 40, 20):
        p33 = apparent('33', cx, cy, h)
        p35 = apparent('35', cx, cy, h)
        print('    h=%3d 预测平移 (%+6.1f,%+6.1f)' % (h, p33[0] - p35[0], p33[1] - p35[1]))
