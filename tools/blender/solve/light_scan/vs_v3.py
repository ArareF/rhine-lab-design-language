# 验收对比图：原片和模型同尺度左右并排，宽度不超过 1600。用法：vs_v3.py 帧 模型.png 输出.jpg
import os, sys
import cv2
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import probes3 as P

k, mp, out = sys.argv[1:4]
o = P.rd(P.FR[k])
m = cv2.resize(P.rd(mp), (o.shape[1], o.shape[0]), interpolation=cv2.INTER_CUBIC)
if k == '26':
    x0, y0, x1, y1 = 0, 0, 1920, 1080
else:
    pts = np.array([P.proj(k, (x, y, h)) for x in (0, 3000) for y in (0, 2000) for h in (0, 150)])
    x0, y0 = np.maximum(pts.min(axis=0).astype(int) - 40, 0)
    x1, y1 = np.minimum(pts.max(axis=0).astype(int) + 40, (1920, 1080))
s = np.hstack([o[y0:y1, x0:x1], m[y0:y1, x0:x1]]).clip(0, 255).astype(np.uint8)
if s.shape[1] > 1600:
    s = cv2.resize(s, (1600, int(s.shape[0] * 1600 / s.shape[1])), interpolation=cv2.INTER_AREA)
ok, b = cv2.imencode('.jpg', s, [cv2.IMWRITE_JPEG_QUALITY, 90])
open(out, 'wb').write(b.tobytes())
print(out, s.shape)
