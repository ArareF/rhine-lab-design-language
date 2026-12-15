# 端面、顶面沿厚度方向的亮度剖面：看透过端面能不能看到腔壁，能的话独立校验腔体高度。
# 用法：end_profile.py 帧 [模型.png ...]
import os, sys
os.environ['OPENCV_IO_ENABLE_OPENEXR'] = '1'
import cv2
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import probes3 as P


def samp(im, u, v):
    return cv2.remap(im, np.float32([[u]]), np.float32([[v]]), cv2.INTER_LINEAR)[0, 0]


def profile(im, k, face):
    out = []
    hs = np.arange(0, 151, 5.0)
    for h in hs:
        vals = []
        if face == 'end':
            for y in np.arange(600, 1400, 20.0):
                u, v = P.proj(k, (0, y, h))
                vals.append(samp(im, u, v))
        else:
            for x in np.arange(900, 2100, 20.0):
                u, v = P.proj(k, (x, 0, h))
                vals.append(samp(im, u, v))
        out.append(np.median(vals))
    return hs, np.array(out)


def main():
    k = sys.argv[1]
    o = P.rd(P.FR[k]).mean(axis=2).astype(np.float32)
    ims = [('原片', o)]
    for p in sys.argv[2:]:
        m = P.rd(p).mean(axis=2).astype(np.float32)
        if m.shape != o.shape:
            m = cv2.resize(m, (o.shape[1], o.shape[0]), interpolation=cv2.INTER_CUBIC)
        ims.append((os.path.basename(p), m))
    for face in ('end', 'top'):
        print(k, face, 'h:', ' '.join('%4d' % h for h in np.arange(0, 151, 10)))
        for n, im in ims:
            hs, pr = profile(im, k, face)
            print('  %-16s' % n[:16], ' '.join('%4.0f' % pr[i] for i in range(0, len(hs), 2)))


if __name__ == '__main__':
    main()
