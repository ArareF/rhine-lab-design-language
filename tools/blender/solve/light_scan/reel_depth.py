# 卷盘深度：把原片和模型都校正到盒面（h=150），低通后整块互相关，看模型剪影相对原片还要平移多少。
# 不用圆心拟合：大盘的圆心拟合不可靠（c28 里大盘只动了 11、小盘动了 54）。
# 原片里的暗像素（31s 的黑色解密对角线、角标）先掩掉，并用归一化卷积做带通，否则它们会主导相关。
# 用法：reel_depth.py 帧 模型.png [模型2.png ...]；打印 (dx,dy)：模型要平移多少 PC 才对上原片
import os, sys
os.environ['OPENCV_IO_ENABLE_OPENEXR'] = '1'
import cv2
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import probes3 as P

Z = 0.5   # px/PC
WIN = {'big': (1245, 1003, 640), 'small': (2171, 670, 400)}
DARK = 175     # 原片低于这个亮度的像素不参与
SEARCH = 170   # 搜索范围 PC


def rect(k, im, hp=150):
    src = np.float32([P.proj(k, (x, y, hp)) for x, y in ((0, 0), (3000, 0), (3000, 2000), (0, 2000))])
    dst = np.float32([[0, 0], [3000 * Z, 0], [3000 * Z, 2000 * Z], [0, 2000 * Z]])
    M = cv2.getPerspectiveTransform(src, dst)
    return cv2.warpPerspective(im, M, (int(3000 * Z), int(2000 * Z)), flags=cv2.INTER_LINEAR)


def nblur(g, m, s):
    return cv2.GaussianBlur(g * m, (0, 0), s) / np.maximum(cv2.GaussianBlur(m, (0, 0), s), 1e-3)


def band(g, m=None, s1=5.0, s2=45.0):
    if m is None:
        m = np.ones_like(g)
    return nblur(g, m, s1) - nblur(g, m, s2)


def analyse(k, paths):
    o = P.rd(P.FR[k]).mean(axis=2).astype(np.float32)
    ro_raw = rect(k, o)
    valid = (ro_raw > DARK).astype(np.uint8)
    valid = cv2.erode(valid, np.ones((9, 9), np.uint8)).astype(np.float32)
    ro = band(ro_raw, valid)
    masks = {}
    for name, (cx, cy, r) in WIN.items():
        mask = np.zeros(ro.shape, np.uint8)
        cv2.circle(mask, (int(cx * Z), int(cy * Z)), int(r * Z), 255, -1)
        if k == '27':      # 27s 下半部被前排阵列挡住
            mask[int(900 * Z):, :] = 0
        cv2.rectangle(mask, (0, 0), (int(900 * Z), int(460 * Z)), 0, -1)   # 标签
        if name == 'small':
            mask[:, :int(1760 * Z)] = 0
        else:
            mask[:, int(1780 * Z):] = 0
        mask = mask.astype(np.float32) / 255 * valid
        masks[name] = mask
    for p in paths:
        m = P.rd(p).mean(axis=2).astype(np.float32)
        if m.shape != o.shape:
            m = cv2.resize(m, (o.shape[1], o.shape[0]), interpolation=cv2.INTER_CUBIC)
        rm = band(rect(k, m))
        line = []
        for name, mask in masks.items():
            ys, xs = np.where(mask > 0)
            x0, x1, y0, y1 = xs.min(), xs.max() + 1, ys.min(), ys.max() + 1
            pad = int(SEARCH * Z)
            sx0, sy0 = max(x0 - pad, 0), max(y0 - pad, 0)
            srch = rm[sy0:min(y1 + pad, rm.shape[0]), sx0:min(x1 + pad, rm.shape[1])]
            res = cv2.matchTemplate(srch.astype(np.float32), ro[y0:y1, x0:x1].astype(np.float32), cv2.TM_CCOEFF_NORMED, mask=mask[y0:y1, x0:x1].astype(np.float32))
            res = np.nan_to_num(res, nan=-1, posinf=-1, neginf=-1)
            _, mx, _, loc = cv2.minMaxLoc(res)
            # 亚像素：抛物线内插
            lx, ly = loc
            fx = fy = 0.0
            if 0 < lx < res.shape[1] - 1:
                a, b, c = res[ly, lx - 1], res[ly, lx], res[ly, lx + 1]
                fx = 0.5 * (a - c) / (a - 2 * b + c + 1e-9)
            if 0 < ly < res.shape[0] - 1:
                a, b, c = res[ly - 1, lx], res[ly, lx], res[ly + 1, lx]
                fy = 0.5 * (a - c) / (a - 2 * b + c + 1e-9)
            dx = (x0 - (sx0 + lx + fx)) / Z
            dy = (y0 - (sy0 + ly + fy)) / Z
            line.append('%s (%+6.1f,%+6.1f) r=%.3f' % (name, dx, dy, mx))
        print(k, os.path.basename(p), ' | '.join(line), flush=True)


if __name__ == '__main__':
    analyse(sys.argv[1], sys.argv[2:])
