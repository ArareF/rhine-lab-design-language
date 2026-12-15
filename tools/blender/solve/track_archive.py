# R1 档案幕（docs/lab-notes/R1-archive.md）：28.2–37.9s 的相机。从 motion_24_27_quick2.json 最后一帧（28.2s）接着走，
# 抽出盒已知的角点（path_common、track_camera 那组）金字塔 LK 跟踪 + PnP；35.4s 起盖板要溶解，补卷盘面上的角点（按当时的相机反投到卷盘高度），一直走到 37.9s。
# 用法：track_archive.py 帧目录 输出.json （帧目录 f0001.png = 28.16s，每帧 0.04s）
import json
import sys
import os

import numpy as np
import cv2
from scipy.optimize import least_squares

import path_common as C
from track_camera import PULLED_ANCHORS

FRAME0_TIME = 28.16
FRAME_STEP = 0.04
START_TIME = 28.2
RING_TIME = 35.4        # 这一刻起加卷盘面上的角点
END_TIME = 37.92
RING_H = 45.0           # 卷盘中面（cassette_layout.REEL_H）
THIN_TIME = 33.8        # 这一刻起加细矩形线的拐角（只靠圆环定不了滚转）
THIN_H = C.L.CAVITY_FLOOR + 0.5
SHELL_GONE_TIME = 35.92 # 这一刻起盒壳上的角点不要了，它们在溶解
LK_WINDOW = (21, 21)
LK_LEVELS = 3
FB_MAX_PX = 0.8
OUTLIER_PX = 2.5
MOTION = os.path.join(C.ROOT, 'tools', 'blender', 'shots', 'motion_24_27_quick2.json')


def read_gray(folder, t):
    n = int(round((t - FRAME0_TIME) / FRAME_STEP)) + 1
    return cv2.cvtColor(C.read_image('%s/f%04d.png' % (folder, n)), cv2.COLOR_BGR2GRAY)


def box_world(points_pc, last):
    # 抽出盒的 PC 点 (x, y, h) → 动画的世界（盒子停在 28.2s 那一帧，带切变）
    p = np.asarray(points_pc, float)
    world = np.stack([p[:, 0], p[:, 1], -p[:, 2]], axis=1)
    world[:, 0] += last['pulled_shear_x'] * world[:, 1]
    world[:, 2] += last['pulled_shear_z'] * world[:, 1]
    world += [last['pulled_dx'], last['pulled_dy'], last['pulled_dz']]
    return world


def project(rvec, tvec, world, f):
    K = np.array([[f, 0, C.CX], [0, f, C.CY], [0, 0, 1.0]])
    return cv2.projectPoints(world, rvec, tvec, K, None)[0].reshape(-1, 2)


def solve(rvec, tvec, world, image, f):
    def residual(x):
        return (project(x[:3], x[3:], world, f) - image).ravel()
    scale = np.array([1e-3, 1e-3, 1e-3, 3.0, 3.0, 30.0])
    fit = least_squares(residual, np.r_[rvec, tvec], x_scale=scale, loss='soft_l1', f_scale=1.0)
    return fit.x[:3], fit.x[3:]


def back_project(uv, rvec, tvec, f, last, h):
    # 像素 → 盒子平面 h 上的世界点
    R = cv2.Rodrigues(rvec)[0]
    z_world = -h + last['pulled_dz']
    out = []
    for u, v in uv:
        d = R.T @ np.array([(u - C.CX) / f, (v - C.CY) / f, 1.0])
        o = -R.T @ tvec
        s = (z_world - o[2]) / d[2]
        out.append(o + s * d)
    return np.array(out)


def main():
    folder, out_path = sys.argv[1], sys.argv[2]
    motion = json.load(open(MOTION, encoding='utf-8'))
    last = motion['frames'][-1]
    f = motion['f_px']
    rvec, tvec = np.array(last['rvec']), np.array(last['tvec'])
    world = box_world(PULLED_ANCHORS, last)
    image = project(rvec, tvec, world, f)
    # 先把投影吸附到附近的角点上，模型和原片有 1–2 像素差
    prev = read_gray(folder, START_TIME)
    keys = [dict(t=START_TIME, rvec=rvec.tolist(), tvec=tvec.tolist(), rms=0.0, n=len(world))]
    t = START_TIME
    ring_added = False
    thin_added = False
    anchor_count = len(world)
    alive = np.ones(len(world), bool)
    while t < END_TIME - 1e-6:
        t = round(t + FRAME_STEP, 2)
        cur = read_gray(folder, t)
        p0 = image.astype(np.float32).reshape(-1, 1, 2)
        p1, st, _ = cv2.calcOpticalFlowPyrLK(prev, cur, p0, None, winSize=LK_WINDOW, maxLevel=LK_LEVELS)
        p2, st2, _ = cv2.calcOpticalFlowPyrLK(cur, prev, p1, None, winSize=LK_WINDOW, maxLevel=LK_LEVELS)
        fb = np.linalg.norm((p2 - p0).reshape(-1, 2), axis=1)
        good = (st.ravel() == 1) & (st2.ravel() == 1) & (fb < FB_MAX_PX) & alive
        uv = p1.reshape(-1, 2)
        rvec, tvec = solve(rvec, tvec, world[good], uv[good], f)
        reproj = project(rvec, tvec, world, f)
        err = np.linalg.norm(reproj - uv, axis=1)
        inlier = good & (err < OUTLIER_PX)
        if inlier.sum() >= 6:
            rvec, tvec = solve(rvec, tvec, world[inlier], uv[inlier], f)
            reproj = project(rvec, tvec, world, f)
        rms = float(np.sqrt(np.mean(np.sum((reproj[inlier] - uv[inlier]) ** 2, axis=1)))) if inlier.any() else -1.0
        # 跟丢的点用投影补回来：跟踪点相对投影留 70%，防漂移
        image = reproj + 0.7 * np.where(inlier[:, None], uv - reproj, 0.0)
        keys.append(dict(t=t, rvec=rvec.tolist(), tvec=tvec.tolist(), rms=rms, n=int(inlier.sum())))
        if not thin_added and t >= THIN_TIME:
            thin_added = True
            thin_pc = [(*C.L.unproject_35(x, C.L.yt(y), THIN_H), THIN_H) for x, y in C.L.THIN_LINE]
            add_world = box_world(thin_pc, last)
            world = np.vstack([world, add_world])
            image = np.vstack([image, project(rvec, tvec, add_world, f)])
            alive = np.r_[alive, np.ones(len(add_world), bool)]
        if t >= SHELL_GONE_TIME:
            alive[:anchor_count] = False
        if not ring_added and t >= RING_TIME:
            ring_added = True
            mask = np.zeros(cur.shape, np.uint8)
            mask[60:1000, 350:1650] = 255
            corners = cv2.goodFeaturesToTrack(cur, 80, 0.01, 18, mask=mask).reshape(-1, 2)
            add_world = back_project(corners, rvec, tvec, f, last, RING_H)
            world = np.vstack([world, add_world])
            image = np.vstack([image, corners])
            alive = np.r_[alive, np.ones(len(corners), bool)]
            print('卷盘面角点', len(corners))
        prev = cur
        if abs((t * 25) % 12.5) < 1e-6:
            print('%.2f n=%d rms=%.2f tz=%.0f' % (t, inlier.sum(), rms, tvec[2]))
    json.dump(dict(f_px=f, keys=keys), open(out_path, 'w', encoding='utf-8'), indent=0)


if __name__ == '__main__':
    main()
