# 离线套上 Godot 的屏幕淡出：Cycles 无淡出的渲染 → Godot 烘完以后会显示的样子。公式和 addons/vitrine/shaders/baked_light.gdshader 一样，
# 参数直接读配方 baked_light_0026.tres（baked_fade_fit.py 拟合出来的）。抽出盒不淡出，遮罩由 recipe7.py --mask 渲出来。
# 用法：recipe7_fade.py 无淡出.png 遮罩.png 输出.png [--crop x0 y0]（输入是裁切渲染时给左上角，遮罩永远是全图）
#   [--fade "中心 u v、半轴右左上下、指数、起止半径"]：不读配方，用这 9 个数（重新拟合的淡出）
#   [--line 线遮罩.png 配置.json]：模拟拼图集时乘线（配置的 line_post，公式见 recipe7_common.line_tint）。线遮罩由 recipe7.py --lineview 渲出来（绿 = 线，红 = 端面边，蓝 = 沿盒长的权重）。
import json
import os
import sys
import numpy as np
import cv2

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.dont_write_bytecode = True
from recipe7_common import FRAME, fade_at, fade_recipe as recipe, to_encoded, to_linear

EPSILON = 1e-4


def read(path):
    return cv2.imdecode(np.fromfile(path, np.uint8), cv2.IMREAD_COLOR).astype(np.float32) / 255


def write(path, bgr):
    ok, buf = cv2.imencode(os.path.splitext(path)[1], np.clip(bgr * 255 + 0.5, 0, 255).astype(np.uint8))
    open(path, 'wb').write(buf.tobytes())


def fade_factor(shape, origin, p):
    # 像素中心的画面坐标，y 向上
    yy, xx = np.mgrid[0:shape[0], 0:shape[1]].astype(np.float32)
    return fade_at((xx + origin[0] + 0.5) / FRAME[0], 1 - (yy + origin[1] + 0.5) / FRAME[1], p)


def apply_line(nofade, mask, view, f, cfg):
    # 遮罩按 sRGB 存的，要解码回去。抽出盒不淡出、全长都看得到，直接 depth_pulled
    line, edge, ramp = to_linear(view[..., 1:2]), to_linear(view[..., 2:3]), to_linear(view[..., 0:1])
    array = (cfg['tint0'] + cfg['tint1'] * f * f) * ramp
    strength = array * (1 - mask) + cfg['depth_pulled'] * mask
    return to_encoded(to_linear(nofade) * (1 - strength * line) * (1 - cfg['depth_edge'] * edge))


def fade(nofade, mask, origin=(0, 0), override=None):
    p = recipe()
    if override:
        p.update(center=override[:2], axes=override[2:6], power=override[6], range=override[7:9])
    # 配方里的颜色是 sRGB 编码的，source_color 在着色器里转成线性。OpenCV 是 BGR
    bg = to_linear(np.array(p['color'][::-1], np.float32))
    light = to_linear(nofade)
    f = fade_factor(nofade.shape[:2], origin, p)[..., None]
    faded = bg * np.power(np.maximum(light, EPSILON) / bg, 1 - f)
    # 遮罩是渲染时抗锯齿过的覆盖率，按显示线性值混，和 MSAA 在显示线性值里解析一致
    return to_encoded(light * mask + faded * (1 - mask))


if __name__ == '__main__':
    args = sys.argv[1:]
    origin = (0, 0)
    if '--crop' in args:
        i = args.index('--crop')
        origin = (int(args[i + 1]), int(args[i + 2]))
        del args[i:i + 3]
    override = None
    if '--fade' in args:
        i = args.index('--fade')
        override = [float(v) for v in args[i + 1].split()]
        del args[i:i + 2]
    line = None
    if '--line' in args:
        i = args.index('--line')
        line = (args[i + 1], json.load(open(args[i + 2], encoding='utf-8'))['line_post'])
        del args[i:i + 3]
    image = read(args[0])
    mask = read(args[1])[..., 1:2]
    mask = mask[origin[1]:origin[1] + image.shape[0], origin[0]:origin[0] + image.shape[1]]
    if line:
        view = read(line[0])
        view = view[origin[1]:origin[1] + image.shape[0], origin[0]:origin[0] + image.shape[1]]
        image = apply_line(image, mask, view, fade_factor(image.shape[:2], origin, recipe())[..., None], line[1])
    write(args[2], fade(image, mask, origin, override))
