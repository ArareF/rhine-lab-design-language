# 把某一刻的相机、抽出盒和量到的 dy 写成一份和 shots/0026.json 同格式的排布（完整 plates），每块加 dy_source：
# track = 跟踪到的角点，ncc_both / ncc_single / ncc_seed / ncc_static / ncc_screw = 灰度 NCC（两头、一头、整排扫的、整排扫且模板取自静止帧、只看螺丝），interp = 同排沿 k 插值或外推。
# 用法：write_layout.py 帧目录 键 输出.json   例如 write_layout.py $S/seq24/all t24.0 tools/blender/shots/0024.json
#       同时把逐块 dy 写回 path_24_27.json 这一刻的 dy_offset、dy_source（--no-path 不写）
import json
import sys

import numpy as np
import cv2

import path_common as C
import solve_plates as SP

EXTRAP_POINTS = 5   # 外推用最外面几块的直线


def arm_lines(measured):
    """V 形两条臂的直线：以最高（dy 最小）的盒子为顶点，两边各取靠近顶点的几块（不含顶点）。"""
    ks = sorted(measured)
    top = min(ks, key=lambda k: measured[k])
    left = [k for k in ks if k < top][-EXTRAP_POINTS:]
    right = [k for k in ks if k > top][:EXTRAP_POINTS]
    lines = {}
    for name, part in (('left', left), ('right', right)):
        if len(part) >= 2:
            lines[name] = np.polyfit(np.array(part, float), np.array([measured[k] for k in part]), 1)
    return lines


def interpolate_row(ks, measured, reference=None):
    """measured: {k: dy}。两块已知的盒子之间线性插值；如果中间夹着 V 的顶点，用两条臂的上包络（dy 取大的）。
    超出范围用最外面几块的直线外推；一侧一块都没量到时取另一侧的镜像。这一排一块都没有时，借邻排的曲线。"""
    if len(measured) < 2:
        offset = 0.0
        if measured and reference is not None:
            k0 = next(iter(measured))
            offset = measured[k0] - reference[k0]
        return {k: measured.get(k, (reference[k] + offset) if reference is not None else 0.0) for k in ks}
    known = sorted(measured)
    kx = np.array(known, float)
    ky = np.array([measured[k] for k in known])
    lines = arm_lines(measured)
    vertex = None
    if 'left' in lines and 'right' in lines:
        vertex = (lines['right'][1] - lines['left'][1]) / (lines['left'][0] - lines['right'][0])
    result = {}
    for k in ks:
        if k in measured:
            result[k] = measured[k]
        elif kx[0] < k < kx[-1]:
            a, b = kx[kx < k].max(), kx[kx > k].min()
            if vertex is not None and a <= vertex <= b:
                result[k] = float(max(np.polyval(lines['left'], k), np.polyval(lines['right'], k)))
            else:
                result[k] = float(np.interp(k, kx, ky))
        elif k * kx[-1] < 0 and kx[0] * kx[-1] > 0:
            # 这一侧一块都没量到：V 大致左右对称，取另一侧同样 |k| 的值。另一侧也没量到这个 |k| 时，用那一头的直线外推（k 靠近 0 也一样，不能把这一侧量到的直线一路外推到另一侧）
            if kx[0] <= -k <= kx[-1]:
                result[k] = float(np.interp(-k, kx, ky))
            else:
                end = (kx[:EXTRAP_POINTS], ky[:EXTRAP_POINTS]) if -k < kx[0] else (kx[-EXTRAP_POINTS:], ky[-EXTRAP_POINTS:])
                result[k] = float(np.polyval(np.polyfit(end[0], end[1], 1), -k))
        else:
            # 外推：这一头最外面几块的直线
            use = np.argsort(np.abs(kx - k))[:EXTRAP_POINTS]
            if len(use) >= 3:
                slope, intercept = np.polyfit(kx[use], ky[use], 1)
                result[k] = float(slope * k + intercept)
            else:
                result[k] = float(ky[use[0]])
    return result


def build_layout(frames_dir, key, entry, shot, path):
    index = round((entry['time_s'] - 23.84) / 0.04) + 1
    gray = cv2.cvtColor(C.read_image('%s/f%03d.png' % (frames_dir, index)), cv2.COLOR_BGR2GRAY)
    cam = (np.array(entry['rvec'], float), np.array(entry['tvec'], float), float(entry['f_px']))
    # 只把跟踪到的盒子当种子（重跑时 dy_offset 里已经有上次量的）
    sources = entry.get('dy_source', {})
    tracked = {k: v for k, v in entry.get('dy_offset', {}).items() if sources.get(k, 'track') == 'track'}
    solved, removed = SP.solve_key(gray, cam, shot['plates'], tracked, SP.static_source(frames_dir, path, entry['time_s']), entry['pulled'])
    print('量到 %d 块，筛掉 %s' % (len(solved), removed))
    rows = {}
    for (r, k), v in solved.items():
        rows.setdefault(r, {})[k] = v['dy']
    all_ks = sorted(set(p['k'] for p in shot['plates']))
    curves = {}
    for row in (1, 2, 0, 3, -1):
        reference = None
        for other in SP.NEXT_ROW.get(row, ()):
            reference = curves.get(other)
        curves[row] = interpolate_row(all_ks, rows.get(row, {}), reference)
    plates = []
    for p in shot['plates']:
        key_rk = (p['r'], p['k'])
        source = solved[key_rk]['source'] if key_rk in solved else 'interp'
        plates.append(dict(p, dy=curves[p['r']][p['k']], dy_source=source))
    return plates, solved, cam


def main():
    frames_dir, key, out_path = sys.argv[1:4]
    shot = C.load_shot()
    with open(C.PATH_FILE, encoding='utf-8') as fh:
        path = json.load(fh)
    entry = path[key]
    plates, solved, cam = build_layout(frames_dir, key, entry, shot, path)
    layout = dict(frame_s=entry['time_s'], f_px=float(cam[2]), cx=shot['cx'], cy=shot['cy'], rvec=[float(v) for v in cam[0]], tvec=[float(v) for v in cam[1]], pulled=entry['pulled'],
                  pitch=shot['pitch'], row_spacing=shot['row_spacing'], plates=plates)
    with open(out_path, 'w', encoding='utf-8') as fh:
        json.dump(layout, fh, indent=0)
    counts = {}
    for p in plates:
        counts[p['dy_source']] = counts.get(p['dy_source'], 0) + 1
    print('写好', out_path, counts)
    if '--no-path' not in sys.argv:
        base = {(p['r'], p['k']): p for p in shot['plates']}
        entry['dy_offset'] = {'%d,%d' % k: round(float(v['dy'] - base[k]['dy']), 1) for k, v in sorted(solved.items())}
        entry['dy_source'] = {'%d,%d' % k: v['source'] for k, v in sorted(solved.items())}
        with open(C.PATH_FILE, 'w', encoding='utf-8') as fh:
            json.dump(path, fh, ensure_ascii=False, indent=1)


if __name__ == '__main__':
    main()
