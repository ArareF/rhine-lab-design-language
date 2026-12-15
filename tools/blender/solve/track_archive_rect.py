# R1 档案幕 35.4–38.4s 的相机：盒壳溶解以后画面里能定滚转的只有细矩形线（cassette_layout.THIN_LINE），八个拐角在 36.52s 手量，往两边 LK 跟踪再 PnP。
# 用法：track_archive_rect.py 帧目录 输出.json
import json
import sys

import numpy as np
import cv2

import path_common as C
import track_archive as T

SEED_TIME = 36.52
# 36.52s 八个拐角的像素（看全分辨率帧量的），顺序和 THIN_LINE 一样
SEED_PX = [(394, 44), (394, 1033), (1160, 1033), (1160, 877), (1658, 877), (1658, 160), (1092, 160), (1092, 44)]
FROM_TIME = 35.4
TO_TIME = 38.4
THIN_H = C.L.CAVITY_FLOOR + 0.5
LK_WINDOW = (15, 15)
LK_LEVELS = 3
FB_MAX_PX = 1.0


def run(folder, times, seed, world, f, rvec, tvec):
    keys = {}
    prev = T.read_gray(folder, times[0])
    pts = seed.copy()
    alive = np.ones(len(pts), bool)
    for t in times[1:]:
        cur = T.read_gray(folder, t)
        p0 = pts.astype(np.float32).reshape(-1, 1, 2)
        p1, st, _ = cv2.calcOpticalFlowPyrLK(prev, cur, p0, None, winSize=LK_WINDOW, maxLevel=LK_LEVELS)
        p2, st2, _ = cv2.calcOpticalFlowPyrLK(cur, prev, p1, None, winSize=LK_WINDOW, maxLevel=LK_LEVELS)
        fb = np.linalg.norm((p2 - p0).reshape(-1, 2), axis=1)
        good = (st.ravel() == 1) & (st2.ravel() == 1) & (fb < FB_MAX_PX) & alive
        uv = p1.reshape(-1, 2)
        if good.sum() >= 4:
            rvec, tvec = T.solve(rvec, tvec, world[good], uv[good], f)
        reproj = T.project(rvec, tvec, world, f)
        err = np.linalg.norm(reproj - uv, axis=1)
        inlier = good & (err < 6.0)
        pts = np.where(inlier[:, None], uv, reproj)
        keys[round(t, 2)] = dict(t=round(t, 2), rvec=rvec.tolist(), tvec=tvec.tolist(), n=int(inlier.sum()), rms=float(np.sqrt(np.mean(err[inlier] ** 2))) if inlier.any() else -1.0)
        prev = cur
    return keys


def main():
    folder, out_path = sys.argv[1], sys.argv[2]
    motion = json.load(open(T.MOTION, encoding='utf-8'))
    last = motion['frames'][-1]
    f = motion['f_px']
    thin_pc = [(*C.L.unproject_35(x, C.L.yt(y), THIN_H), THIN_H) for x, y in C.L.THIN_LINE]
    world = T.box_world(thin_pc, last)
    seed = np.array(SEED_PX, float)
    # 初值：正对，按尺度给距离，再解一次
    obj = world.astype(np.float64)
    K = np.array([[f, 0, C.CX], [0, f, C.CY], [0, 0, 1.0]])
    ok, rvec, tvec = cv2.solvePnP(obj, seed, K, None, flags=cv2.SOLVEPNP_ITERATIVE, rvec=np.array([0.0, 0.0, 0.0]), tvec=np.array([0.0, 0.0, 10000.0]), useExtrinsicGuess=True)
    rvec, tvec = T.solve(rvec.ravel(), tvec.ravel(), obj, seed, f)
    err = np.linalg.norm(T.project(rvec, tvec, obj, f) - seed, axis=1)
    print('种子帧残差', np.round(err, 1))
    forward = np.round(np.arange(SEED_TIME, TO_TIME + 1e-6, T.FRAME_STEP), 2)
    backward = np.round(np.arange(SEED_TIME, FROM_TIME - 1e-6, -T.FRAME_STEP), 2)
    keys = dict(run(folder, forward, seed, obj, f, rvec, tvec))
    keys.update(run(folder, backward, seed, obj, f, rvec, tvec))
    keys[SEED_TIME] = dict(t=SEED_TIME, rvec=rvec.tolist(), tvec=tvec.tolist(), n=8, rms=float(np.sqrt(np.mean(err ** 2))))
    out = [keys[t] for t in sorted(keys)]
    for k in out[::12]:
        print('%.2f n=%d rms=%.2f tz=%.0f rvec=%s' % (k['t'], k['n'], k['rms'], k['tvec'][2], np.round(np.degrees(k['rvec']), 2)))
    json.dump(dict(f_px=f, keys=out), open(out_path, 'w', encoding='utf-8'))


if __name__ == '__main__':
    main()
