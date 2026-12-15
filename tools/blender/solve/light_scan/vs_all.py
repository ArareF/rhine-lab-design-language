# 验收对比图：左原片右模型。vs_all.py 渲染目录 帧目录 输出前缀（渲染目录里要有 shot26.png、h28.png、h31.png、h35.png）
import json, os, sys
import numpy as np, cv2
rdir, fdir, pre = sys.argv[1:4]
HERE = os.path.dirname(os.path.abspath(__file__))
H = json.load(open(os.path.join(HERE, '..', '..', 'shots', 'holdout.json'), encoding='utf-8'))
PV = os.path.join(HERE, '..', '..', '..', '..', 'reference', 'frames')
def rd(p): return cv2.imdecode(np.fromfile(p, dtype=np.uint8), cv2.IMREAD_COLOR)
def wr(p, im, q=90):
    ok, b = cv2.imencode('.jpg', im, [cv2.IMWRITE_JPEG_QUALITY, q]); open(p, 'wb').write(b.tobytes())
def proj(k, P):
    h = H[k]; f = h['f_px']; K = np.array([[f, 0, 960], [0, f, 540], [0, 0, 1]], float)
    q, _ = cv2.projectPoints(np.array([[P[0], P[1], -P[2]]], float), np.array(h['rvec'], float), np.array(h['tvec'], float), K, None)
    return q[0, 0]
o26, m26 = rd(os.path.join(fdir, 't26.jpg')), cv2.resize(rd(os.path.join(rdir, 'shot26.png')), (1920, 1080), interpolation=cv2.INTER_CUBIC)
wr(pre + '26_vs.jpg', np.vstack([cv2.resize(i, (1280, 720), interpolation=cv2.INTER_AREA) for i in (o26, m26)]))
x0, y0, x1, y1, z = 500, 300, 1000, 800, 1.6
wr(pre + '26_zoom.jpg', np.hstack([cv2.resize(i[y0:y1, x0:x1], None, fx=z, fy=z, interpolation=cv2.INTER_CUBIC) for i in (o26, m26)]))
x0, y0, x1, y1, z = 0, 560, 520, 1000, 1.5
wr(pre + '26_zoom_ll.jpg', np.hstack([cv2.resize(i[y0:y1, x0:x1], None, fx=z, fy=z, interpolation=cv2.INTER_CUBIC) for i in (o26, m26)]))
x0, y0, x1, y1, z = 480, 100, 1000, 460, 1.5
wr(pre + '26_zoom_pull.jpg', np.hstack([cv2.resize(i[y0:y1, x0:x1], None, fx=z, fy=z, interpolation=cv2.INTER_CUBIC) for i in (o26, m26)]))
FR = {'28': os.path.join(fdir, 't28.jpg'), '31': os.path.join(PV, 'pv_0031.png'), '35': os.path.join(fdir, 'f35.jpg')}
C = [(0, 0, 0), (3000, 0, 0), (3000, 2000, 0), (0, 2000, 0), (0, 0, 150), (3000, 0, 150), (3000, 2000, 150), (0, 2000, 150)]
for k, fp in FR.items():
    o = rd(fp); m = cv2.resize(rd(os.path.join(rdir, 'h%s.png' % k)), (1920, 1080), interpolation=cv2.INTER_CUBIC)
    uv = np.array([proj(k, p) for p in C])
    a, b = uv.min(axis=0) - 30, uv.max(axis=0) + 30
    x0, y0, x1, y1 = int(max(a[0], 0)), int(max(a[1], 0)), int(min(b[0], 1920)), int(min(b[1], 1080))
    wr(pre + k + '_vs.jpg', np.hstack([o[y0:y1, x0:x1], m[y0:y1, x0:x1]]))
print('wrote', pre)
