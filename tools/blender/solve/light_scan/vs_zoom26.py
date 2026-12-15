# 26s 放大对比：左原片右模型，裁 500,300–1000,800。用法：vs_zoom26.py 模型.png 输出.jpg
import os, sys
import cv2
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import probes3 as P

o = P.rd(P.FR['26'])
m = cv2.resize(P.rd(sys.argv[1]), (o.shape[1], o.shape[0]), interpolation=cv2.INTER_CUBIC)
s = np.hstack([o[300:800, 500:1000], m[300:800, 500:1000]]).clip(0, 255).astype(np.uint8)
s = cv2.resize(s, (1600, 800), interpolation=cv2.INTER_CUBIC)
ok, b = cv2.imencode('.jpg', s, [cv2.IMWRITE_JPEG_QUALITY, 90])
open(sys.argv[2], 'wb').write(b.tobytes())
