# 相机定了以后，逐块量盒子这一刻的 dy（波浪还在动的时刻用，24.0、24.5、25.0），近端（方块）和远端（螺丝）一起量。
# 模板不是合成的：从原片里已经定位的相邻盒子（"供体"，一开始是 track_camera.py 跟踪到的盒子）取一块，按两块盒子的投影差做仿射，
# 沿盒子 y 轴的投影方向做灰度 NCC。灰度 NCC 不怕淡出：淡出压的是对比度，形状还在。
# 近端、远端是同一块刚体的两头，分数相加才找 dy，看得到两头时很难认错；量出的两个 dy 还要一致。
# 只能看到一头的盒子标 single，事后按同排相邻的盒子筛。
# 用法（import 给 write_layout.py 用；单独跑只打印）：solve_plates.py 帧目录 解算.json --keys t24.0,t25.0
import json
import sys

import numpy as np
import cv2

import path_common as C

# 模板范围（盒子上的 PC 范围）
NEAR_PATCH = dict(name='near', x=(30, 360), y=(-50, 170), h=(50, 190))
FAR_PATCH = dict(name='far', x=(2830, 3020), y=(-10, 190), h=(100, 170))
PATCHES = (NEAR_PATCH, FAR_PATCH)
# 大模板对不上时（四周被邻居挡住，和供体不一样）退回只看螺丝的小模板，只在窄范围里用
SCREW_PATCH = dict(name='screw', x=(2870, 2985), y=(45, 150), h=(140, 160))
SCREW_CORR = 0.75
NARROW_PC = 110.0            # 同排有相邻盒子时的搜索范围（±PC）
WIDE_PC = 220.0              # 整排一起扫常数时的范围（±PC）
SEED_CORR = 0.6              # 整排扫完以后，单块接受的相关下限
MAX_GAP = 4                  # 离已解盒子超过这么多个 k 就不接着找了
OUTLIER_NEIGHBORS = 4
GRID_PC = 2.0
PERP_PX = 3                  # 垂直于 y 轴投影方向的容差（像素）
MIN_CORR_ONE = 0.65          # 只看到一头时的相关下限
MIN_CORR_BOTH = 0.5          # 看到两头时每头的相关下限
AGREE_PC = 30.0              # 近端、远端量出的 dy 差多少算一致
MIN_PATCH_STD = 1.0          # 模板太平（灰度标准差太小）量不了
MIN_VISIBLE = 0.2            # 模板范围里这块盒子自己露出来的比例，再少就是被挡住了
OUTLIER_PC = 45.0            # 和同排相邻盒子的中值差这么多，算认错
FRAME_MARGIN = 6
STATIC_KEY = 't25.5'
ROW_ORDER = (1, 2, 0, 3, -1)
NEXT_ROW = {2: (1,), 0: (2, 1), 3: (2,), -1: (0,), 1: ()}    # r=0、r=2 隔着 r=1 对称，量到的同一个 k 差不到 30 PC
MIRROR_DONOR_ROWS = (2, 0)
STATIC_ROWS = (1,)           # 静止帧的模板只给抽出盒那一排的 k<0 用：25.0s 同一帧里没有样子相近的盒子。邻居高度变了以后样子就不像了，所以只在接近静止的时刻用
STATIC_MIN_TIME = 24.9


def corners(spec):
    return [(x, y, h) for x in spec['x'] for y in spec['y'] for h in spec['h']]


def spec_center(spec):
    return (0.5 * (spec['x'][0] + spec['x'][1]), 0.5 * (spec['y'][0] + spec['y'][1]), 0.5 * (spec['h'][0] + spec['h'][1]))


def warp_template(gray, cam, donor, target, spec, source=None):
    """把供体盒子的这块区域，按投影差变到目标盒子的样子。返回模板和它在画面里的范围（目标的预测位置）。
    source = (另一帧的灰度, 那一帧的相机) 时，模板从那一帧取（donor 是那一帧里的位置）。"""
    pts = corners(spec)
    if source is not None:
        gray = source[0]
    src = C.project(source[1] if source is not None else cam, C.plate_points(donor, pts))
    dst = C.project(cam, C.plate_points(target, pts))
    x0, y0 = np.floor(dst.min(axis=0)).astype(int)
    x1, y1 = np.ceil(dst.max(axis=0)).astype(int)
    w, h = int(x1 - x0), int(y1 - y0)
    if w < 8 or h < 8 or w > 400 or h > 400:
        return None
    # 目标 → 供体的仿射（最小二乘）
    A = np.hstack([dst - np.array([x0, y0]), np.ones((len(dst), 1))])
    coef = np.linalg.lstsq(A, src, rcond=None)[0].T
    template = cv2.warpAffine(gray, coef, (w, h), flags=cv2.INTER_LINEAR | cv2.WARP_INVERSE_MAP)
    return template, (x0, y0, x1, y1)


class End:
    """盒子一头的 NCC 图：沿 y 的每个偏移查一个相关值。"""

    def __init__(self, gray, cam, donor, target, spec, range_pc, source=None, labels=None):
        self.ok = False
        t = warp_template(gray, cam, donor, target, spec, source)
        if t is None:
            return
        template, (x0, y0, x1, y1) = t
        if template.std() < MIN_PATCH_STD:
            return
        if labels is not None and 0 <= x0 and 0 <= y0 and x1 < C.FRAME_W and y1 < C.FRAME_H:
            # 这一头被别的盒子挡住了就不量
            own = (C.plate_key_index(target) + 1) * 16
            patch = labels[y0:y1, x0:x1]
            if ((patch >= own) & (patch < own + 16)).mean() < MIN_VISIBLE:
                return
        world = C.plate_points(target, [spec_center(spec)])
        q = C.project(cam, world)[0]
        self.per_pc = (C.project(cam, world + np.array([0.0, 10.0, 0.0]))[0] - q) / 10.0
        rx = int(abs(self.per_pc[0]) * range_pc) + PERP_PX + 1
        ry = int(abs(self.per_pc[1]) * range_pc) + PERP_PX + 1
        # 超出画面的部分裁掉（模板本身要在画面里）
        if x0 < FRAME_MARGIN or y0 < FRAME_MARGIN or x1 >= C.FRAME_W - FRAME_MARGIN or y1 >= C.FRAME_H - FRAME_MARGIN:
            if x0 < 0 or y0 < 0 or x1 >= C.FRAME_W or y1 >= C.FRAME_H:
                # 模板只要有一部分出画，这个位置就量不了，但沿 y 走一段可能进画，这里简单放弃
                return
        left, right = min(rx, x0), min(rx, C.FRAME_W - 1 - x1)
        up, down = min(ry, y0), min(ry, C.FRAME_H - 1 - y1)
        self.res = cv2.matchTemplate(gray[y0 - up:y1 + down, x0 - left:x1 + right], template, cv2.TM_CCOEFF_NORMED)
        self.left, self.up = left, up
        # 容差内取最大：允许垂直于 y 轴差 PERP_PX
        self.dilated = cv2.dilate(self.res, np.ones((2 * PERP_PX + 1, 2 * PERP_PX + 1), np.uint8))
        self.ok = True

    def values(self, offsets):
        """每个 dy 偏移对应的相关值，出界的是 −1。"""
        u = np.round(self.per_pc[0] * offsets).astype(int) + self.left
        v = np.round(self.per_pc[1] * offsets).astype(int) + self.up
        inside = (u >= 0) & (u < self.res.shape[1]) & (v >= 0) & (v < self.res.shape[0])
        out = np.full(offsets.shape, -1.0)
        out[inside] = self.dilated[v[inside], u[inside]]
        return out

    def peak_near(self, offset):
        """offset 附近（容差内）的相关峰，亚像素，返回 (沿 y 的偏移, 垂直残差, 相关)。"""
        u0 = int(round(self.per_pc[0] * offset)) + self.left
        v0 = int(round(self.per_pc[1] * offset)) + self.up
        x0, x1 = max(u0 - PERP_PX, 0), min(u0 + PERP_PX + 1, self.res.shape[1])
        y0, y1 = max(v0 - PERP_PX, 0), min(v0 + PERP_PX + 1, self.res.shape[0])
        if x1 <= x0 or y1 <= y0:
            return None
        sub = self.res[y0:y1, x0:x1]
        _, peak, _, loc = cv2.minMaxLoc(sub)
        loc = (loc[0] + x0, loc[1] + y0)
        sx, sy = C.subpixel(self.res, loc)
        d = np.array([loc[0] - self.left + sx, loc[1] - self.up + sy])
        along = float(self.per_pc @ d / (self.per_pc @ self.per_pc))
        perp = float(np.linalg.norm(d - self.per_pc * along))
        return along, perp, float(peak)


def measure_plate(gray, cam, donor, guess, range_pc, labels=None):
    """返回 dict(dy（相对 guess 的偏移）, near, far, kind)，量不了返回 None。"""
    near = End(gray, cam, donor, guess, NEAR_PATCH, range_pc, labels=labels)
    far = End(gray, cam, donor, guess, FAR_PATCH, range_pc, labels=labels)
    if not near.ok and not far.ok:
        return None
    offsets = np.arange(-range_pc, range_pc + GRID_PC, GRID_PC)
    near_values = near.values(offsets) if near.ok else None
    far_values = far.values(offsets) if far.ok else None
    if near.ok and far.ok:
        both = near_values + far_values
    else:
        both = near_values if near.ok else far_values
    best = offsets[int(np.argmax(both))]
    result = dict(near=None, far=None)
    for name, end in (('near', near), ('far', far)):
        if end.ok:
            peak = end.peak_near(best)
            if peak is not None:
                result[name] = dict(offset=peak[0], perp=peak[1], corr=peak[2])
    n, f = result['near'], result['far']
    if n and f and n['corr'] >= MIN_CORR_BOTH and f['corr'] >= MIN_CORR_BOTH:
        result['agree'] = abs(n['offset'] - f['offset'])
        if result['agree'] <= AGREE_PC:
            w0, w1 = n['corr'], f['corr']
            result['offset'] = (n['offset'] * w0 + f['offset'] * w1) / (w0 + w1)
            result['kind'] = 'both'
            return result
    pick = None
    for end in (n, f):
        if end and end['corr'] >= MIN_CORR_ONE and (pick is None or end['corr'] > pick['corr']):
            pick = end
    if pick is None:
        return None
    result['offset'] = pick['offset']
    result['kind'] = 'single'
    return result


def in_frame(cam, plate):
    q = C.project(cam, C.plate_points(plate, [spec_center(NEAR_PATCH), spec_center(FAR_PATCH)]))
    return any(0 <= a < C.FRAME_W and 0 <= b < C.FRAME_H for a, b in q)


def line_fit(ks, ys):
    if len(ks) == 1:
        return 0.0, float(ys[0])
    slope, intercept = np.polyfit(np.array(ks, float), np.array(ys, float), 1)
    return float(slope), float(intercept)


def solve_key(gray, cam, plates, tracked, static_source=None, pulled=None):
    """plates 是 26.0s 的排布，tracked 是跟踪到的 dy 偏移。返回 {(r, k): dict(dy 绝对值, source, ...)} 和筛掉的盒子。
    static_source = (静止时刻的灰度, 相机)：同一帧里找不到模板的那一侧，从静止的那一帧取这块盒子自己的样子。"""
    base = {(p['r'], p['k']): p for p in plates}
    solved = {}
    for key, value in tracked.items():
        r, k = (int(a) for a in key.split(','))
        solved[(r, k)] = dict(dy=base[(r, k)]['dy'] + value, source='track')

    def plate_at(key, dy):
        return dict(base[key], dy=dy)

    def current_labels():
        """按现在的估计画一张标号图，用来判断哪一头被挡住。没解的盒子取同排最近已解盒子的偏移。"""
        placed = []
        for key, p in base.items():
            if key in solved:
                placed.append(plate_at(key, solved[key]['dy']))
                continue
            near = [q for q in solved if q[0] == key[0]]
            offset = 0.0
            if near:
                q = min(near, key=lambda a: abs(a[1] - key[1]))
                offset = solved[q]['dy'] - base[q]['dy']
            placed.append(plate_at(key, p['dy'] + offset))
        labels = np.zeros((C.FRAME_H, C.FRAME_W), np.int32)
        C.raster(cam, placed, labels=labels, pulled=pulled)
        return labels

    def seed_row_static(row, side):
        """这一排这一侧同一帧里找不到模板：从静止的那一帧取这块盒子自己的样子。假设和同排另一侧（镜像）差一个常数，一起扫。"""
        ends = {}
        for (r, k) in base:
            if r != row or k * side <= 0:
                continue
            guess_dy = curve(row, -side, -k) if side_of(row, -side) else base[(r, k)]['dy']
            guess = plate_at((r, k), guess_dy)
            if not in_frame(cam, guess):
                continue
            near = End(gray, cam, base[(r, k)], guess, NEAR_PATCH, WIDE_PC, source=static_source)
            far = End(gray, cam, base[(r, k)], guess, FAR_PATCH, WIDE_PC, source=static_source)
            if near.ok or far.ok:
                ends[k] = (guess_dy, near, far)
        if not ends:
            return 0
        offsets = np.arange(-WIDE_PC, WIDE_PC + GRID_PC, GRID_PC)
        total = np.zeros_like(offsets)
        for _, near, far in ends.values():
            total += np.mean([e.values(offsets) for e in (near, far) if e.ok], axis=0)
        best = offsets[int(np.argmax(total))]
        added = 0
        for k, (guess_dy, near, far) in ends.items():
            peaks = [e.peak_near(best) for e in (near, far) if e.ok]
            peaks = [p for p in peaks if p is not None and p[2] >= SEED_CORR]
            if peaks:
                solved[(row, k)] = dict(dy=guess_dy + max(peaks, key=lambda p: p[2])[0], source='ncc_static')
                added += 1
        print('      扫 r%d 侧%+d（静止帧的模板）：常数 %.0f PC，%d 块' % (row, side, best, added))
        return added

    def side_of(row, side):
        return sorted(k for (r, k) in solved if r == row and k * side > 0)

    def curve(row, side, k):
        """某一排某一侧的高度曲线在 k 处的值：取最近的三块外推。"""
        ks = sorted(side_of(row, side), key=lambda a: abs(a - k))[:3]
        slope, intercept = line_fit(ks, [solved[(row, a)]['dy'] for a in ks])
        return slope * k + intercept

    def seed_row(row, side, ref_row, mirror=False):
        """这一排这一侧还没有任何盒子：假设和邻排（mirror 时是同排另一侧，V 大致左右对称）差一个常数 A，所有盒子一起扫 A。
        模板都从 ref_row 同一侧的盒子取。"""
        ends = {}
        for (r, k) in base:
            if r != row or k * side <= 0:
                continue
            donor = (ref_row, min(side_of(ref_row, side), key=lambda a: abs(a - k)))
            guess = plate_at((r, k), curve(row, -side, -k) if mirror else curve(ref_row, side, k))
            if not in_frame(cam, guess):
                continue
            donor_plate = plate_at(donor, solved[donor]['dy'])
            near = End(gray, cam, donor_plate, guess, NEAR_PATCH, WIDE_PC)
            far = End(gray, cam, donor_plate, guess, FAR_PATCH, WIDE_PC)
            if near.ok or far.ok:
                ends[k] = (guess['dy'], near, far)
        if not ends:
            return 0
        offsets = np.arange(-WIDE_PC, WIDE_PC + GRID_PC, GRID_PC)
        total = np.zeros_like(offsets)
        for _, near, far in ends.values():
            values = [e.values(offsets) for e in (near, far) if e.ok]
            total += np.mean(values, axis=0)
        best = offsets[int(np.argmax(total))]
        added = 0
        for k, (guess_dy, near, far) in ends.items():
            peaks = [e.peak_near(best) for e in (near, far) if e.ok]
            peaks = [p for p in peaks if p is not None and p[2] >= SEED_CORR]
            if peaks:
                top = max(peaks, key=lambda p: p[2])
                solved[(row, k)] = dict(dy=guess_dy + top[0], source='ncc_seed')
                added += 1
        print('      扫 r%d 侧%+d（参考 r%d）：常数 %.0f PC，%d 块' % (row, side, ref_row, best, added))
        return added

    # 走两遍：第一遍时前面几排的 k<0 还没解，遮挡判断不准，第二遍补上
    for row in ROW_ORDER + ROW_ORDER:
        for side in (1, -1):
            if not side_of(row, side) and static_source is not None and row in STATIC_ROWS:
                seed_row_static(row, side)
            if not side_of(row, side):
                for ref_row in NEXT_ROW.get(row, ()):
                    if side_of(ref_row, side):
                        seed_row(row, side, ref_row)
                        break
                else:
                    if side_of(row, -side):
                        for ref_row in MIRROR_DONOR_ROWS:
                            if ref_row != row and side_of(ref_row, side):
                                seed_row(row, side, ref_row, mirror=True)
                                break
            labels = current_labels()
            tried = set()
            while side_of(row, side):
                # 离已解盒子最近的未解盒子
                todo = [k for (r, k) in base if r == row and k * side > 0 and (r, k) not in solved and k not in tried]
                if not todo:
                    break
                done = side_of(row, side)
                k = min(todo, key=lambda a: (min(abs(a - b) for b in done), abs(a)))
                tried.add(k)
                if min(abs(k - b) for b in done) > MAX_GAP:
                    break
                key = (row, k)
                guess_dy = curve(row, side, k)
                guess = plate_at(key, guess_dy)
                if not in_frame(cam, guess):
                    continue
                donor = (row, min(done, key=lambda a: abs(a - k)))
                m = measure_plate(gray, cam, plate_at(donor, solved[donor]['dy']), guess, NARROW_PC, labels=labels)
                if m is not None:
                    solved[key] = dict(dy=guess_dy + m['offset'], source='ncc_' + m['kind'], near=m['near'], far=m['far'], agree=m.get('agree'))
                else:
                    end = End(gray, cam, plate_at(donor, solved[donor]['dy']), guess, SCREW_PATCH, NARROW_PC, labels=labels)
                    if end.ok:
                        offsets = np.arange(-NARROW_PC, NARROW_PC + GRID_PC, GRID_PC)
                        peak = end.peak_near(offsets[int(np.argmax(end.values(offsets)))])
                        if peak is not None and peak[2] >= SCREW_CORR:
                            solved[key] = dict(dy=guess_dy + peak[0], source='ncc_screw', near=None, far=dict(offset=peak[0], perp=peak[1], corr=peak[2]))
        # k = 0 的盒子（r=1 是抽出盒，不在排布里）：两边解完以后量，供体用 k=±1，预测取平均
        key = (row, 0)
        if key in base and key not in solved:
            neighbors = [(row, s) for s in (1, -1) if (row, s) in solved]
            if neighbors:
                guess_dy = float(np.mean([solved[q]['dy'] for q in neighbors]))
                guess = plate_at(key, guess_dy)
                if in_frame(cam, guess):
                    m = measure_plate(gray, cam, plate_at(neighbors[0], solved[neighbors[0]]['dy']), guess, NARROW_PC * 2)
                    if m is not None:
                        solved[key] = dict(dy=guess_dy + m['offset'], source='ncc_' + m['kind'], near=m['near'], far=m['far'], agree=m.get('agree'))
    # 筛：和同排同侧相邻盒子外推的值差太多的（不动跟踪来的）。V 的顶点附近放宽
    removed = []
    for row in set(k[0] for k in solved):
        for side in (1, -1):
            ks = side_of(row, side)
            for k in ks:
                if solved[(row, k)]['source'] == 'track':
                    continue
                others = sorted([a for a in ks if a != k], key=lambda a: abs(a - k))[:OUTLIER_NEIGHBORS]
                if len(others) < 2:
                    continue
                slope, intercept = line_fit(others, [solved[(row, a)]['dy'] for a in others])
                limit = OUTLIER_PC * (2.0 if abs(k) <= 2 else 1.0)
                if abs(slope * k + intercept - solved[(row, k)]['dy']) > limit:
                    removed.append((row, k))
        # k = 0 按 k=±1…±3 两条臂筛
        if (row, 0) in solved and solved[(row, 0)]['source'] != 'track':
            arms = []
            for side in (1, -1):
                others = sorted(side_of(row, side), key=abs)[:3]
                if len(others) >= 2:
                    slope, intercept = line_fit(others, [solved[(row, a)]['dy'] for a in others])
                    arms.append(intercept)
            if arms and abs(max(arms) - solved[(row, 0)]['dy']) > OUTLIER_PC * 2:
                removed.append((row, 0))
    for key in removed:
        solved.pop(key, None)
    return solved, removed


def static_source(frames_dir, path, time):
    """静止时刻（25.52s）的灰度和相机；离静止太远的时刻不用。"""
    if time < STATIC_MIN_TIME:
        return None
    entry = path[STATIC_KEY]
    index = round((entry['time_s'] - 23.84) / 0.04) + 1
    gray = cv2.cvtColor(C.read_image('%s/f%03d.png' % (frames_dir, index)), cv2.COLOR_BGR2GRAY)
    return gray, (np.array(entry['rvec'], float), np.array(entry['tvec'], float), float(entry['f_px']))


def row_table(solved, base):
    """每排的 (k, dy 绝对值, 相对 26.0s 的偏移, 来源)。"""
    rows = {}
    for (r, k), v in solved.items():
        rows.setdefault(r, []).append((k, v['dy'], v['dy'] - base[(r, k)]['dy'], v['source']))
    return {r: sorted(items) for r, items in rows.items()}


def main():
    frames_dir, path_file = sys.argv[1:3]
    keys = sys.argv[sys.argv.index('--keys') + 1].split(',') if '--keys' in sys.argv else None
    shot = C.load_shot()
    base = {(p['r'], p['k']): p for p in shot['plates']}
    with open(path_file, encoding='utf-8') as fh:
        path = json.load(fh)
    for key, entry in path.items():
        if keys is not None and key not in keys:
            continue
        index = round((entry['time_s'] - 23.84) / 0.04) + 1
        gray = cv2.cvtColor(C.read_image('%s/f%03d.png' % (frames_dir, index)), cv2.COLOR_BGR2GRAY)
        cam = (np.array(entry['rvec'], float), np.array(entry['tvec'], float), float(entry['f_px']))
        sources = entry.get('dy_source', {})
        tracked = {k: v for k, v in entry.get('dy_offset', {}).items() if sources.get(k, 'track') == 'track'}
        solved, removed = solve_key(gray, cam, shot['plates'], tracked, static_source(frames_dir, path, entry['time_s']), entry['pulled'])
        print('== %s：量到 %d 块（筛掉 %d）' % (key, len(solved), len(removed)))
        both = [v for v in solved.values() if v['source'] == 'ncc_both']
        if both:
            print('   两头都量到 %d 块，dy 差中值 %.1f PC' % (len(both), np.median([v['agree'] for v in both])))
        for r, items in sorted(row_table(solved, base).items()):
            print('   r%2d ' % r + ' '.join('%d:%.0f%s' % (k, dy, {'track': '', 'ncc_both': '', 'ncc_single': '?', 'ncc_seed': '~', 'ncc_screw': '.', 'ncc_static': '^'}[src]) for k, dy, _, src in items))
        print('   筛掉', removed)


if __name__ == '__main__':
    main()
