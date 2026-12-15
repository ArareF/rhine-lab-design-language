# 拟合 baked_light 的屏幕淡出：只调 Godot 的配方，不用重烘。输出可以直接抄进配方的 fade_* 参数。
# 模型和 addons/vitrine/shaders/baked_light.gdshader 一样：显示线性值按几何平均混向背景，out = bg * (light / bg) ^ (1 - f)，
# f 是分上下左右半轴的超椭圆 smoothstep。分数 = 亮度差（8 位）+ 分格对比度比的对数差，只看对亮度差会把对比度全吃掉。
#
# 先截两张（<配方> 是镜头阵列用的 baked_light 配方名）：
#   godot --path . res://lab/lab.tscn -- --shot=<镜头> --capture=<绝对路径>/nofade.png --mat.<配方>.fade_strength=0.0
#   godot --path . res://lab/lab.tscn -- --shot=<镜头> --capture=<绝对路径>/excluded.png --node.Array:visible=false --mat.<配方>.fade_strength=0.0
# 第二张只有不参与淡出的物件（抽出盒），它们从分数里扣掉。
# 用法：baked_fade_fit.py nofade.png 原片.png excluded.png [--ui "x0,x1,y0,y1 x0,x1,y0,y1"] [--start "配方当前的 9 个数"]
# --start 的顺序：中心 u、中心 v、半轴右、左、上、下、指数、起始半径、结束半径。
# 运动镜头逐时刻拟合用 motion_fade_fit.py，它用这里的 FadeProblem。
import sys
import numpy as np
import cv2
from scipy.optimize import minimize

# 背景色（8 位 sRGB，和 cassette_materials.FOG_COLOR、配方的 fade_color 一致）
BG_RGB = (235, 230, 226)
DOWNSCALE = 3
GRID = (8, 6)
HIGHPASS_SIGMA = 4
# 对比度比的底，防止空白格除零（显示值 0–1）
MIN_STD = 3e-4
CONTRAST_WEIGHT = 6.0
EXCLUDE_THRESHOLD = 3 / 255
DEFAULT_START = [0.525, 0.37, 0.63, 0.72, 0.416, 0.416, 2.72, 0.279, 1.103]


def read(path):
    return cv2.imdecode(np.fromfile(path, np.uint8), cv2.IMREAD_COLOR).astype(np.float32) / 255


def to_linear(c):
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def to_encoded(c):
    c = np.clip(c, 0, 1)
    return np.where(c <= 0.0031308, c * 12.92, 1.055 * np.power(c, 1 / 2.4) - 0.055)


def luma(x):
    return x.mean(-1)


def highpass(x):
    return luma(x) - cv2.GaussianBlur(luma(x), (0, 0), HIGHPASS_SIGMA)


class FadeProblem:
    """一张无淡出的图（显示值 0–1，BGR）对原片，excluded 里有东西的像素（抽出盒）不淡出，也不算分。"""

    def __init__(self, nofade, film, excluded, ui_rects):
        bg = np.array(BG_RGB[::-1], np.float32) / 255
        H, W = film.shape[:2]
        mask = np.ones((H, W), bool)
        for x0, x1, y0, y1 in ui_rects:
            mask[y0:y1, x0:x1] = False
        exclude = cv2.dilate((np.abs(excluded - bg).max(-1) > EXCLUDE_THRESHOLD).astype(np.uint8), np.ones((5, 5), np.uint8)).astype(bool)

        def small(a):
            return cv2.resize(a, (W // DOWNSCALE, H // DOWNSCALE), interpolation=cv2.INTER_AREA)

        self.F, self.N = small(film), to_linear(small(nofade))
        self.valid = small((mask & ~exclude).astype(np.float32)) > 0.99
        self.kept = small(exclude.astype(np.float32)) > 0.5
        self.bg_linear = to_linear(bg)
        yy, xx = np.mgrid[0:self.F.shape[0], 0:self.F.shape[1]].astype(np.float32)
        self.u, self.v = (xx + 0.5) / self.F.shape[1], 1 - (yy + 0.5) / self.F.shape[0]
        self.film_high = highpass(self.F)

    def fade_of(self, p):
        """每个像素的淡出系数（强度 1）。"""
        cu, cv_, right, left, up, down, power, r0, r1 = p
        dx, dy = self.u - cu, self.v - cv_
        dx, dy = dx / np.where(dx < 0, left, right), dy / np.where(dy > 0, up, down)
        r = (np.abs(dx) ** power + np.abs(dy) ** power) ** (1 / power)
        t = np.clip((r - r0) / (r1 - r0), 0, 1)
        return t * t * (3 - 2 * t)

    def render(self, p):
        f = np.where(self.kept, 0, self.fade_of(p))[..., None]
        return to_encoded(self.bg_linear * np.power(np.maximum(self.N, 1e-4) / self.bg_linear, 1 - f))

    def measure(self, out):
        valid = self.valid
        l1 = np.abs((luma(out) - luma(self.F)) * 255)[valid].mean()
        high = highpass(out)
        gx, gy = GRID
        cell_h, cell_w = out.shape[0] // gy, out.shape[1] // gx
        ratios = []
        for j in range(gy):
            for i in range(gx):
                cell = (slice(j * cell_h, (j + 1) * cell_h), slice(i * cell_w, (i + 1) * cell_w))
                m = valid[cell]
                if m.sum() >= 20:
                    ratios.append((high[cell][m].std() + MIN_STD) / (self.film_high[cell][m].std() + MIN_STD))
        warm = ((out[..., 2] - out[..., 0]) - (self.F[..., 2] - self.F[..., 0]))[valid].mean() * 255
        return l1, float(np.abs(np.log(ratios)).mean()), warm

    def score(self, p):
        if p[7] >= p[8] or min(p[2:6]) <= 0.05 or p[6] < 1:
            return 1e3
        l1, contrast, _ = self.measure(self.render(p))
        return l1 + CONTRAST_WEIGHT * contrast


def option(args, name, default):
    if name not in args:
        return default
    i = args.index(name)
    value = args[i + 1]
    del args[i:i + 2]
    return value


def main():
    args = sys.argv[1:]
    ui_rects = [tuple(int(v) for v in r.split(',')) for r in option(args, '--ui', '').split()]
    start = [float(v) for v in option(args, '--start', ' '.join(map(str, DEFAULT_START))).split()]
    problem = FadeProblem(read(args[0]), read(args[1]), read(args[2]), ui_rects)
    print('起点：|dL| %.2f，对比度对数差 %.3f，R-B 差 %.2f' % problem.measure(problem.render(start)))
    result = minimize(problem.score, start, method='Nelder-Mead', options=dict(maxiter=800, xatol=1e-3, fatol=1e-3))
    p = result.x
    print('结果：|dL| %.2f，对比度对数差 %.3f，R-B 差 %.2f' % problem.measure(problem.render(p)))
    print('fade_center = Vector2(%.3f, %.3f)' % (p[0], p[1]))
    print('fade_axes = Vector4(%.3f, %.3f, %.3f, %.3f)' % tuple(p[2:6]))
    print('fade_power = %.3f' % p[6])
    print('fade_range = Vector2(%.3f, %.3f)' % (p[7], p[8]))


if __name__ == '__main__':
    main()
