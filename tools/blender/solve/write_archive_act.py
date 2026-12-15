# R1 档案幕的相机（docs/lab-notes/R1-archive.md）：写 tools/blender/shots/archive_act.json，archive_act 镜头的相机只从这里读。
# 三段接起来：
#   28.2–35.9s  track_archive.py（抽出盒的角点）；28.2s 严格等于 motion_24_27_quick2.json 的最后一帧
#   35.9–38.4s  track_archive_rect.py（细矩形线的八个拐角）。盒壳溶解以后只有它能定滚转
#   38.8s 以后  手量细矩形线拐角的关键帧（HAND_MARKS），固定焦距解 PnP，样条插值
# 焦距 37.6s 起从 7172 收到 3700（38.8s 以后透视明显，手量的关键帧单独解 f 都在 3500–4000）：3D 视口里就是推轨变焦，拐角的投影不变。
# 用法：write_archive_act.py 盒子跟踪.json 矩形跟踪.json
import json
import os
import sys

import numpy as np
import cv2
from scipy.interpolate import CubicSpline, PchipInterpolator
from scipy.signal import savgol_filter
from scipy.spatial.transform import Rotation, RotationSpline

import path_common as C
import track_archive as T

OUT = os.path.join(C.ROOT, 'tools', 'blender', 'shots', 'archive_act.json')

START = 28.2
END = 46.36
STEP = 0.04
BOX_TO_RECT = (35.7, 36.1)   # 盒子跟踪和矩形跟踪在这段时间里交接（36.14 盒壳才没了，之前要跟着盒子）
ZOOM_FROM = 37.6             # 从这一刻起变焦
ZOOM_TO = 38.7
FOCAL_LATE = 3700.0
SPLINE_FROM = 38.4           # 这一刻起走样条（矩形跟踪到这里）
SMOOTH_WINDOW = 9            # 帧。跟踪的小抖动比运动慢得多
SMOOTH_ORDER = 3
THIN_H = C.L.CAVITY_FLOOR + 0.5
# 转场：46.0s 起沿视线急推，到结尾推掉这个比例的距离
PUSH_FROM = 45.92
PUSH_FRACTION = 0.8
PUSH_POWER = 6.0
# 倒下来在这一刻就差不多停了（帧间差 39.36s 落到 0.7）：按 39.52 往后的慢转反推一个关键帧，样条才不会拖到 40s
SETTLE_TIME = 39.36
SETTLE_FROM = 39.52
SETTLE_NEXT = 41.0

# 细矩形线的拐角，名字对应 THIN_LINE 的 PC 坐标
THIN = {'TL': (712, 190), 'BL': (712, 1625), 'B2': (1834, 1625), 'B3': (1834, 1394), 'R1': (2569, 1394), 'R0': (2569, 357), 'T2': (1736, 357), 'T1': (1736, 190)}
# 手量的像素（带细线增强和刻度的全分辨率帧上读的，差 5 像素左右）
HAND_MARKS = {
    38.8: dict(BL=(165, 697), B2=(1030, 885), B3=(1075, 745), R1=(1665, 865), R0=(1775, 283), T2=(1190, 175), T1=(1215, 100)),
    39.52: dict(TL=(660, 178), BL=(190, 705), B2=(980, 912), B3=(1043, 803), R0=(1787, 482), T2=(1240, 355), T1=(1265, 310)),
    41.0: dict(TL=(775, 152), BL=(190, 612), B2=(878, 900), B3=(965, 805), R0=(1820, 565), T2=(1295, 385), T1=(1340, 335)),
    43.0: dict(TL=(1035, 133), BL=(245, 445), B2=(680, 843), B3=(805, 780), R0=(1810, 745), T2=(1380, 455), T1=(1468, 410)),
    45.0: dict(TL=(1330, 175), BL=(430, 280), B2=(525, 725), B3=(695, 705), T2=(1435, 558), T1=(1548, 540)),
    45.92: dict(TL=(1450, 215), BL=(545, 222), B2=(485, 655), B3=(650, 660), R1=(625, 1040), R0=(1500, 1030), T1=(1555, 600)),
}


def smoothstep(x):
    x = np.clip(x, 0.0, 1.0)
    return x * x * (3.0 - 2.0 * x)


def main():
    box_track = json.load(open(sys.argv[1], encoding='utf-8'))
    rect_track = json.load(open(sys.argv[2], encoding='utf-8'))
    motion = json.load(open(T.MOTION, encoding='utf-8'))
    last = motion['frames'][-1]
    f0 = motion['f_px']

    def corner_world(names):
        return T.box_world([(*C.L.unproject_35(THIN[n][0], C.L.yt(THIN[n][1]), THIN_H), THIN_H) for n in names], last)

    # 28.2–35.8 盒子跟踪
    box_keys = {round(k['t'], 2): k for k in box_track['keys']}
    rect_keys = {round(k['t'], 2): k for k in rect_track['keys']}
    times = np.round(np.arange(START, END + STEP * 0.5, STEP), 2)
    tracked_t = times[times <= SPLINE_FROM + 1e-6]
    rotations = []
    translations = []
    for t in tracked_t:
        box = box_keys.get(t)
        rect = rect_keys.get(t)
        w = smoothstep((t - BOX_TO_RECT[0]) / (BOX_TO_RECT[1] - BOX_TO_RECT[0]))
        if rect is None:
            w = 0.0
        if box is None:
            w = 1.0
        if w <= 0.0:
            rv, tv = np.array(box['rvec']), np.array(box['tvec'])
        elif w >= 1.0:
            rv, tv = np.array(rect['rvec']), np.array(rect['tvec'])
        else:
            rv = np.array(box['rvec']) * (1 - w) + np.array(rect['rvec']) * w
            tv = np.array(box['tvec']) * (1 - w) + np.array(rect['tvec']) * w
        rotations.append(rv)
        translations.append(tv)
    rv_smooth = savgol_filter(np.array(rotations), SMOOTH_WINDOW, SMOOTH_ORDER, axis=0)
    tv_smooth = savgol_filter(np.array(translations), SMOOTH_WINDOW, SMOOTH_ORDER, axis=0)
    fade = np.clip(1.0 - (tracked_t - START) / 0.4, 0.0, 1.0)[:, None]
    rv_smooth += (np.array(last['rvec']) - rv_smooth[0]) * fade
    tv_smooth += (np.array(last['tvec']) - tv_smooth[0]) * fade

    # 变焦：拐角投影不变（f 变了以后重解）。跟踪用的是长焦
    all_corners = corner_world(list(THIN))
    centers = []
    focals = []
    rv_final = []
    tv_final = []
    for i, t in enumerate(tracked_t):
        f = f0 + (FOCAL_LATE - f0) * smoothstep((t - ZOOM_FROM) / (ZOOM_TO - ZOOM_FROM))
        rv, tv = rv_smooth[i], tv_smooth[i]
        if f < f0 - 1.0:
            image = T.project(rv, tv, all_corners, f0)
            rv, tv = T.solve(rv, tv, all_corners, image, f)
        focals.append(f)
        rv_final.append(rv)
        tv_final.append(tv)

    # 手量的关键帧
    key_t = []
    key_rv = []
    key_tv = []
    prev_rv, prev_tv = rv_final[-1], tv_final[-1]
    for t in sorted(HAND_MARKS):
        marks = HAND_MARKS[t]
        names = list(marks)
        world = corner_world(names)
        image = np.array([marks[n] for n in names], float)
        K = np.array([[FOCAL_LATE, 0, C.CX], [0, FOCAL_LATE, C.CY], [0, 0, 1.0]])
        ok, rv, tv = cv2.solvePnP(world.astype(np.float64), image, K, None, flags=cv2.SOLVEPNP_SQPNP)
        if not ok:
            raise RuntimeError('PnP 失败 %.2f' % t)
        rv, tv = T.solve(rv.ravel(), tv.ravel(), world, image, FOCAL_LATE)
        err = np.linalg.norm(T.project(rv, tv, world, FOCAL_LATE) - image, axis=1)
        print('%.2f 手量残差 rms %.1f px' % (t, np.sqrt(np.mean(err ** 2))))
        key_t.append(t)
        key_rv.append(rv)
        key_tv.append(tv)

    # 样条：SPLINE_FROM 附近的跟踪帧加手量的关键帧；相机中心和转动分开插值
    def center_of(rv, tv):
        return -cv2.Rodrigues(np.asarray(rv))[0].T @ np.asarray(tv)

    a = key_t.index(SETTLE_FROM)
    b = key_t.index(SETTLE_NEXT)
    back = (SETTLE_FROM - SETTLE_TIME) / (SETTLE_NEXT - SETTLE_FROM)
    settle_rot = Rotation.from_rotvec(key_rv[a]) * Rotation.from_rotvec((Rotation.from_rotvec(key_rv[a]).inv() * Rotation.from_rotvec(key_rv[b])).as_rotvec() * -back)
    settle_center = center_of(key_rv[a], key_tv[a]) - (center_of(key_rv[b], key_tv[b]) - center_of(key_rv[a], key_tv[a])) * back
    key_t.insert(a, SETTLE_TIME)
    key_rv.insert(a, settle_rot.as_rotvec())
    key_tv.insert(a, -settle_rot.as_matrix() @ settle_center)

    anchor_idx = [i for i, t in enumerate(tracked_t) if t >= SPLINE_FROM - 0.6 and round((SPLINE_FROM - t) / STEP) % 5 == 0]
    spline_t = np.array([tracked_t[i] for i in anchor_idx] + key_t)
    spline_rot = Rotation.from_rotvec(np.array([rv_final[i] for i in anchor_idx] + key_rv))
    spline_center = np.array([center_of(rv_final[i], tv_final[i]) for i in anchor_idx] + [center_of(r, v) for r, v in zip(key_rv, key_tv)])
    rot_spline = RotationSpline(spline_t, spline_rot)
    center_spline = CubicSpline(spline_t, spline_center)

    # 大环中心在世界里的位置：急推朝它
    frames = []
    for i, t in enumerate(tracked_t):
        frames.append(dict(t=float(t), rvec=list(map(float, rv_final[i])), tvec=list(map(float, tv_final[i])), f_px=float(focals[i])))
    for t in times[times > SPLINE_FROM + 1e-6]:
        s = min(t, spline_t[-1])
        R = rot_spline(s).as_matrix()
        center = center_spline(s)
        if t > PUSH_FROM:
            # 沿视线往前推。先慢后快，最后几帧推得最猛
            u = (t - PUSH_FROM) / (END - PUSH_FROM)
            forward = R[2]
            distance = float(np.linalg.norm(center - np.array([last['pulled_dx'] + 1500.0, last['pulled_dy'] + 1000.0, last['pulled_dz']])))
            center = center + forward * distance * PUSH_FRACTION * u ** PUSH_POWER
        tv = -R @ center
        f = f0 + (FOCAL_LATE - f0) * smoothstep((t - ZOOM_FROM) / (ZOOM_TO - ZOOM_FROM))
        frames.append(dict(t=float(t), rvec=cv2.Rodrigues(R)[0].ravel().tolist(), tvec=tv.tolist(), f_px=float(f)))

    json.dump(dict(t0=START, dt=STEP, f_px=f0, pulled=motion['pulled'], frames=frames), open(OUT, 'w', encoding='utf-8'))
    print('写了', OUT, len(frames), '帧，到', frames[-1]['t'])


if __name__ == '__main__':
    main()
