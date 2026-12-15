# 卷盘剪影的边缘软度：校正到盒面后取径向剖面，量孔边和外缘从 10% 到 90% 的宽度（PC）。
# 用法：reel_blur.py 帧 模型.png [...]。第一行是原片。原片 28s 还带景深和压缩，比较时要留余量。
import os, sys
os.environ['OPENCV_IO_ENABLE_OPENEXR'] = '1'
import cv2
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import probes3 as P

Z = 1.0
DARK = 175


def rect(k, im):
    src = np.float32([P.proj(k, (x, y, 150)) for x, y in ((0, 0), (3000, 0), (3000, 2000), (0, 2000))])
    dst = np.float32([[0, 0], [3000, 0], [3000, 2000], [0, 2000]])
    return cv2.warpPerspective(im, cv2.getPerspectiveTransform(src, dst), (3000, 2000), flags=cv2.INTER_LINEAR)


def profile(g, valid, c, rs):
    ang = np.radians(np.arange(0, 360, 3))
    prof = []
    for r in rs:
        xs = (c[0] + r * np.cos(ang)).astype(int)
        ys = (c[1] + r * np.sin(ang)).astype(int)
        ok = (xs >= 0) & (xs < 3000) & (ys >= 0) & (ys < 2000)
        v = g[ys[ok], xs[ok]][valid[ys[ok], xs[ok]] > 0]
        prof.append(np.median(v) if len(v) else np.nan)
    return np.array(prof)


def best_center(g, valid, c0, r0, r1):
    rs = np.arange(r0, r1, 6.0)
    best = (-1, c0)
    for dx in range(-60, 61, 10):
        for dy in range(-60, 61, 10):
            p = profile(g, valid, (c0[0] + dx, c0[1] + dy), rs)
            s = np.nanmax(np.abs(np.gradient(p)))
            if s > best[0]:
                best = (s, (c0[0] + dx, c0[1] + dy))
    return best[1]


def width(p, rs, a, b):
    # a、b 是半径窗口：在窗口里找 10%–90% 过渡宽度
    m = (rs >= a) & (rs <= b)
    q = p[m]
    r = rs[m]
    lo, hi = np.nanmin(q), np.nanmax(q)
    if hi - lo < 1:
        return np.nan, hi - lo
    t10, t90 = lo + 0.1 * (hi - lo), lo + 0.9 * (hi - lo)
    i10 = np.argmax(q <= t10) if q[0] > q[-1] else np.argmax(q >= t10)
    i90 = np.argmax(q <= t90) if q[0] > q[-1] else np.argmax(q >= t90)
    return abs(r[i90] - r[i10]), hi - lo


def run(k, paths):
    o = P.rd(P.FR[k]).mean(axis=2).astype(np.float32)
    v0 = cv2.erode((rect(k, o) > DARK).astype(np.uint8), np.ones((15, 15), np.uint8))
    ims = [('原片', rect(k, o), v0)]
    for p in paths:
        m = P.rd(p).mean(axis=2).astype(np.float32)
        m = cv2.resize(m, (o.shape[1], o.shape[0]), interpolation=cv2.INTER_CUBIC)
        ims.append((os.path.basename(p), rect(k, m), np.ones_like(v0)))
    for n, g, v in ims:
        g = cv2.GaussianBlur(g, (0, 0), 3)
        out = []
        for nm, c0, a, b, c, d in (('大盘', (1110, 950), 200, 340, 480, 640), ('小盘', (2030, 620), 90, 220, 280, 420)):
            ce = best_center(g, v, c0, a, b)
            rs = np.arange(40, d + 60, 4.0)
            pr = profile(g, v, ce, rs)
            w1, a1 = width(pr, rs, a, b)
            w2, a2 = width(pr, rs, c, d)
            out.append('%s 心(%d,%d) 孔边 %3.0fPC/%2.0f级 外缘 %3.0fPC/%2.0f级' % (nm, ce[0], ce[1], w1, a1, w2, a2))
        print(k, '%-16s' % n[:16], ' | '.join(out), flush=True)


if __name__ == '__main__':
    run(sys.argv[1], sys.argv[2:])
