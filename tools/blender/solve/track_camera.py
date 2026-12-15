# 从 26.0s（shots/0026.json 的解）一帧一帧走到别的时刻，解相机，同时解每块盒子沿 y 的偏移和抽出盒的 dx、dy、dz。
# 特征是排布已知的角点（path_common.ANCHORS，抽出盒多标签四角），帧间用金字塔 LK 跟踪（前后向检查）。
# 为什么每块盒子要有 dy：25.3s 以前 V 形还在动，只解相机时残差会成片地偏（见 docs/lab-notes/array-0024.md）。
# 所有盒子一起上下移动和相机沿 y 平移分不开，这个自由度靠弱先验定（偏移尽量不变）。--static 时盒子不动，只解相机，用来看残差。
# 用法：track_camera.py 帧目录 输出.json [--from 55 --to 5] [--f 7172.28] [--static]
#   帧目录里是 f001.png…（f001 = 23.84s，每帧 0.04s）。--from、--to 是帧号。
import json
import sys

import numpy as np
import cv2
from scipy.optimize import least_squares

import path_common as C

FIRST_FRAME_TIME = 23.84
FRAME_STEP = 0.04
LK_WINDOW = (21, 21)
LK_LEVELS = 3
FB_MAX_PX = 0.8           # 前后向误差上限
OUTLIER_PX = 2.5          # 重投影超过这么多就不再跟踪
SOFT_L1_PX = 1.0
MIN_CORNER = 0.0006       # 加新特征时，角点响应（最小特征值，图像 0–1）的下限
MIN_TRACKS = 12
PRIOR_PX_PER_PC = 0.003   # 盒子偏移相对上一帧变化的弱先验：100 PC 只相当于 0.3 px
PULLED_XZ_PRIOR = 0.01    # 抽出盒的 dx、dz 沿视线方向几乎量不到，弱地拉回 26.0s 的值：100 PC 相当于 1 px
INIT_RADIUS = 40          # 没有特征的盒子用边缘 NCC 找 dy 的搜索半径
INIT_CORR = 0.5
INIT_PERP_PX = 2.5        # NCC 的偏移里垂直于 y 轴投影方向的部分，超过这个算认错
CAMERA_SCALE = np.array([1e-3, 1e-3, 1e-3, 3.0, 3.0, 30.0])
PLATE_SCALE = 3.0
# 抽出盒多标签上的角点：四角、横条、两条横线的端点（cassette_layout.LABEL_ITEMS）
PULLED_ANCHORS = C.ANCHORS + tuple((x, C.L.yt(y), C.BOX_T) for x, y in (
    (C.L.LABEL['x0'], C.L.LABEL['y0']), (C.L.LABEL['x1'], C.L.LABEL['y0']), (C.L.LABEL['x1'], C.L.LABEL['y1']), (C.L.LABEL['x0'], C.L.LABEL['y1']),
    (693.0, 224.5), (841.0, 224.5), (841.0, 254.0), (693.0, 254.0),
    (344.7, 302.0), (841.0, 302.0), (344.7, 400.0), (841.0, 400.0), (344.7, 407.0), (841.0, 407.0),
))
MIN_CORNER_PULLED = 0.0002
PULLED = -1               # 特征的 owner：抽出盒


def arg(name, default):
    return type(default)(sys.argv[sys.argv.index(name) + 1]) if name in sys.argv else default


class Scene:
    """每块盒子当前的 dy、抽出盒当前的位置、正在跟踪的特征。"""

    def __init__(self, shot, static):
        self.static = static
        self.plates = [dict(p) for p in shot['plates']]
        self.base_dy = np.array([p['dy'] for p in self.plates])
        self.pulled = dict(shot['pulled'])
        self.pulled_base = dict(shot['pulled'])
        owner, local = [], []
        for i in range(len(self.plates)):
            for a in C.ANCHORS:
                owner.append(i)
                local.append(a)
        for a in PULLED_ANCHORS:
            owner.append(PULLED)
            local.append(a)
        self.owner = np.array(owner)
        self.local = np.array(local, float)
        self.active = np.zeros(len(owner), bool)
        self.pixels = np.zeros((len(owner), 2), np.float32)

    def world(self, ids):
        offset_dy = np.array([p['dy'] for p in self.plates] + [self.pulled['dy']])
        offset_dx = np.array([p['dx'] for p in self.plates] + [self.pulled['dx']])
        offset_dz = np.array([p['dz'] for p in self.plates] + [self.pulled['dz']])
        o = self.owner[ids]
        loc = self.local[ids]
        return np.stack([loc[:, 0] + offset_dx[o], loc[:, 1] + offset_dy[o], -loc[:, 2] + offset_dz[o]], axis=1)

    def solve(self, cam, ids, img):
        """联合解相机、盒子的 dy、抽出盒的三个偏移。"""
        base = self.world(ids)
        owners = self.owner[ids]
        unique = sorted(set(int(o) for o in owners if o != PULLED))
        index = {o: n for n, o in enumerate(unique)}
        if self.static:
            unique = []
            index = {}
        plate_param = np.array([index.get(int(o), -1) for o in owners])
        has_pulled = bool((owners == PULLED).any())
        m = len(unique)
        f = cam[2]
        n_params = 6 + m + (3 if has_pulled else 0)

        def unpack(x):
            w = base.copy()
            if m:
                sel = plate_param >= 0
                w[sel, 1] += x[6:6 + m][plate_param[sel]]
            if has_pulled:
                sel = owners == PULLED
                w[sel, 0] += x[6 + m]
                w[sel, 1] += x[6 + m + 1]
                w[sel, 2] += x[6 + m + 2]
            return w

        def residual(x):
            r = (C.project((x[:3], x[3:6], f), unpack(x)) - img).ravel()
            prior = PRIOR_PX_PER_PC * x[6:]
            if has_pulled:
                prior = np.concatenate([prior, PULLED_XZ_PRIOR * (self.pulled['dx'] + x[6 + m] - self.pulled_base['dx'])[None], PULLED_XZ_PRIOR * (self.pulled['dz'] + x[6 + m + 2] - self.pulled_base['dz'])[None]])
            return np.concatenate([r, prior])

        x0 = np.zeros(n_params)
        x0[:3], x0[3:6] = np.asarray(cam[0], float).ravel(), np.asarray(cam[1], float).ravel()
        scale = np.concatenate([CAMERA_SCALE, np.full(n_params - 6, PLATE_SCALE)])
        res = least_squares(residual, x0, loss='soft_l1', f_scale=SOFT_L1_PX, x_scale=scale, max_nfev=40)
        x = res.x
        solved = (x[:3], x[3:6], f)
        errors = np.linalg.norm(C.project(solved, unpack(x)) - img, axis=1)
        return solved, x, unique, has_pulled, errors

    def apply(self, x, unique, has_pulled):
        for n, o in enumerate(unique):
            self.plates[o]['dy'] += x[6 + n]
        if has_pulled:
            m = len(unique)
            self.pulled['dx'] += x[6 + m]
            self.pulled['dy'] += x[6 + m + 1]
            self.pulled['dz'] += x[6 + m + 2]

    def init_silent_plates(self, cam, frame_e):
        """没有特征的盒子：先取同排最近有特征的盒子的偏移，再用边缘 NCC 沿 y 找。"""
        if self.static:
            return 0
        tracked = set(int(o) for o in self.owner[self.active] if o != PULLED)
        by_row = {}
        for i in tracked:
            by_row.setdefault(self.plates[i]['r'], []).append(i)
        for i, plate in enumerate(self.plates):
            if i in tracked or plate['r'] not in by_row:
                continue
            nearest = min(by_row[plate['r']], key=lambda j: abs(self.plates[j]['k'] - plate['k']))
            plate['dy'] = self.base_dy[i] + (self.plates[nearest]['dy'] - self.base_dy[nearest])
        model_e = C.edge(C.raster(cam, self.plates, pulled=self.pulled))
        found = 0
        for i, plate in enumerate(self.plates):
            if i in tracked:
                continue
            anchor = C.plate_points(plate, [C.NEAR_WINDOW['anchor']])
            q = C.project(cam, anchor)[0]
            if not (0 <= q[0] < C.FRAME_W and 0 <= q[1] < C.FRAME_H):
                continue
            m = C.match_plate(cam, plate, C.NEAR_WINDOW, frame_e, model_e, INIT_RADIUS, INIT_CORR)
            if m is None:
                continue
            step = C.project(cam, anchor + np.array([0.0, 10.0, 0.0]))[0] - q
            per_pc = step / 10.0
            ddy = float(per_pc @ np.array(m[:2]) / (per_pc @ per_pc))
            perp = np.linalg.norm(np.array(m[:2]) - per_pc * ddy)
            if perp < INIT_PERP_PX:
                plate['dy'] += ddy
                found += 1
        return found

    def reseed(self, cam, gray):
        """这一帧看得到、角点响应够的特征加进来。"""
        labels = np.zeros((C.FRAME_H, C.FRAME_W), np.int32)
        C.raster(cam, self.plates, labels=labels, pulled=self.pulled)
        corner = cv2.cornerMinEigenVal(gray.astype(np.float32) / 255.0, 7, 3)
        ids = np.flatnonzero(~self.active)
        q = C.project(cam, self.world(ids))
        added = 0
        pulled_key = (C.plate_key_index(dict(r=1, k=0)) + 1) * 16
        for n, (x, y) in zip(ids, q):
            if not (8 <= x < C.FRAME_W - 8 and 8 <= y < C.FRAME_H - 8) or C.in_ui((x, y)):
                continue
            o = self.owner[n]
            own = pulled_key if o == PULLED else (C.plate_key_index(self.plates[o]) + 1) * 16
            xi, yi = int(x), int(y)
            around = labels[yi - 2:yi + 3, xi - 2:xi + 3]
            if not ((around >= own) & (around < own + 16)).any():
                continue
            if corner[yi, xi] < (MIN_CORNER_PULLED if o == PULLED else MIN_CORNER):
                continue
            self.active[n] = True
            self.pixels[n] = (x, y)
            added += 1
        return added


def main():
    frames_dir, out_path = sys.argv[1:3]
    start = arg('--from', 55)
    end = arg('--to', 5)
    static = '--static' in sys.argv
    shot = C.load_shot()
    f_px = arg('--f', float(shot['f_px']))
    cam = (np.array(shot['rvec'], float), np.array(shot['tvec'], float), f_px)
    direction = -1 if end < start else 1
    scene = Scene(shot, static)
    first = C.read_image('%s/f%03d.png' % (frames_dir, start))
    previous_gray = cv2.cvtColor(first, cv2.COLOR_BGR2GRAY)
    scene.reseed(cam, previous_gray)
    result = {}
    previous_cam = cam
    for index in range(start + direction, end + direction, direction):
        frame = C.read_image('%s/f%03d.png' % (frames_dir, index))
        gray = cv2.cvtColor(frame, cv2.COLOR_BGR2GRAY)
        guess = (2 * cam[0] - previous_cam[0], 2 * cam[1] - previous_cam[1], cam[2])
        ids = np.flatnonzero(scene.active)
        p0 = scene.pixels[ids].reshape(-1, 1, 2)
        init = C.project(guess, scene.world(ids)).astype(np.float32).reshape(-1, 1, 2)
        flags = cv2.OPTFLOW_USE_INITIAL_FLOW
        p1, st, _ = cv2.calcOpticalFlowPyrLK(previous_gray, gray, p0, init.copy(), winSize=LK_WINDOW, maxLevel=LK_LEVELS, flags=flags)
        back, st2, _ = cv2.calcOpticalFlowPyrLK(gray, previous_gray, p1, p0.copy(), winSize=LK_WINDOW, maxLevel=LK_LEVELS, flags=flags)
        fb = np.linalg.norm((back - p0).reshape(-1, 2), axis=1)
        good = st.ravel().astype(bool) & st2.ravel().astype(bool) & (fb < FB_MAX_PX)
        p1 = p1.reshape(-1, 2)
        good &= np.array([not C.in_ui(p) for p in p1])
        scene.active[ids[~good]] = False
        ids = ids[good]
        p1 = p1[good]
        if len(ids) < MIN_TRACKS:
            print('帧 %d 特征不够（%d），停' % (index, len(ids)), flush=True)
            break
        solved, x, unique, has_pulled, err = scene.solve(guess, ids, p1)
        keep = err < max(OUTLIER_PX, 2.5 * np.median(err))
        solved, x, unique, has_pulled, err = scene.solve(solved, ids[keep], p1[keep])
        ids, p1 = ids[keep], p1[keep]
        keep = err < OUTLIER_PX
        scene.apply(x, unique, has_pulled)
        scene.active[:] = False
        scene.active[ids[keep]] = True
        scene.pixels[ids[keep]] = p1[keep]
        previous_cam, cam = cam, solved
        previous_gray = gray
        found = scene.init_silent_plates(cam, C.frame_edge(frame))
        added = scene.reseed(cam, gray)
        time = FIRST_FRAME_TIME + (index - 1) * FRAME_STEP
        kept = ids[keep]
        features = [[int(scene.owner[n]), *scene.local[n].tolist(), float(u), float(v)] for n, (u, v) in zip(kept, p1[keep])]
        ddy = {'%d,%d' % (p['r'], p['k']): float(p['dy'] - scene.base_dy[i]) for i, p in enumerate(scene.plates) if i in set(int(o) for o in scene.owner[scene.active] if o != PULLED)}
        result['f%03d' % index] = dict(t=round(time, 2), rvec=cam[0].tolist(), tvec=cam[1].tolist(), f_px=cam[2], n=int(keep.sum()), rms=float(np.sqrt((err[keep] ** 2).mean())),
                                       pulled=dict(scene.pulled), ddy=ddy, features=features)
        print('f%03d t=%.2f 内点 %d/%d 新增 %d NCC %d 盒子 %d rms %.2f rv=(%.4f,%.4f,%.4f) tv=(%.0f,%.0f,%.0f) 抽出盒 (%.0f,%.0f,%.0f)' % (
            index, time, keep.sum(), len(ids), added, found, len(ddy), result['f%03d' % index]['rms'], *cam[0], *cam[1], scene.pulled['dx'], scene.pulled['dy'], scene.pulled['dz']), flush=True)
        with open(out_path, 'w', encoding='utf-8') as fh:
            json.dump(result, fh, ensure_ascii=False, indent=0)


if __name__ == '__main__':
    main()
