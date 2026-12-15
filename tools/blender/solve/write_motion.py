# 写 shots/motion_24_27.json：23.84–28.2s 连续镜头的唯一来源（方案和记录见 docs/lab-notes/array-motion.md）。
# 根上和 shots/0026.json 同格式（ArchiveArray 可以直接读，世界原点是 26.0s 的抽出盒），多 t0、dt、frames：逐帧的相机、抽出盒、全部盒子的 dy。plates 比 0026.json 多了 k<−20 的（EXTRA_PLATES）。
# 先跑 track_camera.py（联合往回、--static 往回、--static 往后，帧号到 --end），这里做三件事：
#   相机：跟踪的去噪（不磨掉缓入缓出），绕 x、z 的小转角按比例定（联合解时它和 dy 分不开，会跳），再用平滑修正拉到 refine 过的关键位姿。24.0、26.0 严格等于 0024.json、0026.json。
#   抽出盒：相机定了以后用标签上的跟踪点解 dy，平滑，两个关键时刻严格对上；第二段上升解一个歪斜（实测，见 LEAN_ 那组常量）。
#   盒子：dy(r,k,t) = 先验 + 残差面。先验：24.0 和 24.36 的 V 每排两条臂按量到的进度 q(t) 走、取上包络（顶点扫过的盒子会换臂），再按量到的进度 s(t) 变成 26.0s 的锥（都不匀速）；
#         残差面每排一张 (k,t)，由跟踪点、方块亮顶面、边缘 NCC 量到的 dy 加两个方向的平滑解出来。24.0 严格等于 0024.json，25.40s 起是 0026.json（外推的几段修过，见 STILL_VOTE）。
# 每帧的 morph 是变锥的进度 s(t)（记录用）。光的轨道在 write_motion_tracks.py。
# 用法：write_motion.py 帧目录 联合往回.json 静止往回.json 静止往后.json [--end 110]
import json
import os
import sys

import numpy as np
import cv2
from scipy.interpolate import PchipInterpolator
from scipy.optimize import least_squares
from scipy.sparse import csr_matrix, diags, eye
from scipy.sparse.linalg import spsolve

import path_common as C
import solve_path as SP
import solve_plates as SPL

OUT_FILE = os.path.join(C.ROOT, 'tools', 'blender', 'shots', 'motion_24_27.json')
SHOT_0024 = os.path.join(C.ROOT, 'tools', 'blender', 'shots', '0024.json')
FIRST_FRAME_TIME = 23.84
FRAME_STEP = 0.04
DEFAULT_END_FRAME = 110   # f110 = 28.20s：抽出盒 28.0s 才停（之后到 29.0s 都在 ±5 PC 内），再多 0.2s

KEY_24 = 5                # f005 = 24.0s
KEY_26 = 55               # f055 = 26.0s
# 相机的平移修正还用这两帧 refine 过的位姿（path_24_27.json）
EXTRA_POSE_KEYS = {18: 't24.5', 30: 't25.0'}
STATIC_FROM = 25.5        # 这以后相机用只解相机的跟踪（阵列静止）
CORRECTION_ZERO_FRAME = 43   # f043 = 25.52s 起只解相机的跟踪就是准的，平移修正到这里归零
ARRAY_STILL_FRAME = 40    # f040 = 25.40s 起阵列不动（r=1、r=2 在 k=3 的差这时已经只差 1 PC）

# 去噪强度（Whittaker 平滑，三阶差分）：转角 0.2 的 rms 残差 0.003°，峰值 14.5→14.2°/s、20.0→19.8°/s
SMOOTH_ROTATION = 0.2
SMOOTH_TILT = 20.0        # 26.0s 以后绕 x、z 的小转角
SMOOTH_PIVOT_XY = 0.2
SMOOTH_PIVOT_Z = 5.0
SMOOTH_PULLED = 0.5
SMOOTH_PROGRESS = 0.5
PIN_WEIGHT = 1e6

# 24.36s 的 V（f014）：几排的顶线走到差不多同一条，之后开始变锥。每排两条臂各一条直线
V_FRAME = 14
V_ARM_MIN_K = 2           # 顶点两边各让开一块
V_ARM_MAX_K = 16
V_MIN_POINTS = 4          # 这条臂量到的盒子再少就不自己定斜率
V_FIT_ROUNDS = 2
# 一条臂一块都没量到时借这一排（高度差按另一条臂算）。r=3、r=−1 在画面边上，淡出很重
ROW_PARTNER = {3: 2, -1: 0}
# 进度 q、s 只用离顶点远的盒子量
PROGRESS_MIN_K = 4
MORPH_RAMP_FRAMES = 4

# 抽出盒第二段升起来（26.6s 起）不是严格沿世界 y：升高的同时往旁边走（28s 时顶部差 5–6 像素），竖边也歪同样的角度，而底部还对得上。
# 不是刚体转动（顶边是平的），像是世界 y 轴在这个视角下偏了一点。这里按实测加一个切变，盒子升到 LEAN_RAMP_PC 时加满；26.5s 以前没有，静帧镜头不变
LEAN_FIT_MIN_RISE_PC = 100.0
LEAN_FIT_MIN_FEATURES = 8
LEAN_RAMP_PC = 400.0
SOFT_L1_PX = 1.0

# 静止这段的排布：0026.json 里 r=−1 和 r=0 的左边是外推的（26.0s 全在淡出里，看不到）。相机转开以后（27s 起）这几段露出来，和外推的差到 130–300 PC（30–80 像素）。
# 阵列静止、相机在转，所以用方块亮顶面多帧投票量 dy，每段拟合一条二次曲线（r=0 的远处变平），往画面中间 STILL_RAMP_K 块内渐变回 0026.json。投票的范围都是看过图、有清楚峰的。
# 这一版的相机、抽出盒、这 234 块盒子的 dy 用户看过 M1 的视频确认了（2026-11-06），已经锁定。不要改，要改先和用户说（array-motion.md M2 记录列了量到的差）。
STILL_VOTE = (
    dict(row=0, k=(-19, -13), span=(-220, 60)),
    dict(row=-1, k=(-17, -12), span=(-320, 60)),
    dict(row=-1, k=(4, 11), span=(-100, 60)),
)
STILL_RAMP_K = 6
STILL_FIT_DEGREE = 2
# 排布只到 k=−20，27s 以后左上角 r=−1、r=0 的 k<−20 露出来（原片看得到它们的方块和螺丝）。按同一排的盒距接着排，排在 plates 的最后面，原来 234 块的序号不变。
# 它们不进解算（不改上面锁定的值）：V 的时候在臂上，静止以后在外圈。外圈是投票量的（vote3.py：r=−1 的 k=−22…−18、r=0 的 k=−19…−17 这几块方块亮顶面的中值），
# 而 k=−20 按二次曲线外推，比外圈低（r=−1 差 131 PC），所以从 k=−20 的高度在 EXTRA_RAMP_K 块内渐变回外圈，不留台阶
# 再往外 28.2s 也在淡出里了。别的排、别的 k 在画内但原片看不到（融进背景），不加
EXTRA_PLATES = {-1: range(-36, -20), 0: range(-28, -20)}
EXTRA_RIM_DY = {-1: 806.0, 0: 799.6}
EXTRA_RAMP_K = 4
EXTRA_FROM_K = -20
STILL_VOTE_STEP_FRAMES = 2
STILL_VOTE_STEP_PC = 3.0
STILL_VOTE_CLIP = (-3.0, 8.0)   # 对比度的票：挡住的帧不算太多分，亮的帧不一票定
STILL_VOTE_BLUR_PX = 1.5
STILL_VOTE_MARGIN_PX = 2

# 观测的权重（越大越信）和筛选
WEIGHT_TRACK = 1.0
WEIGHT_BLOCK = 0.5
WEIGHT_NCC = 0.6
NCC_USE_MIN_CORR = 0.55   # 相关只有 0.45–0.5 的窗口（多是远端）偏 4–6 像素，是噪声（array-0024.md 表 2）
# r=0 淡出重，跟踪点偏（array-0024.md 表 B1），方块顶比它准
TRACK_FADED_ROWS = (0,)
WEIGHT_TRACK_FADED = 0.1
PERP_MAX_PX = 2.5         # 观测和 dy 方向垂直的那个分量超过这么多，不是这块盒子
# 方块亮顶面的量法（block_tops.py）
BLOCK_TOP = (202.0, 0.0, 119.0)
BLOCK_SEARCH_PX = 12
BLOCK_SEARCH_WIDE_PX = 24
BLOCK_BLUR_PX = 1.0
BLOCK_MEDIAN_PX = 41
BLOCK_BLOB_RATIO = 0.6
BLOCK_MIN_PEAK = 6.0
BLOCK_MIN_AREA = 40
BLOCK_MAX_DU_PX = 4.0

# 残差面：平滑（越大越硬）、离先验的弱拉力、鲁棒
SURFACE_SMOOTH_T = 1.0
SURFACE_SMOOTH_K = 0.3
SURFACE_PRIOR = 0.002
HUBER_PC = 8.0
IRLS_ROUNDS = 4
SURFACE_PASSES = 2
PIN_SURFACE = 1e4         # 24.0、静止之后残差面钉在 0


def arg(name, default):
    return type(default)(sys.argv[sys.argv.index(name) + 1]) if name in sys.argv else default


def frame_time(index):
    return FIRST_FRAME_TIME + (index - 1) * FRAME_STEP


def whittaker(values, smooth, pins=None, gaps=()):
    """平滑曲线：|z − y|² + smooth·|三阶差分 z|²。pins = {序号: 值} 严格钉住（权重很大）；gaps 里的序号没有数据，由两边接过来。"""
    n = len(values)
    weight = np.ones(n)
    weight[list(gaps)] = 0.0
    target = np.asarray(values, float).copy()
    for i, v in (pins or {}).items():
        weight[i] = PIN_WEIGHT
        target[i] = v
    d = eye(n, format='csr')
    for _ in range(3):
        d = d[1:] - d[:-1]
    w = diags(weight)
    return spsolve((w + smooth * d.T @ d).tocsc(), w @ target)


class Rotations:
    """转角记成相对 26.0s 的世界系小转动（PC 坐标轴，度）：dw = (绕 x, 绕竖轴, 绕 z)。"""

    def __init__(self, shot):
        self.base = cv2.Rodrigues(np.array(shot['rvec'], float))[0]

    def to_dw(self, rvec):
        return np.degrees(cv2.Rodrigues(self.base.T @ cv2.Rodrigues(np.asarray(rvec, float))[0])[0].ravel())

    def to_rvec(self, dw):
        return cv2.Rodrigues(self.base @ cv2.Rodrigues(np.radians(np.asarray(dw, float)))[0])[0].ravel()


def pivot_point(shot):
    """平移按"抽出盒中心在相机里的位置"记：旋转的噪声和它几乎不相关，tvec 的三个数就会一起抖。"""
    pulled = shot['pulled']
    return np.array([pulled['dx'] + C.BOX_W * 0.5, pulled['dy'] + C.BOX_H * 0.5, pulled['dz'] - C.BOX_T * 0.5])


def solve_camera(joint, static, shot, end_frame):
    """逐帧相机。返回 {帧号: (rvec, tvec, f)} 和修正量表。"""
    rot = Rotations(shot)
    pivot = pivot_point(shot)

    def to_pivot(rvec, tvec):
        return cv2.Rodrigues(np.asarray(rvec, float))[0] @ pivot + np.asarray(tvec, float)

    frames = np.arange(1, end_frame + 1)
    raw_dw, raw_pivot = [], []
    for i in frames:
        name = 'f%03d' % i
        if i == KEY_26:
            entry = shot
        elif frame_time(i) >= STATIC_FROM:
            entry = static[name]
        else:
            entry = joint[name]
        raw_dw.append(rot.to_dw(entry['rvec']))
        raw_pivot.append(to_pivot(entry['rvec'], entry['tvec']))
    raw_dw, raw_pivot = np.array(raw_dw), np.array(raw_pivot)

    layout_24 = C.load_shot(SHOT_0024)
    key_poses = {KEY_24: layout_24, KEY_26: shot}
    with open(C.PATH_FILE, encoding='utf-8') as fh:
        path = json.load(fh)
    for i, key in EXTRA_POSE_KEYS.items():
        key_poses[i] = path[key]

    # 绕竖轴：去噪后，只在 24.0、26.0 钉到关键位姿
    dw_24 = rot.to_dw(layout_24['rvec'])
    yaw = whittaker(raw_dw[:, 1], SMOOTH_ROTATION, {KEY_24 - 1: dw_24[1], KEY_26 - 1: 0.0})
    # 绕 x、z：26.0s 以前跟踪解不开（和 V 的奇对称项分不开，联合解的 dw_x 在 24.7s 跳 0.3°），用比例：转轴不变，过两个关键位姿
    tilt_x = dw_24[0] / dw_24[1] * yaw
    tilt_z = dw_24[2] / dw_24[1] * yaw
    # 26.0s 以后阵列静止，只解相机的结果是准的，去噪
    after = frames >= KEY_26
    pins = {0: 0.0}
    tilt_x[after] = whittaker(raw_dw[after, 0], SMOOTH_TILT, pins)
    tilt_z[after] = whittaker(raw_dw[after, 2], SMOOTH_TILT, pins)
    dw = np.stack([tilt_x, yaw, tilt_z], axis=1)

    # 平移：去噪，再按关键位姿的差加一条平滑修正（24.0 以前保持，26.0 以后是 0）
    smooth_pivot = np.stack([whittaker(raw_pivot[:, 0], SMOOTH_PIVOT_XY), whittaker(raw_pivot[:, 1], SMOOTH_PIVOT_XY), whittaker(raw_pivot[:, 2], SMOOTH_PIVOT_Z)], axis=1)
    knots = sorted(set(key_poses) | {CORRECTION_ZERO_FRAME})
    corrections = np.array([to_pivot(key_poses[i]['rvec'], key_poses[i]['tvec']) - smooth_pivot[i - 1] if i in key_poses else np.zeros(3) for i in knots])
    curve = PchipInterpolator(knots, corrections, axis=0)
    correction = curve(np.clip(frames, knots[0], knots[-1]))
    final_pivot = smooth_pivot + correction

    cameras = {}
    f_px = float(shot['f_px'])
    for n, i in enumerate(frames):
        rvec = rot.to_rvec(dw[n])
        R = cv2.Rodrigues(rvec)[0]
        cameras[int(i)] = (rvec, final_pivot[n] - R @ pivot, f_px)
    # 两个关键时刻严格等于排布的位姿
    cameras[KEY_24] = (np.array(layout_24['rvec'], float), np.array(layout_24['tvec'], float), f_px)
    cameras[KEY_26] = (np.array(shot['rvec'], float), np.array(shot['tvec'], float), f_px)
    report = dict(knots=knots, pivot_correction=corrections.round(2).tolist(), yaw_residual_rms=float(np.sqrt(((yaw - raw_dw[:, 1]) ** 2).mean())))
    return cameras, report


def along_dy(cam, world, pixel):
    """观测点相对投影的偏差，换算成沿 dy 的 PC 和垂直分量（像素）。"""
    q = C.project(cam, [world])[0]
    per_pc = (C.project(cam, [world + np.array([0.0, 10.0, 0.0])])[0] - q) / 10.0
    e = np.asarray(pixel, float) - q
    ddy = float(per_pc @ e / (per_pc @ per_pc))
    return ddy, float(np.linalg.norm(e - per_pc * ddy))


def feature_observations(features, cam, plates, pulled):
    """跟踪点 → 每块盒子（含抽出盒，键 −1）沿 dy 的偏差：同一块的中值。"""
    per_owner = {}
    for owner, x, y, h, u, v in features:
        plate = pulled if owner == SP.PULLED_OWNER else plates[int(owner)]
        world = np.array([x + plate['dx'], y + plate['dy'], -h + plate['dz']], float)
        ddy, perp = along_dy(cam, world, (u, v))
        if perp <= PERP_MAX_PX:
            per_owner.setdefault(int(owner), []).append(ddy)
    return {o: (float(np.median(v)), len(v)) for o, v in per_owner.items()}


def block_observations(film, cam, plates, search):
    """方块亮顶面 → 沿 dy 的偏差。淡出重的地方也量得到。search 是搜索半径（像素）。"""
    local = cv2.GaussianBlur(film, (0, 0), BLOCK_BLUR_PX) - cv2.medianBlur(film.astype(np.uint8), BLOCK_MEDIAN_PX).astype(np.float32)
    result = {}
    for i, plate in enumerate(plates):
        world = np.array([BLOCK_TOP[0] + plate['dx'], BLOCK_TOP[1] + plate['dy'], plate['dz'] - BLOCK_TOP[2]], float)
        q = C.project(cam, [world])[0]
        u, v = int(round(q[0])), int(round(q[1]))
        if not (search <= u < C.FRAME_W - search and search <= v < C.FRAME_H - search) or C.in_ui((u, v), search):
            continue
        window = local[v - search:v + search + 1, u - search:u + search + 1]
        peak = float(window.max())
        if peak < BLOCK_MIN_PEAK:
            continue
        _, blobs = cv2.connectedComponents((window > peak * BLOCK_BLOB_RATIO).astype(np.uint8))
        j, k = np.unravel_index(np.argmax(window), window.shape)
        rows, columns = np.nonzero(blobs == blobs[j, k])
        if rows.size < BLOCK_MIN_AREA:
            continue
        du, dv = columns.mean() - search, rows.mean() - search
        if abs(du) > BLOCK_MAX_DU_PX:
            continue
        ddy, perp = along_dy(cam, world, (q[0] + du, q[1] + dv))
        if perp <= PERP_MAX_PX:
            result[i] = ddy
    return result


def ncc_observations(cam, plates, pulled, frame_e):
    """全部盒子的边缘 NCC（path_residuals.py 的量法）→ 沿 dy 的偏差。"""
    obs, _ = SP.measure(cam, plates, pulled, frame_e)
    windows = {w['name']: w for w in C.WINDOWS}
    result = {}
    for i, name, du, dv, corr in obs:
        if corr < NCC_USE_MIN_CORR:
            continue
        world = C.plate_points(plates[i], [windows[name]['anchor']])[0]
        q = C.project(cam, [world])[0]
        ddy, perp = along_dy(cam, world, q + np.array([du, dv]))
        if perp <= PERP_MAX_PX:
            result.setdefault(i, []).append(ddy)
    return {i: float(np.mean(v)) for i, v in result.items()}


def robust_line(points):
    """(k, dy) 的鲁棒直线，返回 (截距, 斜率)。"""
    A = np.array([[1.0, k] for k, _ in points])
    y = np.array([v for _, v in points])
    w = np.ones(len(y))
    coef = np.zeros(2)
    for _ in range(IRLS_ROUNDS):
        coef = np.linalg.lstsq(A * w[:, None], y * w, rcond=None)[0]
        w = np.sqrt(np.minimum(1.0, HUBER_PC / np.maximum(np.abs(A @ coef - y), 1e-6)))
    return float(coef[0]), float(coef[1])


def row_arms(values, rows):
    """每排两条臂的直线：values = {(r, k): dy}，返回 {(r, 边): (截距, 斜率)}。量得少的排用别的排的斜率，一块都没量到的借 ROW_PARTNER。"""
    arms = {}
    for side in (-1, 1):
        points = {r: [(k, y) for (q, k), y in values.items() if q == r and V_ARM_MIN_K <= side * k <= V_ARM_MAX_K] for r in rows}
        for r in rows:
            if len(points[r]) >= V_MIN_POINTS:
                arms[r, side] = robust_line(points[r])
        slope = float(np.median([arms[r, side][1] for r in rows if (r, side) in arms]))
        for r in rows:
            if (r, side) not in arms and points[r]:
                arms[r, side] = (float(np.median([y - slope * k for k, y in points[r]])), slope)
    for side in (-1, 1):
        for r in rows:
            if (r, side) not in arms:
                partner = ROW_PARTNER[r]
                offset = arms[r, -side][0] - arms[partner, -side][0] if (r, -side) in arms else 0.0
                arms[r, side] = (arms[partner, side][0] + offset, arms[partner, side][1])
    return arms


def extended_plates(plates):
    """k<−20 追加的盒子（序号接在 plates 后面），dy 是外圈。"""
    index = {(p['r'], p['k']): p for p in plates}
    extra = []
    for row, ks in EXTRA_PLATES.items():
        first = index[row, EXTRA_FROM_K]
        pitch = first['dz'] - index[row, EXTRA_FROM_K + 1]['dz']
        for k in ks:
            extra.append(dict(r=row, k=k, dx=first['dx'], dy=EXTRA_RIM_DY[row], dz=first['dz'] + pitch * (EXTRA_FROM_K - k)))
    return extra


def extra_dy(extra, plates, dy_still, info):
    """追加的盒子每帧的 dy（不进解算）：{帧号: 数组}，没有的帧用静止的值。先验和 solve_plates 的 prior 同一个公式，没有残差面。"""
    index = {(p['r'], p['k']): n for n, p in enumerate(plates)}
    still = np.array([EXTRA_RIM_DY[p['r']] + (dy_still[index[p['r'], EXTRA_FROM_K]] - EXTRA_RIM_DY[p['r']]) * max(1.0 - (EXTRA_FROM_K - p['k']) / EXTRA_RAMP_K, 0.0) for p in extra])
    moving = {}
    for i in range(1, ARRAY_STILL_FRAME):
        q, morph = info['q'][i - 1], info['s'][i - 1]
        moving[i] = np.array([(1.0 - morph) * info['v_value'](info['arms_v'], p['r'], p['k'], q) for p in extra]) + morph * still
    return moving, still


def still_layout(frames_dir, cameras, shot, end_frame):
    """静止这段的 dy：0026.json，外推的那几段按多帧投票修（见 STILL_VOTE）。返回 dy 数组和 {(排, k): 量到的 dy}。"""
    plates = shot['plates']
    dy = np.array([p['dy'] for p in plates])
    index = {(p['r'], p['k']): n for n, p in enumerate(plates)}
    used = range(ARRAY_STILL_FRAME + 1, end_frame + 1, STILL_VOTE_STEP_FRAMES)
    maps = {}
    for i in used:
        film = C.read_image('%s/f%03d.png' % (frames_dir, i)).astype(np.float32).mean(2)
        contrast = cv2.GaussianBlur(film, (0, 0), STILL_VOTE_BLUR_PX) - cv2.medianBlur(film.astype(np.uint8), BLOCK_MEDIAN_PX).astype(np.float32)
        for x0, x1, y0, y1 in C.UI_RECTS:
            contrast[y0:y1, x0:x1] = np.nan
        maps[i] = np.clip(contrast, *STILL_VOTE_CLIP)

    def vote(plate, span):
        offsets = np.arange(span[0], span[1] + STILL_VOTE_STEP_PC, STILL_VOTE_STEP_PC)
        world = np.stack([np.full_like(offsets, BLOCK_TOP[0] + plate['dx']), plate['dy'] + offsets, np.full_like(offsets, plate['dz'] - BLOCK_TOP[2])], axis=1)
        total = np.zeros_like(offsets)
        count = np.zeros_like(offsets)
        for i in used:
            q = np.round(C.project(cameras[i], world)).astype(int)
            inside = (q[:, 0] >= STILL_VOTE_MARGIN_PX) & (q[:, 0] < C.FRAME_W - STILL_VOTE_MARGIN_PX) & (q[:, 1] >= STILL_VOTE_MARGIN_PX) & (q[:, 1] < C.FRAME_H - STILL_VOTE_MARGIN_PX)
            values = np.full_like(offsets, np.nan)
            values[inside] = maps[i][q[inside, 1], q[inside, 0]]
            seen = ~np.isnan(values)
            total[seen] += values[seen]
            count[seen] += 1
        return plate['dy'] + offsets[int(np.argmax(total / np.maximum(count, 1)))]

    measured = {}
    for segment in STILL_VOTE:
        row, (k0, k1) = segment['row'], segment['k']
        points = [(k, vote(plates[index[row, k]], segment['span'])) for k in range(k0, k1 + 1)]
        measured.update({(row, k): v for k, v in points})
        curve = np.polyfit([k for k, _ in points], [v for _, v in points], STILL_FIT_DEGREE)
        toward_center = 1 if k1 < 0 else -1
        inner, outer = (k1, k0) if k1 < 0 else (k0, k1)
        edge_inner = np.polyval(curve, inner) - dy[index[row, inner]]
        edge_outer = np.polyval(curve, outer) - dy[index[row, outer]]
        for (r, k), n in index.items():
            if r != row:
                continue
            distance_in = (k - inner) * toward_center
            if distance_in > 0:
                dy[n] += edge_inner * max(1.0 - distance_in / STILL_RAMP_K, 0.0)
            elif (k - outer) * toward_center < 0:
                dy[n] += edge_outer
            else:
                dy[n] = float(np.polyval(curve, k))
    return dy, measured


def fit_progress(columns, y):
    """y ≈ Σ 系数·columns 的系数（鲁棒最小二乘）。"""
    A = np.stack(columns, axis=1)
    w = np.ones(len(y))
    coef = np.zeros(A.shape[1])
    for _ in range(IRLS_ROUNDS):
        coef = np.linalg.lstsq(A * w[:, None], y * w, rcond=None)[0]
        w = np.sqrt(np.minimum(1.0, HUBER_PC / np.maximum(np.abs(A @ coef - y), 1e-6)))
    return coef


def surface_solve(rows_shape, observations):
    """一排的残差面：observations = [(k 下标, 帧下标, 值, 权重)]，返回 E[帧, k]。第 0 维第 0 行是第一帧。"""
    n_frames, n_k = rows_shape
    n = n_frames * n_k

    def at(f, k):
        return f * n_k + k

    entries_row, entries_col, entries_val = [], [], []
    count = 0
    # 帧方向二阶差分
    for k in range(n_k):
        for f in range(n_frames - 2):
            for df, c in ((0, 1.0), (1, -2.0), (2, 1.0)):
                entries_row.append(count)
                entries_col.append(at(f + df, k))
                entries_val.append(c * np.sqrt(SURFACE_SMOOTH_T))
            count += 1
    # k 方向二阶差分
    for f in range(n_frames):
        for k in range(n_k - 2):
            for dk, c in ((0, 1.0), (1, -2.0), (2, 1.0)):
                entries_row.append(count)
                entries_col.append(at(f, k + dk))
                entries_val.append(c * np.sqrt(SURFACE_SMOOTH_K))
            count += 1
    smooth = csr_matrix((entries_val, (entries_row, entries_col)), shape=(count, n))
    system_smooth = (smooth.T @ smooth + SURFACE_PRIOR * eye(n, format='csr')).tocsc()
    data_index = np.array([at(f, k) for k, f, _, _ in observations], int)
    data_value = np.array([v for _, _, v, _ in observations], float)
    data_weight = np.array([w for _, _, _, w in observations], float)
    robust = np.ones(len(observations))
    solution = np.zeros(n)
    for _ in range(IRLS_ROUNDS):
        weights = data_weight * robust
        diag = np.zeros(n)
        rhs = np.zeros(n)
        np.add.at(diag, data_index, weights)
        np.add.at(rhs, data_index, weights * data_value)
        solution = spsolve(system_smooth + diags(diag).tocsc(), rhs)
        residual = np.abs(solution[data_index] - data_value)
        robust = np.minimum(1.0, HUBER_PC / np.maximum(residual, 1e-6))
    return solution.reshape(n_frames, n_k)


def solve_plates(frames_dir, tracks, cameras, shot, dy_still, pulled_frames):
    """dy(r,k,t)，返回 {帧号: dy 数组（plates 的顺序）} 和记录。dy_still 是阵列静止以后的排布，pulled_frames 是每帧的抽出盒（solve_pulled）。"""
    plates_26 = shot['plates']
    plates_24 = C.load_shot(SHOT_0024)['plates']
    rows = sorted(set(p['r'] for p in plates_26))
    ks = sorted(set(p['k'] for p in plates_26))
    k_index = {k: n for n, k in enumerate(ks)}
    row_plates = {r: [n for n, p in enumerate(plates_26) if p['r'] == r] for r in rows}
    frames = list(range(1, ARRAY_STILL_FRAME + 1))
    images = {}

    def placed(dy):
        return [dict(p, dy=float(v)) for p, v in zip(plates_26, dy)]

    def pulled_at(i):
        return dict(shot['pulled'], dy=pulled_frames[i - 1][1])

    def film_of(i):
        if i not in images:
            images[i] = C.read_image('%s/f%03d.png' % (frames_dir, i))
        return images[i]

    def observe(i, guess, search, with_ncc=False):
        """这一帧量到的 dy：[(盒序号, dy, 权重)]。"""
        cam = cameras[i]
        now = placed(guess)
        image = film_of(i)
        result = []
        entry = tracks.get('f%03d' % i)
        if entry:
            for o, (d, _n) in feature_observations([a for a in entry['features'] if a[0] != SP.PULLED_OWNER], cam, now, pulled_at(i)).items():
                result.append((o, guess[o] + d, WEIGHT_TRACK_FADED if plates_26[o]['r'] in TRACK_FADED_ROWS else WEIGHT_TRACK))
        for o, d in block_observations(image.astype(np.float32).mean(2), cam, now, search).items():
            result.append((o, guess[o] + d, WEIGHT_BLOCK))
        if with_ncc:
            for o, d in ncc_observations(cam, now, pulled_at(i), C.frame_edge(image)).items():
                result.append((o, guess[o] + d, WEIGHT_NCC))
        return result

    # 第一步：V 的两条臂。24.36s 以前阵列是一条 V，顶线在走。不在顶点上的盒子，24.0 到 24.36 是一条线上按同一个进度走的；被顶点扫过的盒子要换臂，
    # 所以每排两条臂分别走，取上包络（dy 取大的），不能拿两张排布直接插值
    arms_24 = row_arms({(p['r'], p['k']): p['dy'] for p in plates_24}, rows)

    def v_value(arms_v, r, k, q):
        return max(arms_v[r, side][0] + arms_v[r, side][1] * k + q * (arms_24[r, side][0] + arms_24[r, side][1] * k - arms_v[r, side][0] - arms_v[r, side][1] * k) for side in (-1, 1))

    def v_shape(arms_v, q):
        return np.array([v_value(arms_v, p['r'], p['k'], q) for p in plates_26])

    dy_24 = v_shape(arms_24, 1.0)
    jitter = np.zeros(len(plates_26))
    for n, p in enumerate(plates_24):
        jitter[n] = p['dy'] - dy_24[n]
        dy_24[n] = p['dy']
    arms_v = arms_24
    gray_v = cv2.cvtColor(film_of(V_FRAME), cv2.COLOR_BGR2GRAY)
    for _ in range(V_FIT_ROUNDS):
        guess = v_shape(arms_v, 0.0) + jitter
        values = {}
        tracked = {}
        for o, y, w in observe(V_FRAME, guess, BLOCK_SEARCH_WIDE_PX):
            p = plates_26[o]
            if w == WEIGHT_TRACK:
                tracked['%d,%d' % (p['r'], p['k'])] = y - p['dy']
        # 相邻盒子当模板的 NCC（solve_plates.py）：r=3、r=−1 的方块常在画面边上，靠它
        solved, _ = SPL.solve_key(gray_v, cameras[V_FRAME], plates_26, tracked, None, pulled_at(V_FRAME))
        for key, item in solved.items():
            values[key] = item['dy']
        for o, y, w in observe(V_FRAME, guess, BLOCK_SEARCH_WIDE_PX):
            p = plates_26[o]
            if w != WEIGHT_TRACK_FADED:
                values[p['r'], p['k']] = y
        arms_v = row_arms(values, rows)
    dy_v = v_shape(arms_v, 0.0) + jitter

    # 第二步：两个进度，都是跟踪到的盒子量的，不匀速。q：V 的顶线（24.0 是 1）；s：V 变锥（25.40 是 1）
    def progress_samples(i, guess):
        entry = tracks['f%03d' % i]
        used, ys = [], []
        for o, (d, _n) in feature_observations([a for a in entry['features'] if a[0] != SP.PULLED_OWNER], cameras[i], placed(guess), pulled_at(i)).items():
            p = plates_26[o]
            if abs(p['k']) >= PROGRESS_MIN_K and p['r'] not in TRACK_FADED_ROWS:
                used.append(o)
                ys.append(guess[o] + d)
        return np.array(used), np.array(ys)

    q_frames = [i for i in frames if i <= V_FRAME]
    s_frames = [i for i in frames if i > V_FRAME]
    raw_q = []
    for i in q_frames:
        used, ys = progress_samples(i, v_shape(arms_v, 1.0) + jitter if i <= KEY_24 else dy_v)
        raw_q.append(float(fit_progress([(dy_24 - dy_v)[used]], ys - dy_v[used])[0]))
    q_curve = np.zeros(len(frames))
    q_curve[:V_FRAME] = np.maximum(whittaker(raw_q, SMOOTH_PROGRESS, {KEY_24 - 1: 1.0}), 0.0)
    q_curve[KEY_24 - 1] = 1.0
    # 24.36 以后量不出来（和变锥混在一起），顶线按当时的速度指数衰减地停下
    decay = q_curve[V_FRAME - 1] / (q_curve[V_FRAME - 2] - q_curve[V_FRAME - 1])
    q_curve[V_FRAME:] = q_curve[V_FRAME - 1] * np.exp(-(np.arange(V_FRAME, len(frames)) - V_FRAME + 1) / decay)
    raw_s = []
    for i in s_frames:
        base = v_shape(arms_v, q_curve[i - 1]) + jitter
        used, ys = progress_samples(i, base + (dy_still - base) * (i - V_FRAME) / (ARRAY_STILL_FRAME - V_FRAME))
        raw_s.append(float(fit_progress([(dy_still - base)[used]], ys - base[used])[0]))
    # 变锥是慢慢起来的：MORPH_RAMP_FRAMES 帧之前是 0，这段由两边的曲线接过来，免得 24.36s 速度折一下
    s_curve = np.zeros(len(frames))
    ramp_start = V_FRAME - MORPH_RAMP_FRAMES
    series = [0.0] * MORPH_RAMP_FRAMES + [0.0] + raw_s
    s_curve[ramp_start - 1:] = np.maximum(whittaker(series, SMOOTH_PROGRESS, {0: 0.0, len(series) - 1: 1.0}, range(1, MORPH_RAMP_FRAMES + 1)), 0.0)

    def prior(i):
        q, morph = q_curve[i - 1], s_curve[i - 1]
        return (1.0 - morph) * (v_shape(arms_v, q) + jitter) + morph * dy_still

    # 第三步：残差面。量 → 解 → 用解出来的摆放再量一遍（NCC 要摆得近才准）
    current = {i: prior(i) for i in frames}
    counts = {}
    surfaces = {}
    for pass_index in range(SURFACE_PASSES):
        obs_by_row = {r: [] for r in rows}
        total = {WEIGHT_TRACK: 0, WEIGHT_TRACK_FADED: 0, WEIGHT_BLOCK: 0, WEIGHT_NCC: 0}
        for f_index, i in enumerate(frames):
            base = prior(i)
            for o, y, w in observe(i, current[i], BLOCK_SEARCH_PX, with_ncc=pass_index > 0):
                p = plates_26[o]
                obs_by_row[p['r']].append((k_index[p['k']], f_index, y - base[o], w))
                total[w] += 1
        counts[pass_index] = dict(track=total[WEIGHT_TRACK] + total[WEIGHT_TRACK_FADED], block=total[WEIGHT_BLOCK], ncc=total[WEIGHT_NCC])
        for r in rows:
            data = list(obs_by_row[r])
            # 钉：24.0 这一帧是 0024.json，最后一帧是 0026.json
            for k in range(len(ks)):
                data.append((k, KEY_24 - 1, 0.0, PIN_SURFACE))
                data.append((k, len(frames) - 1, 0.0, PIN_SURFACE))
            surfaces[r] = surface_solve((len(frames), len(ks)), data)
        for f_index, i in enumerate(frames):
            dy = prior(i)
            for r in rows:
                for n in row_plates[r]:
                    dy[n] += surfaces[r][f_index, k_index[plates_26[n]['k']]]
            current[i] = dy
    # 两头严格等于排布
    current[KEY_24] = dy_24.copy()
    current[ARRAY_STILL_FRAME] = dy_still.copy()
    info = dict(arms_24=arms_24, arms_v=arms_v, q=q_curve, s=s_curve, counts=counts, v_value=v_value)
    return current, info


def solve_pulled(tracks, static, cameras, shot, end_frame):
    """抽出盒：逐帧 dy，加第二段上升的歪斜（见 LEAN_ 那组常量）。返回每帧 (dx, dy, dz, 歪斜 x, 歪斜 z) 和记录。"""
    pulled = shot['pulled']
    plates = shot['plates']
    origin_dy = float(pulled['dy'])
    features = {}
    guess = {}
    for i in range(1, end_frame + 1):
        if i == KEY_26:
            features[i], guess[i] = [], origin_dy
            continue
        name = 'f%03d' % i
        entry = static[name] if frame_time(i) >= STATIC_FROM and name in static else tracks[name]
        features[i] = [a for a in entry['features'] if a[0] == SP.PULLED_OWNER]
        guess[i] = float(entry['pulled']['dy'])

    def raw_dy(lean):
        values = []
        for i in range(1, end_frame + 1):
            rise = min(guess[i] - origin_dy, 0.0)
            here = dict(pulled, dy=guess[i], dx=pulled['dx'] + lean[0] * rise, dz=pulled['dz'] + lean[1] * rise)
            sheared = [[a[0], a[1] + lean[0] * a[2], a[2], a[3] - lean[1] * a[2], a[4], a[5]] for a in features[i]] if rise < 0.0 else features[i]
            result = feature_observations(sheared, cameras[i], plates, here)
            values.append(guess[i] + result[SP.PULLED_OWNER][0] if SP.PULLED_OWNER in result else guess[i])
        values[KEY_26 - 1] = origin_dy
        return np.array(values)

    # 歪斜：第二段升起来以后的全部帧一起解
    rising = [i for i in range(KEY_26 + 1, end_frame + 1) if guess[i] - origin_dy < -LEAN_FIT_MIN_RISE_PC and len(features[i]) >= LEAN_FIT_MIN_FEATURES]
    data = []
    for i in rising:
        f = np.array(features[i])
        data.append((i, f[:, 1:4], f[:, 4:6]))

    def residual(x):
        out = []
        for n, (i, local, pixels) in enumerate(data):
            height = x[2 + n] + local[:, 1]
            world = np.stack([local[:, 0] + pulled['dx'] + x[0] * (height - origin_dy), height, -local[:, 2] + pulled['dz'] + x[1] * (height - origin_dy)], axis=1)
            out.append((C.project(cameras[i], world) - pixels).ravel())
        return np.concatenate(out)

    x0 = np.concatenate([[0.0, 0.0], [guess[i] for i in rising]])
    solution = least_squares(residual, x0, loss='soft_l1', f_scale=SOFT_L1_PX, x_scale=np.concatenate([[1e-3, 1e-3], np.full(len(rising), 3.0)]))
    lean = (float(solution.x[0]), float(solution.x[1]))
    rms_before = float(np.sqrt((residual(x0) ** 2).mean() * 2))
    rms_after = float(np.sqrt((residual(solution.x) ** 2).mean() * 2))
    raw = raw_dy(lean)
    layout_24 = C.load_shot(SHOT_0024)
    smooth = whittaker(raw, SMOOTH_PULLED, {KEY_24 - 1: float(layout_24['pulled']['dy']), KEY_26 - 1: origin_dy})
    result = []
    for dy in smooth:
        rise = min(dy - origin_dy, 0.0)
        ramp = min(-rise / LEAN_RAMP_PC, 1.0)
        result.append((float(pulled['dx']) + lean[0] * rise, float(dy), float(pulled['dz']) + lean[1] * rise, lean[0] * ramp, lean[1] * ramp))
    return result, dict(lean=lean, rms_before=rms_before, rms_after=rms_after)


def main():
    frames_dir, joint_back, static_back, static_fwd = sys.argv[1:5]
    end_frame = arg('--end', DEFAULT_END_FRAME)
    shot = C.load_shot()
    joint, static = {}, {}
    for path, target in ((joint_back, joint), (static_back, static), (static_fwd, static)):
        with open(path, encoding='utf-8') as fh:
            target.update(json.load(fh))
    cameras, cam_report = solve_camera(joint, static, shot, end_frame)
    print('相机平移修正（抽出盒中心，PC）：帧 %s → %s' % (cam_report['knots'], cam_report['pivot_correction']))
    print('绕竖轴去噪 rms %.4f°' % cam_report['yaw_residual_rms'])
    dy_still, still_measured = still_layout(frames_dir, cameras, shot, end_frame)
    print('静止排布的投票：', {key: round(float(v)) for key, v in sorted(still_measured.items())})
    pulled, pulled_info = solve_pulled(joint, static, cameras, shot, end_frame)
    print('抽出盒第二段的歪斜（每 PC 高度的 dx、dz）：%.4f、%.4f（%.2f°、%.2f°），跟踪点 rms %.2f → %.2f px' % (*pulled_info['lean'], np.degrees(pulled_info['lean'][0]), np.degrees(pulled_info['lean'][1]), pulled_info['rms_before'], pulled_info['rms_after']))
    plate_dy, info = solve_plates(frames_dir, joint, cameras, shot, dy_still, pulled)
    print('观测数：', info['counts'])
    for name, arms in (('24.0', info['arms_24']), ('24.36', info['arms_v'])):
        print('V %s 每排两条臂（k=0 的 dy、斜率）：' % name, {key: (round(v[0]), round(v[1], 1)) for key, v in sorted(arms.items())})
    print('进度 q：', [round(float(v), 3) for v in info['q']])
    print('进度 s：', [round(float(v), 3) for v in info['s']])
    extra = extended_plates(shot['plates'])
    extra_moving, extra_still = extra_dy(extra, shot['plates'], dy_still, info)
    frames = []
    for i in range(1, end_frame + 1):
        rvec, tvec, _ = cameras[i]
        dy = np.concatenate([plate_dy.get(i, dy_still), extra_moving.get(i, extra_still)])
        pulled_dx, pulled_dy, pulled_dz, shear_x, shear_z = pulled[i - 1]
        frames.append(dict(t=round(frame_time(i), 2), rvec=[float(v) for v in rvec], tvec=[float(v) for v in tvec],
                           pulled_dx=round(pulled_dx, 2), pulled_dy=round(pulled_dy, 1), pulled_dz=round(pulled_dz, 2), pulled_shear_x=round(shear_x, 5), pulled_shear_z=round(shear_z, 5),
                           morph=round(float(info['s'][i - 1]), 4) if i <= ARRAY_STILL_FRAME else 1.0,
                           dy=[round(float(v), 1) for v in dy]))
    output = dict(shot, plates=shot['plates'] + extra)
    output['t0'] = FIRST_FRAME_TIME
    output['dt'] = FRAME_STEP
    output['frames'] = frames
    with open(OUT_FILE, 'w', encoding='utf-8') as fh:
        json.dump(output, fh, ensure_ascii=False, separators=(',', ':'))
    print('写好', OUT_FILE, os.path.getsize(OUT_FILE), '字节。光的轨道要再跑 write_motion_tracks.py')


if __name__ == '__main__':
    main()
