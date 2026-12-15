# fit_basis.py、fit_sphere.py 共用：量点、目标、EXR 读取
import os, sys
os.environ['OPENCV_IO_ENABLE_OPENEXR'] = '1'
import cv2
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import probes3 as P

USE = {'26': ['pull_face', 'pull_end', 'pull_block', 'pull_label', 'arr_deep', 'arr_block', 'screwA', 'screwB', 'mid', 'll_warm', 'll_end'],
       '28': ['cover_R', 'cover_LL', 'cover_LR', 'border', 'block', 'label', 'ring', 'hole', 'end_b', 'end_c', 'top_b', 'top_c'],
       '31': ['cover_R', 'cover_LL', 'cover_LR', 'border', 'block', 'label', 'ring', 'hole', 'end_b', 'end_c', 'top_b', 'top_c']}


def lin2srgb(x):
    x = np.clip(x, 1e-6, None)
    return np.where(x <= 0.0031308, x * 12.92, 1.055 * np.power(x, 1 / 2.4) - 0.055) * 255


def load(p):
    im = cv2.imread(p, cv2.IMREAD_UNCHANGED)
    if im is None:
        raise IOError(p)
    return np.clip(im[:, :, :3], 0, None)[:, :, ::-1]


def regions(fr, shape):
    s = shape[1] / 1920.0
    R = {}
    if fr == '26':
        for n, r in P.R26.items():
            R[n] = tuple(int(v * s) for v in r)
    else:
        for n, Pt in P.BOX_PTS.items():
            u, v = P.proj(fr, Pt)
            if not (0 <= u < 1920 and 0 <= v < 1080):
                continue
            rr = 2 if n.startswith(('end', 'top')) else 4
            R[n] = (int((u - rr) * s), int((v - rr) * s), max(int((u + rr) * s), int((u - rr) * s) + 1), max(int((v + rr) * s), int((v - rr) * s) + 1))
    return R


def targets(frames):
    T = {}
    for fr in frames:
        o = P.rd(P.FR[fr])
        if fr == '26':
            T[fr] = {n: P.boxmed(o, r) for n, r in P.R26.items()}
        else:
            T[fr] = {}
            for n, Pt in P.BOX_PTS.items():
                u, v = P.proj(fr, Pt)
                if 0 <= u < 1920 and 0 <= v < 1080:
                    T[fr][n] = P.med(o, u, v, 2 if n.startswith(('end', 'top')) else 4)
    return T


def probe_vals(path, fr):
    im = load(path)
    R = regions(fr, im.shape)
    return {n: np.median(im[r[1]:r[3], r[0]:r[2]].reshape(-1, 3), axis=0) for n, r in R.items()}
