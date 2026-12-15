# 用法：probes.py 渲染.png：打印和原片 t26 对比的探针
import sys, os, cv2, numpy as np
SP = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def rd(p):
    return cv2.imdecode(np.fromfile(p, dtype=np.uint8), cv2.IMREAD_COLOR)


m = rd(sys.argv[1])
o = rd(os.path.join(SP, 'frames', 't26.jpg'))
if m.shape[:2] != o.shape[:2]:
    m = cv2.resize(m, (o.shape[1], o.shape[0]), interpolation=cv2.INTER_CUBIC)
R = {'pull_face': (620, 180, 860, 230), 'pull_end': (505, 330, 520, 520), 'pull_block': (558, 290, 574, 316), 'label_white': (628, 352, 640, 362),
     'arr_face': (1100, 740, 1300, 760), 'arr_block': (1053, 630, 1066, 655), 'arr_end': (998, 660, 1010, 720), 'arr_top': (1090, 575, 1100, 580),
     'gap': (1056, 680, 1066, 720), 'k<0 end': (240, 470, 262, 560), 'k<0 gap': (215, 480, 232, 560), 'gold': (250, 720, 270, 735), 'bg': (40, 300, 200, 380)}
for k, (x0, y0, x1, y1) in R.items():
    a = np.median(o[y0:y1, x0:x1].reshape(-1, 3), axis=0)[::-1]
    b = np.median(m[y0:y1, x0:x1].reshape(-1, 3), axis=0)[::-1]
    d = b - a
    print('%-12s orig %-16s R-B=%3d | model %-16s R-B=%3d | diff %s' % (k, tuple(int(x) for x in a), a[0] - a[2], tuple(int(x) for x in b), b[0] - b[2], tuple(int(x) for x in d)))
mask = np.ones(o.shape[:2], bool)
for (x, y, w, h) in [(40, 100, 320, 140), (1560, 930, 330, 50), (880, 1010, 180, 60), (940, 500, 380, 60), (70, 460, 20, 120), (430, 560, 30, 30), (935, 590, 985, 20), (1295, 465, 25, 25), (935, 465, 25, 25), (1295, 560, 25, 25), (935, 560, 25, 25)]:
    mask[y:y + h, x:x + w] = False
go = cv2.GaussianBlur(o.mean(axis=2).astype(np.float32), (0, 0), 6)
gm = cv2.GaussianBlur(m.mean(axis=2).astype(np.float32), (0, 0), 6)
print('low-freq RMS diff %.1f, mean %.1f' % (np.sqrt(((gm - go)[mask] ** 2).mean()), (gm - go)[mask].mean()))
