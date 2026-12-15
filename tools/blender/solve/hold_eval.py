# 第 4 步：烘焙光摆到别的相机上（Godot）和同一相机的 Cycles 比，只量视角带来的误差。两边都关淡出，都是 26.0s 的排布和光。
# 分区域算亮度差、分格对比度比，按面（端面、板面、顶面、方块）分开算，图集里没有的盒子遮掉并计数。
# 用法：hold_eval.py Godot.png Cycles.png 相机文件.json 键 [--json 输出.json] [--vs 对比图.jpg --crop x0 y0 x1 y1 --zoom 2] [--diff 差值图.jpg]
#   键写 layout 时，相机文件是一份完整排布（shots/0024.json），盒子也按它摆
import json
import os
import sys

import numpy as np
import cv2

import path_common as C

BAKE_META = os.path.join(C.ROOT, 'assets', 'local', 'cassette', 'bake_0026.json')
FACE_NAMES = ('top', 'end', 'front', 'block_top', 'block_front', 'screw', 'screw', 'label')
FACE_GROUPS = dict(top=('top',), end=('end',), front=('front',), block=('block_top', 'block_front'), screw=('screw',))
GRID = (8, 6)
HIGHPASS_SIGMA = 12
MIN_STD = 0.3
MIN_CELL_PIXELS = 2000
ERODE_PX = 2     # 面的标号边界往里缩，边缘对不齐不算在面上
DIFF_GAIN = 6
PULLED_CROP_H = 340


def read(path):
    return C.read_image(path).astype(np.float32)


def face_masks(labels):
    """标号图 → 每个面的掩码（往里缩）。"""
    face_index = labels % 16
    has_plate = labels > 0
    masks = {}
    for group, names in FACE_GROUPS.items():
        mask = np.zeros(labels.shape, bool)
        for i, name in enumerate(FACE_NAMES):
            if name in names:
                mask |= has_plate & (face_index == i)
        masks[group] = mask
    # 同一个面号属于不同盒子时也要有边界：按整张标号图的边界缩
    edge = np.zeros(labels.shape, np.uint8)
    edge[:, 1:] |= (labels[:, 1:] != labels[:, :-1]).astype(np.uint8)
    edge[1:, :] |= (labels[1:, :] != labels[:-1, :]).astype(np.uint8)
    near_edge = cv2.dilate(edge, np.ones((2 * ERODE_PX + 1, 2 * ERODE_PX + 1), np.uint8)) > 0
    return {k: v & ~near_edge for k, v in masks.items()}, near_edge


def stats(d, warm, mask):
    if mask.sum() < 100:
        return None
    v = d[mask]
    return dict(pixels=int(mask.sum()), dL=float(v.mean()), abs_dL=float(np.abs(v).mean()), p5=float(np.percentile(v, 5)), p95=float(np.percentile(v, 95)), rb=float(warm[mask].mean()))


def contrast_ratio(ours, ref, mask):
    """分格的高通标准差比（Godot / Cycles）：每格一个数，返回中值和范围。"""
    high_a = ours - cv2.GaussianBlur(ours, (0, 0), HIGHPASS_SIGMA)
    high_b = ref - cv2.GaussianBlur(ref, (0, 0), HIGHPASS_SIGMA)
    gx, gy = GRID
    H, W = ours.shape
    ratios = []
    for j in range(gy):
        for i in range(gx):
            y0, y1, x0, x1 = j * H // gy, (j + 1) * H // gy, i * W // gx, (i + 1) * W // gx
            m = mask[y0:y1, x0:x1]
            if m.sum() < MIN_CELL_PIXELS:
                continue
            ratios.append(float(high_a[y0:y1, x0:x1][m].std() / max(high_b[y0:y1, x0:x1][m].std(), MIN_STD)))
    if not ratios:
        return None
    return dict(median=float(np.median(ratios)), low=float(np.percentile(ratios, 10)), high=float(np.percentile(ratios, 90)), cells=len(ratios))


def main():
    argv = sys.argv[1:]

    def arg(name, default=None, n=1):
        if name not in argv:
            return default
        i = argv.index(name)
        return argv[i + 1] if n == 1 else argv[i + 1:i + 1 + n]

    godot_path, cycles_path, cam_file, key = argv[:4]
    godot = read(godot_path)
    cycles = read(cycles_path)
    with open(cam_file, encoding='utf-8') as fh:
        entry = json.load(fh)
    # 键是 layout 时，文件是一份完整排布（shots/0024.json），不是相机表
    entry = entry if key == 'layout' else entry[key]
    cam = (np.array(entry['rvec'], float), np.array(entry['tvec'], float), float(entry['f_px']))
    shot = entry if key == 'layout' else C.load_shot()
    with open(BAKE_META, encoding='utf-8') as fh:
        meta = json.load(fh)
    tile = meta['tile_of_plate']
    labels = np.zeros((C.FRAME_H, C.FRAME_W), np.int32)
    C.raster(cam, shot['plates'], labels=labels, pulled=entry['pulled'])
    # 画内但图集里没有的盒子
    missing_mask = np.zeros(labels.shape, bool)
    missing, visible = [], 0
    for plate, t in zip(shot['plates'], tile):
        own = (C.plate_key_index(plate) + 1) * 16
        area = ((labels >= own) & (labels < own + 16))
        if area.sum() > 0:
            visible += 1
            if t < 0:
                missing.append('%d,%d' % (plate['r'], plate['k']))
                missing_mask |= area
    pulled_id = (C.plate_key_index(dict(r=1, k=0)) + 1) * 16
    pulled_mask = (labels >= pulled_id) & (labels < pulled_id + 16)
    any_plate = labels > 0
    masks, near_edge = face_masks(labels)
    valid = ~missing_mask & any_plate
    # 缺的盒子往外扩一点：它的边缘混到旁边
    valid &= ~(cv2.dilate(missing_mask.astype(np.uint8), np.ones((5, 5), np.uint8)) > 0)
    L_g, L_c = godot.mean(axis=2), cycles.mean(axis=2)
    d = L_g - L_c
    warm = (godot[..., 2] - godot[..., 0]) - (cycles[..., 2] - cycles[..., 0])
    array_mask = valid & ~pulled_mask
    # 画面中间：和 cassette-bake 的放大比同一块
    middle = np.zeros(labels.shape, bool)
    middle[200:880, 300:1620] = True
    report = dict(key=key, missing=len(missing), visible=visible, missing_area=float(missing_mask.mean()), missing_list=missing,
                  array=stats(d, warm, array_mask), middle=stats(d, warm, array_mask & middle), pulled=stats(d, warm, valid & pulled_mask),
                  contrast=contrast_ratio(L_g, L_c, array_mask), contrast_middle=contrast_ratio(L_g, L_c, array_mask & middle))
    report['faces'] = {name: stats(d, warm, array_mask & mask) for name, mask in masks.items()}
    report['faces_contrast'] = {name: contrast_ratio(L_g, L_c, array_mask & mask) for name, mask in masks.items() if name in ('end', 'front', 'top')}
    print('%s 画内 %d 块，图集没有 %d 块（占画面 %.1f%%）' % (key, visible, len(missing), 100 * report['missing_area']))
    for name in ('array', 'middle', 'pulled'):
        s = report[name]
        if s:
            print('  %-7s |dL| %.2f  dL %+.2f  P5…P95 %+.1f…%+.1f  R-B差 %+.2f' % (name, s['abs_dL'], s['dL'], s['p5'], s['p95'], s['rb']))
    for name, s in report['faces'].items():
        if s:
            print('  面 %-6s |dL| %.2f  dL %+.2f  P5…P95 %+.1f…%+.1f' % (name, s['abs_dL'], s['dL'], s['p5'], s['p95']))
    c = report['contrast']
    if c:
        print('  分格对比度比 中值 %.2f（P10…P90 %.2f…%.2f，%d 格）；画面中间 %s' % (c['median'], c['low'], c['high'], c['cells'], report['contrast_middle'] and '%.2f（%.2f…%.2f）' % (report['contrast_middle']['median'], report['contrast_middle']['low'], report['contrast_middle']['high'])))
    out_json = arg('--json')
    if out_json:
        with open(out_json, 'w', encoding='utf-8') as fh:
            json.dump(report, fh, ensure_ascii=False, indent=0)
    vs = arg('--vs')
    if vs:
        crop = [int(v) for v in arg('--crop', ['500', '300', '1000', '800'], 4)]
        zoom = float(arg('--zoom', '1.6'))
        x0, y0, x1, y1 = crop
        left = cv2.resize(cycles[y0:y1, x0:x1], None, fx=zoom, fy=zoom, interpolation=cv2.INTER_CUBIC)
        right = cv2.resize(godot[y0:y1, x0:x1], None, fx=zoom, fy=zoom, interpolation=cv2.INTER_CUBIC)
        # 第二行：抽出盒露出来的那一块
        ys, xs = np.nonzero(pulled_mask)
        px0 = max(int(np.percentile(xs, 50)) - (x1 - x0) // 2, 0)
        py0 = max(int(np.percentile(ys, 50)) - PULLED_CROP_H // 2, 0)
        px1, py1 = px0 + (x1 - x0), py0 + PULLED_CROP_H
        left2 = cv2.resize(cycles[py0:py1, px0:px1], None, fx=zoom, fy=zoom, interpolation=cv2.INTER_CUBIC)
        right2 = cv2.resize(godot[py0:py1, px0:px1], None, fx=zoom, fy=zoom, interpolation=cv2.INTER_CUBIC)
        C.write_image(vs, np.clip(np.vstack([np.hstack([left, right]), np.hstack([left2, right2])]), 0, 255).astype(np.uint8))
    diff = arg('--diff')
    if diff:
        vis = np.clip(128 + d * DIFF_GAIN, 0, 255).astype(np.uint8)
        vis[missing_mask] = 0
        C.write_image(diff, cv2.resize(vis, (960, 540), interpolation=cv2.INTER_AREA))


if __name__ == '__main__':
    main()
