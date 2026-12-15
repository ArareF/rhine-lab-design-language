# 配方第七轮的量点：导光盒那几格（板面、顶面、端面、旁边的板面），都按 shots/0026.json 投到画面上取样，先对齐再量。
# 用法：recipe7_probe.py 图1.png [图2.png ...]。输出每个区域 RGB、R−B；板面、顶面按沿厚度或沿 y 的剖面打出来。
# 相机和排布只对 26.0s 的画面准。(1,0) 指抽出盒。
import json
import os
import sys
import numpy as np
import cv2

HERE = os.path.dirname(os.path.abspath(__file__))
SHOT_FILE = os.path.normpath(os.path.join(HERE, '..', '..', 'shots', '0026.json'))
BOX_W, BOX_H, BOX_T = 3000.0, 2000.0, 150.0
FRAME = (1920, 1080)

shot = json.load(open(SHOT_FILE, encoding='utf-8'))
K = np.array([[shot['f_px'], 0, shot['cx']], [0, shot['f_px'], shot['cy']], [0, 0, 1]], float)
rvec, tvec = np.array(shot['rvec'], float), np.array(shot['tvec'], float)
pulled = shot['pulled']
plates = {(p['r'], p['k']): p for p in shot['plates']}
plates[(1, 0)] = pulled


def project(points):
    q, _ = cv2.projectPoints(np.asarray(points, float).reshape(-1, 3), rvec, tvec, K, None)
    return q.reshape(-1, 2)


def sample(image, rk, x, y, h):
    # x, y, h 是盒面坐标（PC）的数组，返回对应像素的 RGB（线性插值）
    p = plates[rk]
    x, y, h = np.broadcast_arrays(np.asarray(x, float), np.asarray(y, float), np.asarray(h, float))
    q = project(np.stack([x.ravel() + p['dx'], y.ravel() + p['dy'], -h.ravel() + p['dz']], 1)).astype(np.float32)
    out = cv2.remap(image, q[:, 0].reshape(-1, 1), q[:, 1].reshape(-1, 1), cv2.INTER_LINEAR)
    return out.reshape(x.shape + (3,))[..., ::-1]


def region(image, rk, xr, yr, hr, n=24):
    xs, ys, hs = np.meshgrid(np.linspace(*xr, n), np.linspace(*yr, n), np.linspace(*hr, n), indexing='ij')
    return np.median(sample(image, rk, xs, ys, hs).reshape(-1, 3), axis=0)


def row(label, rgb):
    print('  %-34s %3.0f %3.0f %3.0f  R-B %3.0f' % (label, rgb[0], rgb[1], rgb[2], rgb[0] - rgb[2]))


def front_profile(image, rk, xr, ys):
    xs = np.linspace(*xr, 60)
    return [np.median(sample(image, rk, xs, np.full_like(xs, y), np.full_like(xs, BOX_T)), axis=0) for y in ys]


def top_profile(image, rk, xr, hs):
    xs = np.linspace(*xr, 60)
    return [np.median(sample(image, rk, xs, np.zeros_like(xs), np.full_like(xs, h)), axis=0) for h in hs]


def fmt(profile):
    return ' '.join('%3.0f/%2.0f' % (c.mean(), c[0] - c[2]) for c in profile)


for path in sys.argv[1:]:
    image = cv2.imdecode(np.fromfile(path, np.uint8), cv2.IMREAD_COLOR).astype(np.float32)
    print(os.path.basename(path))
    print(' 导光盒 (2,0) x 1000–2600，亮度/R−B')
    print('  顶面 h=150…0 :', fmt(top_profile(image, (2, 0), (1000, 2600), np.arange(145, -1, -29))))
    print('  板面 y=4…100 :', fmt(front_profile(image, (2, 0), (1000, 2600), np.arange(4, 101, 16))))
    print(' 旁边的盒子 x 1000–2600，板面 y=20,60,100,140,180（亮度/R−B）')
    for rk in ((2, 1), (2, 2), (2, -1)):
        print('  %-14s' % str(rk), fmt(front_profile(image, rk, (1000, 2600), np.arange(20, 181, 40))))
    print(' 量点')
    row('(2,0) 板面 x 600–1000', region(image, (2, 0), (600, 1000), (20, 90), (150, 150)))
    row('(2,0) 板面 x 1500–1900', region(image, (2, 0), (1500, 1900), (20, 90), (150, 150)))
    row('(2,0) 板面 x 2300–2700', region(image, (2, 0), (2300, 2700), (20, 90), (150, 150)))
    row('(2,0) 近端面 y 60–160', region(image, (2, 0), (0, 0), (60, 160), (20, 130)))
    row('(0,0) 板面 x 1000–2000', region(image, (0, 0), (1000, 2000), (20, 90), (150, 150)))
    row('(0,0) 顶面 x 1000–2000', region(image, (0, 0), (1000, 2000), (0, 0), (40, 110)))
    row('(0,1) 板面 x 1000–2000', region(image, (0, 1), (1000, 2000), (20, 100), (150, 150)))
    row('(0,-1) 顶面 x 1000–2000', region(image, (0, -1), (1000, 2000), (0, 0), (40, 110)))
    print(' 抽出盒（不淡出）')
    row('近端面 y 150–300', region(image, (1, 0), (0, 0), (150, 300), (30, 120)))
    row('近端面 y 400–500', region(image, (1, 0), (0, 0), (400, 500), (30, 120)))
    row('近端面 y 620–720（在阵列里）', region(image, (1, 0), (0, 0), (620, 720), (30, 120)))
    row('板面 x 40–120, y 400–560', region(image, (1, 0), (40, 120), (400, 560), (150, 150)))
    row('板面 x 40–120, y 620–760（在阵列里）', region(image, (1, 0), (40, 120), (620, 760), (150, 150)))
    row('板面 x 1000–1400, y 60–140', region(image, (1, 0), (1000, 1400), (60, 140), (150, 150)))
    row('板面 x 1400–2000, y 300–420', region(image, (1, 0), (1400, 2000), (300, 420), (150, 150)))
