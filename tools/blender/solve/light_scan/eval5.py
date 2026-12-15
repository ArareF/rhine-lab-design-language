# 第五轮 00:26 验收：全图差值、分格局部对比度和清晰度（掩掉 UI）、z_pull 等裁切。
# 用法：eval5.py 模型.png [输出前缀]。给了前缀就写 前缀_z_pull.jpg 等裁切（左原片右模型）
import os, sys
import cv2
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import probes3 as P

UI = [(0, 60, 360, 240), (940, 500, 1300, 560), (540, 585, 1920, 610), (1560, 930, 1880, 990), (870, 1010, 1050, 1065), (70, 460, 100, 560), (430, 460, 460, 560), (930, 460, 960, 580), (1290, 460, 1320, 580)]
CROPS = dict(z_pull=(480, 100, 1000, 460, 1.5), z_end=(500, 300, 1000, 800, 1.6), z_ll=(0, 560, 520, 1000, 1.5), z_mid=(1000, 500, 1500, 900, 1.6))
mp = sys.argv[1]
pre = sys.argv[2] if len(sys.argv) > 2 else None
o = P.rd(P.FR['26']).astype(np.float32)
m = P.rd(mp).astype(np.float32)
if m.shape != o.shape:
    m = cv2.resize(m, (o.shape[1], o.shape[0]), interpolation=cv2.INTER_CUBIC)
H, W = o.shape[:2]
M = np.ones((H, W), bool)
for (x0, y0, x1, y1) in UI:
    M[y0:y1, x0:x1] = False
L = lambda a: a.mean(axis=2)
# 全图差值：和 heat26.py 同一个定义（σ5 模糊，L<225 算阵列区）
ob, mb = cv2.GaussianBlur(o, (0, 0), 5), cv2.GaussianBlur(m, (0, 0), 5)
d = L(mb) - L(ob)
dw = (mb[..., 2] - mb[..., 0]) - (ob[..., 2] - ob[..., 0])
arr = (L(ob) < 225) & M
print('全图差（阵列区）L 中值 %.1f P5 %.1f P95 %.1f；R−B 中值 %.1f P5 %.1f P95 %.1f' % (np.median(d[arr]), np.percentile(d[arr], 5), np.percentile(d[arr], 95), np.median(dw[arr]), np.percentile(dw[arr], 5), np.percentile(dw[arr], 95)))
gw, gh = 8, 5
Lo, Lm = L(o), L(m)
hf = lambda a: cv2.GaussianBlur(a, (0, 0), 1.2) - cv2.GaussianBlur(a, (0, 0), 3.0)
ho, hm = hf(Lo), hf(Lm)
print('分格局部对比度 P95−P5：原片/模型（比值），掩掉 UI')
bad = 0
for j in range(gh):
    row = []
    for i in range(gw):
        y0, y1, x0, x1 = j * H // gh, (j + 1) * H // gh, i * W // gw, (i + 1) * W // gw
        mm = M[y0:y1, x0:x1]
        a, b = Lo[y0:y1, x0:x1][mm], Lm[y0:y1, x0:x1][mm]
        ca, cb = np.percentile(a, 95) - np.percentile(a, 5), np.percentile(b, 95) - np.percentile(b, 5)
        ra = cb / max(ca, 1)
        if ca > 8 and not .75 <= ra <= 1.3:
            bad += 1
        row.append('%3.0f/%3.0f(%.2f)' % (ca, cb, ra))
    print(' '.join(row))
print('超出 0.75–1.3 的格子数（原片对比度 >8 才算）：%d' % bad)
print('分格清晰度 DoG RMS 比 模型/原片')
for j in range(gh):
    row = []
    for i in range(gw):
        y0, y1, x0, x1 = j * H // gh, (j + 1) * H // gh, i * W // gw, (i + 1) * W // gw
        mm = M[y0:y1, x0:x1]
        row.append('%.2f' % (np.sqrt((hm[y0:y1, x0:x1][mm] ** 2).mean()) / max(np.sqrt((ho[y0:y1, x0:x1][mm] ** 2).mean()), 1e-3)))
    print(' '.join(row))
if pre:
    for n, (x0, y0, x1, y1, s) in CROPS.items():
        c = np.hstack([o[y0:y1, x0:x1], m[y0:y1, x0:x1]]).clip(0, 255).astype(np.uint8)
        c = cv2.resize(c, None, fx=s, fy=s, interpolation=cv2.INTER_CUBIC)
        ok, b = cv2.imencode('.jpg', c, [cv2.IMWRITE_JPEG_QUALITY, 90])
        open(pre + '_' + n + '.jpg', 'wb').write(b.tobytes())
