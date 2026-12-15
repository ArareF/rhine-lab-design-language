# 波浪还在动的时刻（24.0、24.5、25.0），跟踪到的盒子集中在画面中间，相机有一点系统误差（离得远的盒子垂直方向差几个像素）。
# 排布量完以后，用全部盒子的边缘 NCC 残差加跟踪特征，再解一次相机和每块的 dy。结果写回 path_24_27.json 这一刻。
# 用法：refine_key.py 帧目录 键 排布.json 联合跟踪.json [--write] [--polish]
#   流程：write_layout.py → refine_key.py --write（定相机）→ write_layout.py（新相机下重量）→ refine_key.py --write --polish（dy 收尾，写回排布）
import json
import sys

import numpy as np
from scipy.optimize import least_squares

import path_common as C
import solve_path as SP

ROUNDS = 3
PRIOR_PX_PER_PC = 0.003
SOFT_L1_PX = 1.0


def main():
    frames_dir, key, layout_path, track_path = sys.argv[1:5]
    with open(C.PATH_FILE, encoding='utf-8') as fh:
        path = json.load(fh)
    entry = path[key]
    with open(layout_path, encoding='utf-8') as fh:
        layout = json.load(fh)
    with open(track_path, encoding='utf-8') as fh:
        track = json.load(fh)['f%03d' % SP.KEY_FRAMES[key]]
    plates = [dict(p) for p in layout['plates']]
    index_of = {(p['r'], p['k']): i for i, p in enumerate(plates)}
    frame_e = C.frame_edge(C.read_image('%s/f%03d.png' % (frames_dir, SP.KEY_FRAMES[key])))
    cam = (np.array(entry['rvec'], float), np.array(entry['tvec'], float), float(entry['f_px']))
    start = cam
    shot = C.load_shot()
    base_plates = shot['plates']
    # 跟踪特征：盒子序号（0026.json 的顺序和排布文件一样）
    feats = [a for a in track['features'] if a[0] >= 0]
    feat_owner = np.array([a[0] for a in feats])
    feat_local = np.array([a[1:4] for a in feats], float)
    feat_pixels = np.array([a[4:6] for a in feats], float)
    for round_index in range(ROUNDS):
        obs, visible = SP.measure(cam, plates, entry['pulled'], frame_e)
        before = SP.summarize(obs, visible)
        owners, world, target = [], [], []
        windows = {w['name']: w for w in C.WINDOWS}
        for i, name, du, dv, corr in obs:
            w = C.plate_points(plates[i], [windows[name]['anchor']])[0]
            q = C.project(cam, [w])[0]
            owners.append(i)
            world.append(w)
            target.append(q + np.array([du, dv]))
        for owner, local, pixel in zip(feat_owner, feat_local, feat_pixels):
            p = plates[owner]
            owners.append(owner)
            world.append((local[0] + p['dx'], local[1] + p['dy'], -local[2] + p['dz']))
            target.append(pixel)
        owners = np.array(owners)
        world = np.array(world, float)
        target = np.array(target, float)
        unique = sorted(set(owners.tolist()))
        param = np.array([unique.index(o) for o in owners])

        def residual(x):
            w = world.copy()
            w[:, 1] += x[6:][param]
            return np.concatenate([(C.project((x[:3], x[3:6], cam[2]), w) - target).ravel(), PRIOR_PX_PER_PC * x[6:]])

        x0 = np.concatenate([cam[0], cam[1], np.zeros(len(unique))])
        scale = np.concatenate([[1e-3, 1e-3, 1e-3, 3.0, 3.0, 30.0], np.full(len(unique), 3.0)])
        res = least_squares(residual, x0, loss='soft_l1', f_scale=SOFT_L1_PX, x_scale=scale, max_nfev=40)
        cam = (res.x[:3], res.x[3:6], cam[2])
        for n, o in enumerate(unique):
            plates[o]['dy'] += res.x[6 + n]
        print('第 %d 轮 前：%s；这一轮相机转了 %.3f°，dy 改动中值 %.1f PC' % (round_index + 1, SP.fmt(before), C.rotation_between(x0[:3], cam[0]), np.median(np.abs(res.x[6:]))))
    obs, visible = SP.measure(cam, plates, entry['pulled'], frame_e)
    print('最后：%s' % SP.fmt(SP.summarize(obs, visible)))
    probe = C.plate_points(base_plates[index_of[(2, 3)]], C.ANCHORS)
    print('相对跟踪的相机：转了 %.3f°；(2,3) 这块投影平均差 %.2f px' % (C.rotation_between(start[0], cam[0]), np.linalg.norm(C.project(start, probe) - C.project(cam, probe), axis=1).mean()))
    if '--write' in sys.argv:
        entry['rvec'], entry['tvec'] = [float(v) for v in cam[0]], [float(v) for v in cam[1]]
        # 相机和跟踪到的盒子的 dy 写回；别的盒子由 write_layout.py 在新相机下重量
        sources = entry.get('dy_source', {})
        for k in list(entry.get('dy_offset', {})):
            if sources.get(k, 'track') == 'track':
                r, kk = (int(a) for a in k.split(','))
                i = index_of[(r, kk)]
                entry['dy_offset'][k] = round(float(plates[i]['dy'] - base_plates[i]['dy']), 1)
        if '--polish' in sys.argv:
            # 最后一道：排布文件和解算文件里量到的盒子都用这里解出的 dy（边缘 NCC + 跟踪特征），相机也写进排布文件
            for k in list(entry.get('dy_offset', {})):
                r, kk = (int(a) for a in k.split(','))
                i = index_of[(r, kk)]
                entry['dy_offset'][k] = round(float(plates[i]['dy'] - base_plates[i]['dy']), 1)
            layout['rvec'], layout['tvec'] = entry['rvec'], entry['tvec']
            layout['plates'] = plates
            with open(layout_path, 'w', encoding='utf-8') as fh:
                json.dump(layout, fh, indent=0)
            print('写回', layout_path)
        with open(C.PATH_FILE, 'w', encoding='utf-8') as fh:
            json.dump(path, fh, ensure_ascii=False, indent=1)
        print('写回', C.PATH_FILE)


if __name__ == '__main__':
    main()
