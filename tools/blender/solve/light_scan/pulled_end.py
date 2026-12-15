# 抽出盒沿盒长的颜色和边缘反差：原片和截图比，并估计原片这里相当于多少屏幕淡出。从项目根目录跑（26.0s 机位）：
#   pulled_end.py [截图，默认 captures/array_0026.png] [原片，默认 reference/frames/pv_0026.png]
# 估计淡出：out = 背景·(光/背景)^(1−f)，光取截图（它没有淡出），1−f = ln(原片/背景) / ln(截图/背景)。盒面和背景越接近这个比值越不准，所以也打出分母。
import os
import sys
import numpy as np
import cv2

sys.path.insert(0, os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')))
sys.dont_write_bytecode = True
import path_common as P
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from recipe7_common import fade_at, fade_recipe, to_linear

X_WINDOWS = tuple(range(300, 3000, 300))
WINDOW_PC = 300
FRONT_Y = (20.0, 110.0)     # 盒面上 PATH_A 以上那一段
TOP_H = (20.0, 130.0)
BG_STEP_PC = (60.0, 140.0)  # 顶面后棱再往后（y 负方向）多少是背景
BG = np.array((235.0, 230.0, 226.0))


def read(path):
    return cv2.imdecode(np.fromfile(path, np.uint8), cv2.IMREAD_COLOR)[..., ::-1].astype(np.float32)


def sample(image, points):
    q = P.project(CAM, points).astype(np.float32)
    v = cv2.remap(image, q[..., 0].reshape(-1, 1), q[..., 1].reshape(-1, 1), cv2.INTER_LINEAR).reshape(-1, 3)
    return np.median(v, axis=0), q.mean(0)


shot = P.load_shot()
CAM = (shot['rvec'], shot['tvec'], shot['f_px'])
pulled = shot['pulled']
ours = read(sys.argv[1] if len(sys.argv) > 1 else 'captures/array_0026.png')
film = read(sys.argv[2] if len(sys.argv) > 2 else 'reference/frames/pv_0026.png')
recipe = fade_recipe()
print('x      屏幕      | 盒面 L 原片/我们  R−B 原片/我们  1−f 估计(G) | 顶面 L 原片/我们 R−B | 后面背景 L 原片/我们 | 边缘反差(顶面−背景) 原片/我们 | 阵列淡出 f')
for x0 in X_WINDOWS:
    xs = np.arange(x0, x0 + WINDOW_PC, 6.0)
    fx, fy = np.meshgrid(xs, np.arange(FRONT_Y[0], FRONT_Y[1], 6.0))
    front = np.stack((fx.ravel() + pulled['dx'], fy.ravel() + pulled['dy'], np.full(fx.size, pulled['dz'] - 150.0)), 1)
    tx, th = np.meshgrid(xs, np.arange(TOP_H[0], TOP_H[1], 6.0))
    top = np.stack((tx.ravel() + pulled['dx'], np.full(tx.size, pulled['dy']), pulled['dz'] - th.ravel()), 1)
    bx, by = np.meshgrid(xs, -np.arange(BG_STEP_PC[0], BG_STEP_PC[1], 10.0))
    back = np.stack((bx.ravel() + pulled['dx'], by.ravel() + pulled['dy'], np.full(bx.size, pulled['dz'])), 1)
    a, center = sample(film, front)
    b, _ = sample(ours, front)
    c, _ = sample(film, top)
    d, _ = sample(ours, top)
    e, _ = sample(film, back)
    g, _ = sample(ours, back)
    u, v = center[0] / 1920.0, 1.0 - center[1] / 1080.0
    f = float(fade_at(np.array(u), np.array(v), recipe))
    bgl = to_linear(BG[1] / 255)
    denom = np.log(to_linear(b[1] / 255) / bgl)
    keep = np.log(to_linear(a[1] / 255) / bgl) / denom if abs(denom) > 1e-3 else float('nan')
    print('%4d (%4.0f,%3.0f) | %3.0f/%3.0f  %3.0f/%3.0f  %.2f(分母 %.3f) | %3.0f/%3.0f %3.0f/%3.0f | %3.0f/%3.0f | %+4.0f/%+4.0f | %.2f' % (
        x0, center[0], center[1], a.mean(), b.mean(), a[0] - a[2], b[0] - b[2], keep, denom, c.mean(), d.mean(), c[0] - c[2], d[0] - d[2], e.mean(), g.mean(), c.mean() - e.mean(), d.mean() - g.mean(), f))
