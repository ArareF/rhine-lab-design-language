# 第三轮的量点。用法：probes3.py 26|27|28|31|35 模型.png|.exr [--quiet]
import json, os, sys
os.environ['OPENCV_IO_ENABLE_OPENEXR'] = '1'
import cv2
import numpy as np
SP = 'scratch'
H = json.load(open('./tools/blender/shots/holdout.json', encoding='utf-8'))
FR = {'26': SP + '/frames/t26.jpg', '27': SP + '/frames/t27.jpg', '28': SP + '/frames/t28.jpg', '31': './reference/frames/pv_0031.png', '35': SP + '/seq2/h35.png'}
# 目标（协调者给的原片值；None 表示只量不比）
BOX_PTS = {'cover_R': (2740, 1000, 150), 'cover_LL': (450, 1500, 150), 'cover_LR': (1700, 1800, 150), 'border': (1500, 120, 150), 'block': (202, 60, 141), 'label': (640, 350, 150),
           'ring': (1665, 1003, 150), 'hole': (1245, 1003, 150), 'shole': (2171, 670, 150), 'end_b': (0, 1000, 40), 'end_c': (0, 1000, 115), 'top_b': (1500, 0, 40), 'top_c': (1500, 0, 115), 'bg': (1500, -260, 150)}
R26 = {'pull_face': (620, 180, 860, 230), 'pull_end': (505, 330, 520, 520), 'pull_block': (558, 290, 574, 316), 'pull_label': (628, 352, 640, 362), 'arr_deep': (1100, 740, 1300, 760), 'arr_block': (1053, 630, 1066, 655), 'bg': (40, 300, 200, 380),
       'screwA': (1090, 640, 1210, 660), 'screwB': (1230, 620, 1350, 640), 'mid': (1400, 430, 1600, 470), 'll_warm': (60, 800, 240, 900), 'll_end': (250, 640, 300, 780)}


def rd(p):
    if p.endswith('.exr'):
        im = cv2.imread(p, cv2.IMREAD_UNCHANGED)
        im = np.clip(im[:, :, :3], 0, None)
        return np.where(im <= 0.0031308, im * 12.92, 1.055 * np.power(im, 1 / 2.4) - 0.055) * 255
    return cv2.imdecode(np.fromfile(p, dtype=np.uint8), cv2.IMREAD_COLOR).astype(np.float32)


def proj(k, P):
    h = H[k]
    f = h['f_px']
    Km = np.array([[f, 0, 960], [0, f, 540], [0, 0, 1]], float)
    p, _ = cv2.projectPoints(np.array([[P[0], P[1], -P[2]]], float), np.array(h['rvec'], float), np.array(h['tvec'], float), Km, None)
    return p[0, 0]


def med(im, u, v, r=3):
    u, v = int(round(u)), int(round(v))
    return np.median(im[v - r:v + r + 1, u - r:u + r + 1].reshape(-1, 3), axis=0)[::-1]


def boxmed(im, r):
    x0, y0, x1, y1 = r
    return np.median(im[y0:y1, x0:x1].reshape(-1, 3), axis=0)[::-1]


def measure(k, mp):
    o = rd(FR[k])
    m = rd(mp)
    if m.shape[:2] != o.shape[:2]:
        m = cv2.resize(m, (o.shape[1], o.shape[0]), interpolation=cv2.INTER_CUBIC)
    out = {}
    if k == '26':
        for n, r in R26.items():
            out[n] = (boxmed(o, r), boxmed(m, r))
    else:
        for n, P in BOX_PTS.items():
            u, v = proj(k, P)
            r = 2 if n.startswith(('end', 'top')) else 4
            if 0 <= u < 1920 and 0 <= v < 1080:
                out[n] = (med(o, u, v, r), med(m, u, v, r))
    return out


if __name__ == '__main__':
    k, mp = sys.argv[1:3]
    res = measure(k, mp)
    for n, (a, b) in res.items():
        print('%-10s o (%3d,%3d,%3d) L%5.1f RB%3d | m (%3d,%3d,%3d) L%5.1f RB%3d | dL %+5.1f' % (n, a[0], a[1], a[2], a.mean(), a[0] - a[2], b[0], b[1], b[2], b.mean(), b[0] - b[2], b.mean() - a.mean()))
    if k != '26':
        a = {n: v[0].mean() for n, v in res.items()}
        b = {n: v[1].mean() for n, v in res.items()}
        print('cover-bg o %.1f m %.1f | cover-border o %.1f m %.1f | cover-label o %.1f m %.1f | hole-ring o %.1f m %.1f' % (
            a['cover_R'] - a['bg'], b['cover_R'] - b['bg'], a['cover_R'] - a['border'], b['cover_R'] - b['border'], a['cover_R'] - a['label'], b['cover_R'] - b['label'], a['hole'] - a['ring'], b['hole'] - b['ring']))
