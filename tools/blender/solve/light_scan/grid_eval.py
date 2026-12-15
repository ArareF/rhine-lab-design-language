# 分格比较：全图亮度差、冷暖差、局部对比度比（我们 / 参考），遮掉原片的 UI 文字。
# 实时版本的颜色常常是按原片显示值反推的，量点会自动过关，这个脚本和差值图才看得出分布不对。
# 用法：grid_eval.py 截图.png [参考图，默认 reference/frames/pv_0026.png] [--diff 差值图.jpg] [--ui "x0,x1,y0,y1 x0,x1,y0,y1"，默认 26.0 的 UI]
import sys
import numpy as np
import cv2

UI_RECTS = [(40, 345, 105, 235), (950, 1300, 495, 555), (70, 100, 465, 585), (430, 455, 560, 580), (935, 960, 465, 585),
            (1295, 1320, 465, 585), (940, 1920, 592, 608), (880, 1050, 1015, 1060), (1570, 1880, 945, 975)]
GRID = (8, 6)
HIGHPASS_SIGMA = 12
MIN_STD = 0.3
DIFF_GAIN = 3


def read(path):
    return cv2.imdecode(np.fromfile(path, np.uint8), cv2.IMREAD_COLOR).astype(np.float32)


args = sys.argv[1:]
diff_path = None
if '--diff' in args:
    i = args.index('--diff')
    diff_path = args[i + 1]
    del args[i:i + 2]
if '--ui' in args:
    i = args.index('--ui')
    UI_RECTS = [tuple(int(v) for v in item.split(',')) for item in args[i + 1].split()]
    del args[i:i + 2]
ours = read(args[0])
ref = read(args[1] if len(args) > 1 else 'reference/frames/pv_0026.png')
if ref.shape != ours.shape:
    ref = cv2.resize(ref, (ours.shape[1], ours.shape[0]), interpolation=cv2.INTER_AREA)
mask = np.ones(ref.shape[:2], bool)
for x0, x1, y0, y1 in UI_RECTS:
    mask[y0:y1, x0:x1] = False
L_ref, L_ours = ref.mean(axis=2), ours.mean(axis=2)
# OpenCV 是 BGR
warm_ref, warm_ours = ref[..., 2] - ref[..., 0], ours[..., 2] - ours[..., 0]
d = L_ours - L_ref
print('全图 dL 均值 %.2f |dL| 均值 %.2f P5 %.1f P95 %.1f | R-B 差均值 %.2f' % (
    d[mask].mean(), np.abs(d[mask]).mean(), np.percentile(d[mask], 5), np.percentile(d[mask], 95), (warm_ours - warm_ref)[mask].mean()))
high_ref = L_ref - cv2.GaussianBlur(L_ref, (0, 0), HIGHPASS_SIGMA)
high_ours = L_ours - cv2.GaussianBlur(L_ours, (0, 0), HIGHPASS_SIGMA)
gx, gy = GRID
H, W = L_ref.shape
cells = [[(j * H // gy, (j + 1) * H // gy, i * W // gx, (i + 1) * W // gx) for i in range(gx)] for j in range(gy)]
print('每格 dL 均值 / 对比度比（高通标准差，我们 / 参考）')
for row in cells:
    out = []
    for y0, y1, x0, x1 in row:
        m = mask[y0:y1, x0:x1]
        out.append('%+4.0f/%.2f' % (d[y0:y1, x0:x1][m].mean(), high_ours[y0:y1, x0:x1][m].std() / max(high_ref[y0:y1, x0:x1][m].std(), MIN_STD)))
    print(' '.join(out))
print('每格 R-B 差 / 参考的 R-B')
for row in cells:
    out = []
    for y0, y1, x0, x1 in row:
        m = mask[y0:y1, x0:x1]
        out.append('%+4.0f/%3.0f' % ((warm_ours - warm_ref)[y0:y1, x0:x1][m].mean(), warm_ref[y0:y1, x0:x1][m].mean()))
    print(' '.join(out))
if diff_path:
    vis = np.clip(128 + d * DIFF_GAIN, 0, 255).astype(np.uint8)
    ok, buf = cv2.imencode('.jpg', cv2.resize(vis, (960, 540), interpolation=cv2.INTER_AREA), [cv2.IMWRITE_JPEG_QUALITY, 85])
    open(diff_path, 'wb').write(buf.tobytes())
