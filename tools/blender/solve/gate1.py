# 门 1：Box 场景清晰态正交渲染 vs 35.0s 校正参考。输出叠图、并排，打印线位误差。
# 依赖 out/rect_base35.png、out/rect_b35_clahe.png、out/front_wb.png、out/front_cy.png
# 注意：线位误差在 ±WIN PC 的法向剖面里找暗谷，窗口本身就是误差上限，P90 接近 WIN 时不能当强证据，要配合叠图看。
import os, sys
SP = os.path.dirname(os.path.abspath(__file__))
PROJ = '.'
sys.path.insert(0, PROJ + '/tools/blender')
import numpy as np, cv2
import cassette_layout as L

PAD, PW, PH = 100, 2522, 1681
Sx, Sy = PW / 3000.0, PH / 2000.0
WIN = 12
out_dir = PROJ + '/captures/cassette/'


def imw(p, im, q=90):
    ok, buf = cv2.imencode('.jpg', im, [cv2.IMWRITE_JPEG_QUALITY, q])
    open(p, 'wb').write(buf.tobytes())


ref = cv2.imread(SP + '/out/rect_base35.png')
refC = cv2.imread(SP + '/out/rect_b35_clahe.png')
wb = cv2.imread(SP + '/out/front_wb.png')
cy = cv2.imread(SP + '/out/front_cy.png')


def to_canvas(img):
    # 渲染图（真实 y）→ 校正画布（校正读数 y）：y_rect = y_true*1995/2000+5
    A = np.float32([[Sx, 0, PAD], [0, Sy * 1995.0 / 2000.0, PAD + 5 * Sy]])
    return cv2.warpAffine(img, A, (ref.shape[1], ref.shape[0]), flags=cv2.INTER_AREA, borderValue=(255, 255, 255))


w2 = to_canvas(wb)
c2 = to_canvas(cy)
e = cv2.Canny(cv2.cvtColor(w2, cv2.COLOR_BGR2GRAY), 30, 90)
ov = refC.copy()
ov[e > 0] = (0, 200, 0)
imw(out_dir + 'front_overlay.jpg', cv2.resize(ov, None, fx=0.75, fy=0.75, interpolation=cv2.INTER_AREA))
vs = np.hstack([ref, c2])
imw(out_dir + 'front_vs.jpg', cv2.resize(vs, None, fx=0.5, fy=0.5, interpolation=cv2.INTER_AREA))
imw(out_dir + 'v2_front_vs.jpg', cv2.resize(vs, None, fx=0.75, fy=0.75, interpolation=cv2.INTER_AREA))

clahe_g = cv2.createCLAHE(4.0, (14, 14)).apply(cv2.cvtColor(ref, cv2.COLOR_BGR2GRAY)).astype(np.float32)
clahe_g = cv2.GaussianBlur(clahe_g, (0, 0), 1.5)


def c(x, y):
    return PAD + x * Sx, PAD + y * Sy


def sample(path, step=40):
    pts = []
    for a, b in zip(path[:-1], path[1:]):
        a = np.array(a, float)
        b = np.array(b, float)
        d = b - a
        n = np.linalg.norm(d)
        if n < 30:
            continue
        t = d / n
        nn = np.array([-t[1], t[0]])
        for s in np.arange(15, n - 15, step):
            pts.append((a + t * s, nn))
    return pts


def meas(path, name):
    res = []
    for p, nn in sample(path):
        ds = np.arange(-WIN, WIN + 1, 1.0)
        prof = []
        for d in ds:
            x, y = c(*(p + nn * d))
            if 0 <= int(y) < clahe_g.shape[0] - 1 and 0 <= int(x) < clahe_g.shape[1] - 1:
                prof.append(clahe_g[int(round(y)), int(round(x))])
            else:
                prof.append(np.nan)
        prof = np.array(prof)
        if np.isnan(prof).any():
            continue
        base = cv2.GaussianBlur(prof.reshape(-1, 1).astype(np.float32), (0, 0), 8).ravel()
        v = prof - base
        i = int(np.argmin(v))
        if v[i] < -3:
            res.append(ds[i])
    r = np.abs(np.array(res)) if res else np.array([np.nan])
    print('%-14s n=%3d  median|d|=%5.1f  p90=%5.1f  mean d=%5.1f' % (name, len(res), np.nanmedian(r), np.nanpercentile(r, 90), np.nanmean(res) if res else np.nan))
    return r


allr = []
for name, path in [('PATH_A', L.PATH_A), ('PANEL_OUTER', L.PANEL_OUTER + [L.PANEL_OUTER[0]]), ('PANEL_INNER', L.PANEL_INNER + [L.PANEL_INNER[0]]), ('THIN_LINE', L.THIN_LINE)]:
    allr.append(meas(path, name))
a = np.concatenate(allr)
print('ALL median', np.nanmedian(a), 'p90', np.nanpercentile(a, 90))
g = c2[PAD + 300:PAD + 1400, PAD + 1700:PAD + 2300]
print('plate orig', np.median(ref[PAD + 300:PAD + 1400, PAD + 1700:PAD + 2300].reshape(-1, 3), axis=0)[::-1], 'model', np.median(g.reshape(-1, 3), axis=0)[::-1])
