# 24–27s 各时刻的相机、抽出盒和每块盒子的偏移，写 shots/path_24_27.json（方案和结论见 docs/lab-notes/array-0024.md）。
# 先跑 track_camera.py（往回、往后各一遍，联合和 --static 各一遍），这里取关键帧，再用全部盒子的边缘 NCC 量残差。
# 用法：solve_path.py 帧目录 联合往回.json 联合往后.json 静止往回.json 静止往后.json [--write]
import json
import sys

import numpy as np
import cv2
from scipy.optimize import least_squares

import path_common as C

# 键 → 帧号（f001 = 23.84s）。-ss 24.5 取到的是 24.52s 那一帧，25.5、26.5 同理，所以键是名义时刻
KEY_FRAMES = {'t24.0': 5, 't24.5': 18, 't25.0': 30, 't25.5': 43, 't26.0': 55, 't26.5': 68, 't27.0': 80}
FRAME_TIME = {k: 23.84 + (i - 1) * 0.04 for k, i in KEY_FRAMES.items()}
# 这个时刻以后阵列是静止的（残差和 26.0s 同一水平），相机用只解相机的结果
STATIC_FROM = 25.5
F_SCAN = (4000, 5000, 6000, 6500, 7000, 7172.28, 7500, 8000, 9000, 10000, 12000)
NCC_RADIUS = 8
NCC_MIN_CORR = 0.45
STATIC_NCC_RADIUS = 30
PULLED_OWNER = -1


def camera_of(entry):
    return np.array(entry['rvec'], float), np.array(entry['tvec'], float), float(entry['f_px'])


def measure(cam, plates, pulled, frame_e, radius=NCC_RADIUS):
    """全部盒子的窗口都量一次：(盒子序号, 窗口名, du, dv, corr)。同时数画内、看得到的盒子。"""
    labels = np.zeros((C.FRAME_H, C.FRAME_W), np.int32)
    model_e = C.edge(C.raster(cam, plates, labels=labels, pulled=pulled))
    result = []
    visible = 0
    for i, plate in enumerate(plates):
        own = (C.plate_key_index(plate) + 1) * 16
        seen = False
        for window in C.WINDOWS:
            q = C.project(cam, C.plate_points(plate, [window['anchor']]))[0]
            xi, yi = int(q[0]), int(q[1])
            if not (0 <= xi < C.FRAME_W and 0 <= yi < C.FRAME_H):
                continue
            x0, y0, x1, y1 = C.window_box(cam, plate, window)
            x0, y0, x1, y1 = max(x0, 0), max(y0, 0), min(x1, C.FRAME_W), min(y1, C.FRAME_H)
            patch = labels[y0:y1, x0:x1]
            if ((patch >= own) & (patch < own + 16)).mean() < 0.1:
                continue
            seen = True
            m = C.match_plate(cam, plate, window, frame_e, model_e, radius, NCC_MIN_CORR)
            if m is not None:
                result.append((i, window['name'], m[0], m[1], m[2]))
        visible += seen
    return result, visible


def summarize(obs, visible):
    if not obs:
        return dict(windows=0, plates=0, visible=visible)
    du = np.array([o[2] for o in obs])
    dv = np.array([o[3] for o in obs])
    d = np.hypot(du, dv)
    return dict(windows=len(obs), plates=len(set(o[0] for o in obs)), visible=visible, mean_du=float(np.abs(du).mean()), mean_dv=float(np.abs(dv).mean()), med_du=float(np.median(np.abs(du))), med_dv=float(np.median(np.abs(dv))),
                p95=float(np.percentile(d, 95)), max=float(d.max()), over3=float((d > 3).mean()), corr=float(np.median([o[4] for o in obs])))


def fmt(s):
    if s['windows'] == 0:
        return '没有量到（看得到的盒子 %d）' % s['visible']
    return '窗口 %d、盒子 %d/%d、|du| 均值 %.2f、|dv| 均值 %.2f、中值 %.2f/%.2f、P95 %.1f、最大 %.1f、>3px %.0f%%、corr %.2f' % (
        s['windows'], s['plates'], s['visible'], s['mean_du'], s['mean_dv'], s['med_du'], s['med_dv'], s['p95'], s['max'], 100 * s['over3'], s['corr'])


def features_of(entry, plates):
    """跟踪特征：盒子序号、世界坐标（按 26.0s 的排布）、像素。"""
    rows = entry['features']
    owner = np.array([a[0] for a in rows])
    local = np.array([a[1:4] for a in rows], float)
    pixels = np.array([a[4:6] for a in rows], float)
    return owner, local, pixels


def f_scan(entry, plates, static):
    """同一批跟踪特征，焦距换一个重新解。static 时盒子不动；否则每块盒子一个 dy。抽出盒的特征不用。"""
    owner, local, pixels = features_of(entry, plates)
    sel = owner != PULLED_OWNER
    owner, local, pixels = owner[sel], local[sel], pixels[sel]
    unique = sorted(set(owner.tolist()))
    index = np.array([unique.index(o) for o in owner])
    dx = np.array([plates[o]['dx'] for o in owner])
    dy = np.array([plates[o]['dy'] for o in owner])
    dz = np.array([plates[o]['dz'] for o in owner])
    if not static:
        dy = dy + np.array([entry['ddy'].get('%d,%d' % (plates[o]['r'], plates[o]['k']), 0.0) for o in owner])
    world = np.stack([local[:, 0] + dx, local[:, 1] + dy, -local[:, 2] + dz], axis=1)
    rv0, tv0, f0 = camera_of(entry)
    out = []
    for f in F_SCAN:
        scale = f / f0
        m = 0 if static else len(unique)

        def residual(x):
            w = world.copy()
            if m:
                w[:, 1] += x[6:][index]
            r = (C.project((x[:3], x[3:6], f), w) - pixels).ravel()
            return np.concatenate([r, 0.003 * x[6:]])

        x0 = np.zeros(6 + m)
        x0[:3], x0[3:6] = rv0, tv0 * np.array([1.0, 1.0, scale])
        res = least_squares(residual, x0, loss='soft_l1', f_scale=1.0, x_scale=np.concatenate([[1e-3, 1e-3, 1e-3, 3.0, 3.0, 30.0], np.full(m, 3.0)]), max_nfev=40)
        err = res.fun[:2 * len(world)].reshape(-1, 2)
        out.append((f, float(np.sqrt((err ** 2).sum(axis=1).mean()))))
    return out


def pulled_fit(entry, cam, root_pulled):
    """相机定了以后解抽出盒：平移（三个数）、只沿 y 的一个数，再放开转动看它自己转了没有。"""
    owner, local, pixels = features_of(entry, [])
    sel = owner == PULLED_OWNER
    if sel.sum() < 4:
        return None
    local, pixels = local[sel], pixels[sel]

    def residual_translate(x):
        world = np.stack([local[:, 0] + x[0], local[:, 1] + x[1], -local[:, 2] + x[2]], axis=1)
        return (C.project(cam, world) - pixels).ravel()

    p0 = entry['pulled']
    x0 = np.array([p0['dx'], p0['dy'], p0['dz']])
    res = least_squares(residual_translate, x0, loss='soft_l1', f_scale=1.0, x_scale=np.array([3.0, 3.0, 3.0]))
    rms = float(np.sqrt((res.fun ** 2).sum() * 2 / len(res.fun)))

    # 只动 y：dx、dz 用 26.0s 的（放开时沿视线方向只差 ±30 PC，是噪声）
    def residual_y(x):
        world = np.stack([local[:, 0] + root_pulled['dx'], local[:, 1] + x[0], -local[:, 2] + root_pulled['dz']], axis=1)
        return (C.project(cam, world) - pixels).ravel()

    res_y = least_squares(residual_y, np.array([p0['dy']]), loss='soft_l1', f_scale=1.0, x_scale=np.array([3.0]))
    rms_y = float(np.sqrt((res_y.fun ** 2).sum() * 2 / len(res_y.fun)))
    # 放开转动：盒子自己的 rvec、tvec，和阵列的相机比转角
    world_box = np.stack([local[:, 0], local[:, 1], -local[:, 2]], axis=1)
    R, _ = cv2.Rodrigues(cam[0])
    t_box = cam[1] + R @ res.x

    def residual_free(x):
        return (C.project((x[:3], x[3:6], cam[2]), world_box) - pixels).ravel()

    res2 = least_squares(residual_free, np.concatenate([cam[0], t_box]), loss='soft_l1', f_scale=1.0, x_scale=np.array([1e-3, 1e-3, 1e-3, 3.0, 3.0, 30.0]))
    return dict(n=int(sel.sum()), dx=float(res.x[0]), dy=float(res.x[1]), dz=float(res.x[2]), rms=rms, dy_only=float(res_y.x[0]), rms_y=rms_y, free_rvec=res2.x[:3].tolist(), free_tvec=res2.x[3:6].tolist(),
                free_rms=float(np.sqrt((res2.fun ** 2).sum() * 2 / len(res2.fun))), free_angle=C.rotation_between(res2.x[:3], cam[0]))


def holdout_27():
    with open(C.os.path.join(C.ROOT, 'tools', 'blender', 'shots', 'holdout.json'), encoding='utf-8') as fh:
        return json.load(fh)['27']


def odd_slope(ddy):
    """每排偏移里和 k 成正比的部分（PC / k）：相机绕世界 x 轴的转动和它分不开，波浪左右对称时它应该是 0。"""
    slopes = {}
    rows = {}
    for key, value in ddy.items():
        r, k = key.split(',')
        rows.setdefault(int(r), []).append((int(k), value))
    for r, items in rows.items():
        ks = np.array([a for a, _ in items], float)
        vs = np.array([b for _, b in items], float)
        if ks.min() <= -3 and ks.max() >= 3:
            A = np.stack([np.ones_like(ks), np.abs(ks), ks], axis=1)
            coef = np.linalg.lstsq(A, vs, rcond=None)[0]
            slopes[r] = float(coef[2])
    return slopes


def main():
    frames_dir, joint_back_path, joint_fwd_path, static_back_path, static_fwd_path = sys.argv[1:6]
    write = '--write' in sys.argv
    tracks = {}
    for path in (joint_back_path, joint_fwd_path):
        with open(path, encoding='utf-8') as fh:
            tracks.update(json.load(fh))
    static_tracks = {}
    for path in (static_back_path, static_fwd_path):
        with open(path, encoding='utf-8') as fh:
            static_tracks.update(json.load(fh))
    shot = C.load_shot()
    plates = shot['plates']
    root_cam = camera_of(shot)
    root_pulled = shot['pulled']
    # 基准：26.0s，shots/0026.json 的解，同一个工具量
    output = {}
    for key, index in KEY_FRAMES.items():
        name = 'f%03d' % index
        frame = C.read_image('%s/%s.png' % (frames_dir, name))
        frame_e = C.frame_edge(frame)
        time = FRAME_TIME[key]
        print('== %s（%.2fs，%s）' % (key, time, name))
        if key == 't26.0':
            cam = root_cam
            pulled = root_pulled
            entry = tracks['f%03d' % (index + 1)]    # 跟踪从这一帧开始，它自己没有特征，f 扫描用下一帧
            static_entry = static_tracks['f%03d' % (index + 1)]
            joint_cam = cam
        else:
            entry = tracks[name]
            static_entry = static_tracks[name]
            joint_cam = camera_of(entry)
            cam = camera_of(static_entry) if time >= STATIC_FROM else joint_cam
            pulled = entry['pulled']
        # 静止的排布：全部盒子的残差
        obs, visible = measure(cam, plates, pulled, frame_e, radius=STATIC_NCC_RADIUS if time < STATIC_FROM else NCC_RADIUS)
        s_static = summarize(obs, visible)
        print('静止排布：', fmt(s_static))
        s_offset = None
        record = dict(rvec=[float(v) for v in cam[0]], tvec=[float(v) for v in cam[1]], f_px=float(cam[2]), time_s=round(time, 2))
        if time < STATIC_FROM:
            moved = C.apply_offsets(plates, entry['ddy'])
            obs, visible = measure(joint_cam, moved, pulled, frame_e)
            s_offset = summarize(obs, visible)
            print('每块加 dy：', fmt(s_offset))
            print('奇对称斜率（PC/k，绕 x 轴转动的等效）：', {r: round(v, 1) for r, v in odd_slope(entry['ddy']).items()})
            record['dy_offset'] = {k: round(float(v), 1) for k, v in entry['ddy'].items()}
            record['dy_source'] = {k: 'track' for k in entry['ddy']}
        print('跟踪 rms：联合 %.2f（%d 点），只解相机 %.2f（%d 点）' % (entry['rms'], entry['n'], static_entry['rms'], static_entry['n']))
        print('两种解的相机差 %.2f°' % C.rotation_between(camera_of(entry)[0], camera_of(static_entry)[0]))
        print('焦距扫描 rms：', ' '.join('%g:%.3f' % a for a in f_scan(entry if time < STATIC_FROM else static_entry, plates, time >= STATIC_FROM)))
        fit = pulled_fit(entry, cam, root_pulled)
        if fit:
            print('抽出盒：n %d 放开平移 (dx %.0f, dy %.0f, dz %.0f) rms %.2f；只动 y：dy %.0f rms %.2f；放开转动 rms %.2f，相对阵列转了 %.2f°' % (
                fit['n'], fit['dx'], fit['dy'], fit['dz'], fit['rms'], fit['dy_only'], fit['rms_y'], fit['free_rms'], fit['free_angle']))
            if key == 't27.0':
                hold = holdout_27()
                print('  和 holdout.json 的 27 比：转角差 %.2f°，放开转动的解和它的差 %.2f°；holdout 的相机换算到阵列相机的抽出盒平移（dx,dy,dz）= %s' % (
                    C.rotation_between(hold['rvec'], cam[0]), C.rotation_between(hold['rvec'], fit['free_rvec']),
                    np.round(cv2.Rodrigues(cam[0])[0].T @ (np.array(hold['tvec']) - np.asarray(cam[1])), 0).tolist()))
            if key != 't26.0':
                pulled = dict(dx=root_pulled['dx'], dy=fit['dy_only'], dz=root_pulled['dz'])
        record['pulled'] = dict(dx=float(pulled['dx']), dy=float(pulled['dy']), dz=float(pulled['dz']))
        record['fit_note'] = dict(static_layout=s_static, with_offsets=s_offset, pulled=fit)
        output[key] = record
    if write:
        final = {}
        for key, record in output.items():
            clean = {k: v for k, v in record.items() if k != 'fit_note'}
            final[key] = clean
        with open(C.PATH_FILE, 'w', encoding='utf-8') as fh:
            json.dump(final, fh, ensure_ascii=False, indent=1)
        print('写好', C.PATH_FILE)
        # 每一帧跟踪到的相机、抽出盒和 dy：只存数据（往后做运动用）。STATIC_FROM 以后阵列静止，相机用只解相机的结果，不存 dy
        frames = {}
        for name in sorted(set(tracks) | set(static_tracks)):
            joint = tracks.get(name)
            alone = static_tracks.get(name)
            time = (joint or alone)['t']
            use = alone if time >= STATIC_FROM and alone else joint
            if use is None:
                continue
            item = dict(t=time, rvec=use['rvec'], tvec=use['tvec'], f_px=use['f_px'], pulled=(joint or alone)['pulled'], n=use['n'], rms=round(use['rms'], 3))
            if time < STATIC_FROM and joint:
                item['dy_offset'] = {k: round(float(v), 1) for k, v in joint['ddy'].items()}
            frames[name] = item
        # 跟踪从 26.0s 开始，这一帧自己就是 0026.json 的解
        frames['f%03d' % KEY_FRAMES['t26.0']] = dict(t=26.0, rvec=shot['rvec'], tvec=shot['tvec'], f_px=shot['f_px'], pulled=root_pulled, n=0, rms=0.0)
        frames = {k: frames[k] for k in sorted(frames)}
        with open(C.PATH_FRAMES_FILE, 'w', encoding='utf-8') as fh:
            json.dump(frames, fh, ensure_ascii=False, indent=0)
        print('写好', C.PATH_FRAMES_FILE, len(frames), '帧')


if __name__ == '__main__':
    main()
