# 门 2、门 3 的对比图。依赖 seq/a_011.jpg（26.0s）、seq2/h{27,28,31,33,35}.png、out/final_0026.png、out/wb_0026.png、out/hold*.png、out/holdw*.png
# 用法：gate23.py shot|hold
import os, sys
SP = os.path.dirname(os.path.abspath(__file__))
PROJ = '.'
import numpy as np, cv2
from enh import clahe

out_dir = PROJ + '/captures/cassette/'


def imw(p, im, q=90):
    ok, buf = cv2.imencode('.jpg', im, [cv2.IMWRITE_JPEG_QUALITY, q])
    open(p, 'wb').write(buf.tobytes())


def edges(a):
    return cv2.Canny(cv2.cvtColor(a, cv2.COLOR_BGR2GRAY), 40, 120)


def label(im, t, color=(0, 0, 255)):
    cv2.putText(im, t, (8, 20), cv2.FONT_HERSHEY_SIMPLEX, 0.55, color, 1, cv2.LINE_AA)
    return im


def crop_pair(o, m, x0, y0, x1, y1, t, W=960):
    z = W / (x1 - x0)
    a = cv2.resize(o[y0:y1, x0:x1], None, fx=z, fy=z, interpolation=cv2.INTER_CUBIC if z > 1 else cv2.INTER_AREA)
    b = cv2.resize(m[y0:y1, x0:x1], None, fx=z, fy=z, interpolation=cv2.INTER_CUBIC if z > 1 else cv2.INTER_AREA)
    return np.hstack([label(a, 'original ' + t), label(b, 'model')])


what = sys.argv[1]
if what == 'shot':
    o = cv2.imread(SP + '/seq/a_011.jpg')
    m = cv2.imread(SP + '/out/final_0026.png')
    w = cv2.imread(SP + '/out/wb_0026.png')
    ov = clahe(o, clip=2.0, grid=8)
    ov[edges(w) > 0] = (0, 220, 0)
    imw(out_dir + 'shot_0026_overlay.jpg', ov)
    rows = [crop_pair(o, m, 0, 0, 1920, 1080, '26.0s full')]
    for x0, y0, x1, y1, t in [(490, 270, 700, 500, '26.0s pulled corner'), (975, 560, 1245, 800, '26.0s array ends / block'), (1180, 330, 1480, 520, '26.0s screw ends')]:
        rows.append(crop_pair(o, m, x0, y0, x1, y1, t))
    # 27s、28s：单独放置（Box 场景），原片这时盒子还在阵列里，所以只比盒子本身
    for t, (x0, y0, x1, y1) in {'27': (430, 50, 960, 700), '28': (370, 110, 960, 930)}.items():
        ot = cv2.imread(SP + '/seq2/h%s.png' % t)
        mt = cv2.imread(SP + '/out/hold%s.png' % t)
        rows.append(crop_pair(ot, mt, x0, y0, x1, y1, t + 's (model: Box scene)'))
    imw(out_dir + 'v2_shot26_vs.jpg', np.vstack(rows), 88)
    imw(out_dir + 'shot_0026_vs.jpg', np.vstack(rows[:4]), 88)
if what == 'hold':
    rows = []
    crops = {'27': (430, 50, 960, 860), '28': (370, 110, 960, 930), '31': (370, 170, 960, 980), '33': (600, 210, 1530, 930), '35': (420, 320, 1470, 1030)}
    W = 640
    for t, (x0, y0, x1, y1) in crops.items():
        o = cv2.imread(SP + '/seq2/h%s.png' % t)
        m = cv2.imread(SP + '/out/hold%s.png' % t)
        w = cv2.imread(SP + '/out/holdw%s.png' % t)
        ov = clahe(o, clip=2.0, grid=8)
        ov[edges(w) > 0] = (0, 220, 0)
        z = W / (x1 - x0)

        def f(im):
            return cv2.resize(im[y0:y1, x0:x1], None, fx=z, fy=z, interpolation=cv2.INTER_AREA)
        rows.append(np.hstack([label(f(o), 'original %ss' % t), label(f(m), 'model'), label(f(ov), 'model edges on original', (0, 120, 0))]))
    imw(out_dir + 'v2_holdout_vs.jpg', np.vstack(rows), 88)
    imw(out_dir + 'holdout_vs.jpg', np.vstack(rows), 88)
