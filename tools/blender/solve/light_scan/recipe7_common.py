# 配方第七轮共用的小函数，不依赖 bpy、cv2，Blender 自带的 Python 和独立 venv 都能用。
# 淡出的公式和 addons/vitrine/shaders/baked_light.gdshader 一样，参数读配方 baked_light_0026.tres。
import math
import os
import re
import sys
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
TOOLS = os.path.normpath(os.path.join(HERE, '..', '..'))
TRES = os.path.normpath(os.path.join(HERE, '..', '..', '..', '..', 'lab', 'materials', 'baked_light_0026.tres'))
FRAME = (1920, 1080)
if TOOLS not in sys.path:
    sys.path.insert(0, TOOLS)
import cassette_layout as L


def to_linear(c):
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def to_encoded(c):
    c = np.clip(c, 0, 1)
    return np.where(c <= 0.0031308, c * 12.92, 1.055 * np.power(c, 1 / 2.4) - 0.055)


def fade_recipe():
    text = open(TRES, encoding='utf-8').read()

    def numbers(name):
        m = re.search(r'shader_parameter/%s = (?:\w+\()?([-0-9., ]+)\)?' % name, text)
        return [float(v) for v in m.group(1).split(',')]
    return dict(strength=numbers('fade_strength')[0], center=numbers('fade_center'), axes=numbers('fade_axes'), power=numbers('fade_power')[0], range=numbers('fade_range'), color=numbers('fade_color')[:3])


def fade_at(u, v, p):
    # u、v 是画面坐标，v 向上，和着色器的 (SCREEN_UV.x, 1 - SCREEN_UV.y) 一样
    right, left, up, down = p['axes']
    dx, dy = u - p['center'][0], v - p['center'][1]
    dx, dy = dx / np.where(dx < 0, left, right), dy / np.where(dy > 0, up, down)
    r = (np.abs(dx) ** p['power'] + np.abs(dy) ** p['power']) ** (1 / p['power'])
    t = np.clip((r - p['range'][0]) / (p['range'][1] - p['range'][0]), 0, 1)
    return p['strength'] * t * t * (3 - 2 * t)


def layout_y(y):
    # 版面读数 → 盒面真实 y，和 build_cassette 的 yt 一样（cassette_layout.yt）
    return L.yt(y)


def layout_path(name):
    # 版面里一条线的折点（读数坐标）和是否闭合。RIM_TOP 是外沿带（距边 8–23）顶上那一段
    if name == 'RIM_TOP':
        rim = (L.RIM_INSET_OUTER + L.RIM_INSET_INNER) * 0.5
        return [(rim, rim + 5.0), (2893.0, rim + 5.0)], False
    path = getattr(L, name)
    if name == 'PILL_SLOT':
        out = []
        for p in path:
            if p[0] == 'arc':
                _, cx, cy, r, a0, a1 = p
                out += [(cx + r * math.cos(math.radians(a0 + (a1 - a0) * i / 12)), cy - r * math.sin(math.radians(a0 + (a1 - a0) * i / 12))) for i in range(13)]
            else:
                out.append((float(p[0]), float(p[1])))
        return out, False
    return [(float(a), float(b)) for a, b in path], name.startswith('PANEL')


def line_mask(spec):
    # 盒面坐标里的软线遮罩（行是 y，列是 x）：每条线一个高斯剖面（σ PC），按线段方向加权（横线 1，竖线 vertical）。
    # 版面数字是 35s 校正图的读数，先换成真实 y（y=152 这段差 4.6 PC），再平移 shift_y（斜看的位移，剩下的约 −2.5 PC）。
    density = spec.get('px_per_pc', 0.5)
    w, h = int(L.W * density), int(L.H * density)
    mask = np.zeros((h, w), np.float32)
    xs = (np.arange(w) + 0.5) / density
    ys = (np.arange(h) + 0.5) / density
    shift = spec.get('shift_y', 0.0)
    vertical = spec.get('vertical', 0.0)
    for name, sigma, weight in spec['lines']:
        path, closed = layout_path(name)
        pts = path + [path[0]] if closed else path
        reach = sigma * 4.0
        for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
            y0 = layout_y(y0) + shift
            y1 = layout_y(y1) + shift
            dx, dy = x1 - x0, y1 - y0
            seg = math.hypot(dx, dy)
            if seg < 1e-6:
                continue
            i0, i1 = np.searchsorted(xs, min(x0, x1) - reach), np.searchsorted(xs, max(x0, x1) + reach)
            j0, j1 = np.searchsorted(ys, min(y0, y1) - reach), np.searchsorted(ys, max(y0, y1) + reach)
            if i1 <= i0 or j1 <= j0:
                continue
            gx, gy = np.meshgrid(xs[i0:i1], ys[j0:j1])
            t = np.clip(((gx - x0) * dx + (gy - y0) * dy) / (seg * seg), 0.0, 1.0)
            d2 = (gx - x0 - t * dx) ** 2 + (gy - y0 - t * dy) ** 2
            horizontal = abs(dx) / seg
            amount = weight * (vertical + (1.0 - vertical) * horizontal) * np.exp(-0.5 * d2 / (sigma * sigma))
            mask[j0:j1, i0:i1] = np.maximum(mask[j0:j1, i0:i1], amount)
    return mask


def line_tint(cfg, f, pc_x):
    # 阵列的线在淡出之前乘的比例。量到的（每块盒子一段）：淡出以后的相对深度 f 小时 1–1.5%，f 0.6–0.8 时 2.5–3%，f 0.9 以上不到 1%，所以按 f² 长；
    # 沿盒长（x）原片在 x 大的那头才明显，x_ramp = [x0, x1, low]。抽出盒不淡出、全长都看得到，不用这个，直接 depth_pulled
    x0, x1, low = cfg['x_ramp']
    ramp = np.clip((pc_x - x0) / (x1 - x0), 0.0, 1.0)
    return (cfg['tint0'] + cfg['tint1'] * f * f) * (low + (1.0 - low) * ramp)
