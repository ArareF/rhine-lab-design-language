# 00:26 的淡出场：用阵列板面上沿的量点估计每点的雾比例，拟合屏幕空间的椭圆。原片的淡出更像后期的白色暗角，不是按深度的雾。
# 假设板面本来的颜色是深处的颜色 S，雾色是背景色：C = (1−f)·S + f·BG，用 B 通道反解 f。
import json, os, sys
import cv2
import numpy as np
from scipy.optimize import least_squares
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import probes3 as P

SHOT = json.load(open('./tools/blender/shots/0026.json', encoding='utf-8'))
Km = np.array([[SHOT['f_px'], 0, 960], [0, SHOT['f_px'], 540], [0, 0, 1]], float)
o = P.rd(P.FR['26'])


def lin(c):
    c = np.asarray(c, float) / 255
    return np.where(c <= .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4)


pts = []
S = lin(np.array([169, 150, 126.0]))
BG = lin(np.array([235, 230, 226.0]))
for p in SHOT['plates']:
    for x in (300, 900, 1500, 2100, 2700):
        q, _ = cv2.projectPoints(np.array([[x + p['dx'], 60 + p['dy'], -150 + p['dz']]], float), np.array(SHOT['rvec'], float), np.array(SHOT['tvec'], float), Km, None)
        u, v = q[0, 0]
        if 4 <= u < 1916 and 4 <= v < 1076:
            c = lin(np.median(o[int(v) - 2:int(v) + 3, int(u) - 2:int(u) + 3].reshape(-1, 3), axis=0)[::-1])
            f = np.clip((c[2] - S[2]) / (BG[2] - S[2]), 0, 1)
            pts.append((u, v, f))
pts = np.array(pts)
# 去掉 UI 文字附近
mask = ~((pts[:, 0] < 360) & (pts[:, 1] < 240))
pts = pts[mask]


def model(x, u, v):
    cu, cv, au, av, rot, r0, r1, fmin = x
    c, s = np.cos(rot), np.sin(rot)
    du, dv = u - cu, v - cv
    a = (du * c + dv * s) / au
    b = (-du * s + dv * c) / av
    r = np.sqrt(a * a + b * b)
    t = np.clip((r - r0) / max(r1 - r0, 1e-3), 0, 1)
    return fmin + (1 - fmin) * t * t * (3 - 2 * t)


res = least_squares(lambda x: model(x, pts[:, 0], pts[:, 1]) - pts[:, 2], [1050, 600, 900, 500, 0.2, 0.3, 1.1, 0.0], loss='soft_l1', f_scale=0.1, bounds=([600, 300, 300, 200, -1, 0, .3, 0], [1500, 900, 2000, 1500, 1, 1.5, 3, .5]))
print('椭圆 中心 (%.0f,%.0f) 半轴 %.0f %.0f 旋转 %.2f rad r0 %.2f r1 %.2f fmin %.2f rms %.3f n %d' % (*res.x, np.sqrt(np.mean((model(res.x, pts[:, 0], pts[:, 1]) - pts[:, 2]) ** 2)), len(pts)))
