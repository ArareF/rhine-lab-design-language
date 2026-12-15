# 每个像素隐含的屏幕淡出 f：out = 背景·(光/背景)^(1−f) 反解，不拟合任何形状，看 f 自己长什么样。光用没有淡出的渲染或截图。从项目根目录跑：
#   implied_fade.py 输出.jpg 原片.png 无淡出.png [原片.png 无淡出.png ...] [--npy 目录]
# 每组一行：左原片，右隐含的 f（白色等值线每 0.1，红色 0.5）。--npy 时存每组的 f，文件名按原片。
import os
import sys

import cv2
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.normpath(os.path.join(HERE, '..')))
import path_common as C

BG_RGB = (226, 230, 235)  # 8 位，BGR
BLUR_SIGMA = 5
DARK_THRESHOLD = -0.08    # 只用无淡出明显比背景暗的像素（ln 亮度）
MIN_COVER = 0.15
PANEL = (960, 540)
CONTOURS = (0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.7, 0.8, 0.9)
JPEG_QUALITY = 92


def read(path):
    return cv2.imdecode(np.fromfile(path, np.uint8), cv2.IMREAD_COLOR).astype(np.float32) / 255


def to_linear(c):
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def implied(film, nofade):
    bg = to_linear(np.array(BG_RGB, np.float32) / 255).mean()
    lf = np.log(np.maximum(to_linear(read(film)).mean(2), 1e-4) / bg)
    ln = np.log(np.maximum(to_linear(read(nofade)).mean(2), 1e-4) / bg)
    mask = (ln < DARK_THRESHOLD).astype(np.float32)
    for x0, x1, y0, y1 in C.UI_RECTS:
        mask[y0:y1, x0:x1] = 0
    # 最小二乘：f = 1 − Σ(lf·ln) / Σ(ln·ln)，分子分母各自低通，噪声小
    num = cv2.GaussianBlur(lf * ln * mask, (0, 0), BLUR_SIGMA)
    den = cv2.GaussianBlur(ln * ln * mask, (0, 0), BLUR_SIGMA)
    f = 1 - num / np.maximum(den, 1e-5)
    f[cv2.GaussianBlur(mask, (0, 0), BLUR_SIGMA) < MIN_COVER] = np.nan
    return f


def colormap(f):
    image = cv2.applyColorMap((np.clip(np.nan_to_num(f, nan=0.0), 0, 1) * 255).astype(np.uint8), cv2.COLORMAP_VIRIDIS)
    image[np.isnan(f)] = (60, 60, 60)
    for level in CONTOURS:
        edge = cv2.morphologyEx((np.nan_to_num(f, nan=-1) > level).astype(np.uint8), cv2.MORPH_GRADIENT, np.ones((3, 3), np.uint8))
        image[edge > 0] = (0, 0, 255) if abs(level - 0.5) < 1e-6 else (255, 255, 255)
    return image


def main():
    args = sys.argv[1:]
    npy = None
    if '--npy' in args:
        i = args.index('--npy')
        npy = args[i + 1]
        del args[i:i + 2]
    rows = []
    for film, nofade in zip(args[1::2], args[2::2]):
        f = implied(film, nofade)
        if npy:
            np.save(os.path.join(npy, 'f_' + os.path.splitext(os.path.basename(film))[0] + '.npy'), f)
        left = cv2.resize((read(film) * 255).astype(np.uint8), PANEL, interpolation=cv2.INTER_AREA)
        rows.append(np.hstack((left, cv2.resize(colormap(f), PANEL, interpolation=cv2.INTER_AREA))))
    ok, buf = cv2.imencode('.jpg', np.vstack(rows), [cv2.IMWRITE_JPEG_QUALITY, JPEG_QUALITY])
    open(args[0], 'wb').write(buf.tobytes())


main()
