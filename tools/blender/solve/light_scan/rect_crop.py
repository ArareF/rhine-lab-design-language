# 校正到盒面的放大裁切：原片 | 模型。hatch2.py 输出.jpg x0,y0,x1,y1（PC） 帧:图 ...（没图只出原片）
import sys, numpy as np, cv2
sys.path.insert(0, './tools/blender/solve/light_scan')
import probes3 as P
out = sys.argv[1]
x0, y0, x1, y1 = [float(v) for v in sys.argv[2].split(',')]
Z = 0.8  # 每 PC 的像素
W, H = int((x1 - x0) * Z), int((y1 - y0) * Z)
stretch = len(sys.argv) > 3 and sys.argv[3].startswith('s=')
args = sys.argv[4:] if stretch else sys.argv[3:]
lo, hi = (float(v) for v in sys.argv[3][2:].split(',')) if stretch else (0, 255)
rows = []
for a in args:
    k, _, mp = a.partition(':')
    src = np.float32([P.proj(k, (x, y, 150)) for x, y in ((x0, y0), (x1, y0), (x1, y1), (x0, y1))])
    dst = np.float32([[0, 0], [W, 0], [W, H], [0, H]])
    M = cv2.getPerspectiveTransform(src, dst)
    o = P.rd(P.FR[k]).astype(np.float32)
    a_ = cv2.warpPerspective(o, M, (W, H), flags=cv2.INTER_CUBIC)
    cols = [a_]
    if mp:
        m = cv2.resize(P.rd(mp).astype(np.float32), (o.shape[1], o.shape[0]), interpolation=cv2.INTER_CUBIC)
        cols.append(cv2.warpPerspective(m, M, (W, H), flags=cv2.INTER_CUBIC))
    st = lambda c: np.clip((c - lo) / (hi - lo) * 255, 0, 255)
    rows.append(np.hstack([st(c) for c in cols]))
    # 中间一行的条纹对比
    ro = a_[H // 3:H // 2].mean(axis=(0, 2))
    print(k, '原片 中段 min %.0f max %.0f' % (ro.min(), ro.max()), ('模型 min %.0f max %.0f' % (cols[1][H // 3:H // 2].mean(axis=(0, 2)).min(), cols[1][H // 3:H // 2].mean(axis=(0, 2)).max())) if mp else '')
ws = max(r.shape[1] for r in rows)
s = np.vstack([np.pad(r, ((0, 4), (0, ws - r.shape[1]), (0, 0))) for r in rows]).astype(np.uint8)
ok, b = cv2.imencode('.jpg', s, [cv2.IMWRITE_JPEG_QUALITY, 92])
open(out, 'wb').write(b.tobytes())
print(s.shape)
