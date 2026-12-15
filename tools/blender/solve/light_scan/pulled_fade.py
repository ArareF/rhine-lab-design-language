# 配方第七轮阶段 4：抽出盒给部分淡出（baked_light_pulled_0026 的 fade_strength 现在是 0）行不行，离线试，不用重烘。从项目根目录跑：
#   pulled_fade.py 截图.png [--fade "9 个数"] [--out 目录]
# 淡出的形状和阵列一样（--fade 不给就读配方），f 乘 strength；"右端"一组只按屏幕位置给：f 从 ONLY_END 开始往 1 拉满，再乘 strength。
# 看：整块抽出盒和右端（屏幕 x>850）对原片的亮度差、R−B 差。
import argparse
import os
import sys

import cv2
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.dont_write_bytecode = True
sys.path.insert(0, HERE)
from recipe7_common import FRAME, fade_at, fade_recipe, to_encoded, to_linear

MASK = 'captures/recipe7/stage1/pulled_mask.png'
FILM = 'reference/frames/pv_0026.png'
STRENGTHS = (0.0, 0.3, 0.5, 0.7, 1.0)
ONLY_END = 0.9
END_X = 850
LABEL_BOX = (585, 655, 235, 320)  # 标签（x0, x1, y0, y1）不算，纸不该淡出
EDGE_PX = 2


def read(path):
    return cv2.imdecode(np.fromfile(path, np.uint8), cv2.IMREAD_COLOR)[..., ::-1].astype(np.float32) / 255


def report(name, shown, film, inside, end):
    d = (shown - film) * 255
    print('%-14s 整块 |dL| %5.2f dL %+5.1f R−B %+5.1f | 右端 |dL| %5.2f dL %+5.1f R−B %+5.1f' % (name, np.abs(d.mean(-1))[inside].mean(), d.mean(-1)[inside].mean(), (d[..., 0] - d[..., 2])[inside].mean(), np.abs(d.mean(-1))[end].mean(), d.mean(-1)[end].mean(), (d[..., 0] - d[..., 2])[end].mean()))


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('shot')
    parser.add_argument('--fade')
    parser.add_argument('--out')
    args = parser.parse_args()
    shot, film = read(args.shot), read(FILM)
    mask = read(MASK)[..., 1]
    p = fade_recipe()
    if args.fade:
        v = [float(a) for a in args.fade.split()]
        p.update(center=v[:2], axes=v[2:6], power=v[6], range=v[7:9])
    yy, xx = np.mgrid[0:FRAME[1], 0:FRAME[0]].astype(np.float32)
    f = fade_at((xx + 0.5) / FRAME[0], 1 - (yy + 0.5) / FRAME[1], p)
    inside = cv2.erode((mask > 0.99).astype(np.uint8), np.ones((3, 3), np.uint8)) > 0
    x0, x1, y0, y1 = LABEL_BOX
    inside[y0:y1, x0:x1] = False
    end = inside & (xx > END_X)
    bg = to_linear(np.array(p['color'], np.float32))
    light = to_linear(shot)
    for strength in STRENGTHS:
        for name, g in (('全块', f * strength), ('只右端', np.clip((f - ONLY_END) / (1 - ONLY_END), 0, 1) * strength)):
            out = bg * np.power(np.maximum(light, 1e-4) / bg, 1 - g[..., None])
            shown = to_encoded(light * (1 - mask[..., None]) + out * mask[..., None])
            report('%s %.1f' % (name, strength), shown, film, inside, end)
            if args.out and strength in (0.5,):
                ok, buf = cv2.imencode('.png', np.clip(shown[..., ::-1] * 255 + 0.5, 0, 255).astype(np.uint8))
                open(os.path.join(args.out, 'pulled_%s_%.1f.png' % ('all' if name == '全块' else 'end', strength)), 'wb').write(buf.tobytes())


main()
