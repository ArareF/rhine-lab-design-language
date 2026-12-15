# 正视 35s 校正图 vs Box 清晰态：同尺度分块对比，打印亮度
import cv2, numpy as np, os
SP = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def rd(p):
    return cv2.imdecode(np.fromfile(p, dtype=np.uint8), cv2.IMREAD_COLOR)


def wr(p, im, q=90):
    ok, b = cv2.imencode('.jpg', im, [cv2.IMWRITE_JPEG_QUALITY, q])
    open(p, 'wb').write(b.tobytes())


ref = rd(SP + '/out/rect_base35.png')
cy = rd(SP + '/out/front_c1.png')
PAD, PW, PH = 100, 2522, 1681
Sx, Sy = PW / 3000.0, PH / 2000.0
A = np.float32([[Sx, 0, PAD], [0, Sy * 1995.0 / 2000.0, PAD + 5 * Sy]])
c2 = cv2.warpAffine(cy, A, (ref.shape[1], ref.shape[0]), flags=cv2.INTER_AREA, borderValue=(255, 255, 255))
print('plate orig', np.median(ref[PAD + 300:PAD + 1400, PAD + 1700:PAD + 2300].reshape(-1, 3), axis=0)[::-1], 'model', np.median(c2[PAD + 300:PAD + 1400, PAD + 1700:PAD + 2300].reshape(-1, 3), axis=0)[::-1])


def crop(im, x0, y0, x1, y1, z):
    X0, Y0, X1, Y1 = int(PAD + x0 * Sx), int(PAD + y0 * Sy), int(PAD + x1 * Sx), int(PAD + y1 * Sy)
    return cv2.resize(im[Y0:Y1, X0:X1], None, fx=z, fy=z, interpolation=cv2.INTER_CUBIC)


def pair(name, box, z, vert=False):
    a = crop(ref, *box, z)
    b = crop(c2, *box, z)
    s = np.vstack([a, np.full((6, a.shape[1], 3), 40, np.uint8), b]) if vert else np.hstack([a, np.full((a.shape[0], 6, 3), 40, np.uint8), b])
    wr(SP + '/lt/z_%s.jpg' % name, s)


pair('corners', (0, 0, 620, 470), 1.2)
pair('screw', (2740, 0, 3010, 240), 2.2)
pair('boss', (1950, 1560, 2800, 1960), 1.0, vert=True)
pair('letter', (20, 700, 300, 1830), 0.7)
pair('reels', (650, 300, 2560, 1620), 0.5)
# 线的剖面（盒面竖直穿过几条水平线）：x 固定，y 变化
gr = cv2.GaussianBlur(ref.mean(axis=2).astype(np.float32), (0, 0), 0.8)
gm = cv2.GaussianBlur(c2.mean(axis=2).astype(np.float32), (0, 0), 0.8)
for name, x, y0, y1 in (('rim_top', 1400, 0, 40), ('path_a', 1400, 105, 140), ('panel', 1400, 170, 205)):
    X = int(PAD + x * Sx)
    ys = np.arange(y0, y1, 3.0)
    Y = (PAD + ys * Sy).astype(int)
    print(name, 'y ', ' '.join('%4d' % v for v in ys))
    print(name, 'o ', ' '.join('%4d' % gr[v, X - 15:X + 15].mean() for v in Y))
    print(name, 'm ', ' '.join('%4d' % gm[v, X - 15:X + 15].mean() for v in Y))
