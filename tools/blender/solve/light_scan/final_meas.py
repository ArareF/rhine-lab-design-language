# 最后几项测量：橙色、磨砂态刻线对比度
import os, cv2, numpy as np
SP = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PAD, PW, PH = 100, 2522, 1681
Sx, Sy = PW / 3000.0, PH / 2000.0
ref = cv2.imread(SP + '/out/rect_base35.png')
A = np.float32([[Sx, 0, PAD], [0, Sy * 1995.0 / 2000.0, PAD + 5 * Sy]])


def canvas(img):
    return cv2.warpAffine(img, A, (ref.shape[1], ref.shape[0]), flags=cv2.INTER_AREA, borderValue=(255, 255, 255))


m1 = canvas(cv2.imread(SP + '/out/front_cy.png'))
m0 = canvas(cv2.imread(SP + '/out/front_c0.png'))


def sample(im, cx, cy, r0, r1, a0, a1):
    rr = np.linspace(r0, r1, int(r1 - r0))
    aa = np.radians(np.linspace(a0, a1, max(4, int((a1 - a0) * 4))))
    R, An = np.meshgrid(rr, aa, indexing='ij')
    X = (PAD + (cx + R * np.cos(An)) * Sx).astype(np.float32)
    Y = (PAD + (cy - R * np.sin(An)) * Sy).astype(np.float32)
    return np.median(cv2.remap(im, X, Y, cv2.INTER_LINEAR).reshape(-1, 3), axis=0)[::-1]


for name, args in (('big inner arc', (1248, 1006, 315, 340, 125, 205)), ('big outer arc', (1245, 1010, 530, 548, 255, 335)), ('small ring', (2188, 668, 150, 185, 0, 360))):
    print('%-14s orig %s model %s' % (name, sample(ref, *args).astype(int).tolist(), sample(m1, *args).astype(int).tolist()))
gr = cv2.GaussianBlur(ref.mean(axis=2).astype(np.float32), (0, 0), 0.8)
g1 = cv2.GaussianBlur(m1.mean(axis=2).astype(np.float32), (0, 0), 0.8)
g0 = cv2.GaussianBlur(m0.mean(axis=2).astype(np.float32), (0, 0), 0.8)
for name, x, y0, y1 in (('panel_top', 1400, 165, 205), ('path_a', 900, 110, 135), ('rim_top', 1400, 8, 40)):
    X = int(PAD + x * Sx)
    ys = np.arange(y0, y1, 3.0)
    Y = (PAD + ys * Sy).astype(int)
    a = [gr[v, X - 15:X + 15].mean() for v in Y]
    b = [g1[v, X - 15:X + 15].mean() for v in Y]
    c = [g0[v, X - 15:X + 15].mean() for v in Y]
    print('%-10s depth(max-min)  orig35 %.0f  clear %.0f  frost %.0f' % (name, max(a) - min(a), max(b) - min(b), max(c) - min(c)))
# 整块盒面的高频能量（磨砂态）：盒面空白区去掉低频后的标准差
for nm, g in (('clear', g1), ('frost', g0)):
    box = g[PAD + 60:PAD + 200, PAD + 900:PAD + 2300]
    hp = box - cv2.GaussianBlur(box, (0, 0), 12)
    print(nm, 'top band high-pass std %.2f' % hp.std())
