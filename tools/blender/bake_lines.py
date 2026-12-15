# 盒面的刻线、顶面的剖面、白玉纹：在拼好的图集上乘（bake_shot.py --lines），不进 Cycles。证据和试过的别的做法见 docs/lab-notes/cassette-recipe7.md。
# 不走 Cycles 的原因：把槽做深，槽壁投到正面块只有几 PC 宽，比 texel 窄，烘不下来；在树脂的透射色里乘，光都按同一个比例少，暗的盒子上线太深，读成画的。
# 这里按位置给比例，所以调线不用重烘，也不碰几何和特写（Box）。
#
# 参数在 bake_lines_0026.json。线（lines、lines_pulled）每条一个字典：
#   path             cassette_layout 里的折线名。CAVITY_SEAM 是这里加的一条直线（y=179）：抽出盒用它压内腔顶边那条亮线（透明腔壁的亮带没压干净，cassette-model.md §5 结论 9，比原片亮约 5 级，压下去是补偿）；阵列在 x 大的那头用它做 y≈175 的亮带
#   sigma、weight    线宽（PC）、比例。一个数，或者 [[x, 值], ...] 沿盒长分段线性。权重是负的就是亮带
#   keep             淡出之后的深度（ln 线性值，可选）：和色带一样先除掉淡出的压缩，也带冷暖。盒子近端那头深色面上的弯线（量的 −3…−5 级，约 0.065）、x 大那头 y≈175 的亮带（看图调的）走这个
#   dy               整条线沿 y 再挪多少（可选）
# 线的公共参数：
#   shift_y          线整体沿 y 的平移（PC）
#   smooth_pc        折线沿弧长做高斯平滑的 σ（PC）。版面的折线是机加工的硬角，透过树脂看是圆的；不平滑读成画上去的电路线
#   vertical         竖着走的线段的权重（横线是 1）。原片的竖线比横线淡
#   px_per_pc        遮罩的密度
#   tint0、tint1     阵列的比例：tint0 + tint1 · f²，f 是这个 texel 投到画面上的屏幕淡出系数。淡出按 (1 − f) 压对比度，f² 补回去一部分
#   fade_off         [f0, f1]：f 超过 f0 以后线往 0 收，到 f1 没有。快融进背景的地方（r=0 那一排）原片几乎看不到线
#   depth_pulled     抽出盒的比例。它不淡出，所以没有 f
#   near_edge、depth_edge  近端面靠正面那一段压暗：h 从 near_edge[0] 到 near_edge[1]，乘 1 − depth_edge。原片端面到正面之间是一段约 40 PC 宽的软过渡。这是补偿，物理原因不明
# 顶面的 h 剖面（top_profile）。量的：顶面上有一条固定的剖面，h≈72 一道细暗线，两边亮带（h≈60、h≈90），两头暗。暗谷里"成对的细线"就是它，盒子之间、沿盒长都一样，所以不是纹。
#   h、rows          每排一张表：原片减我们的 ln 线性值，已经除掉淡出（25.60 关键帧和 26.0 的平均，f<0.6 的窗口取中值；r=1 只用 k≥3、x<2100，就是暗谷）。pulled 是抽出盒，只用 26.0。用的时候再减掉均值，不改顶面的平均亮度
#   fade_off         f 过了这一段往 0 收：量到 f 大的地方这条剖面比 (1 − f) 收得快
#   color            ln R、G、B 对亮度的斜率。量的：R 0.79，G 0.97，B 1.25（三排的中值）
# 色带（grain），白玉纹。一个三维的场：盒面坐标按走向转一下，沿走向很长、垂直走向窄，第三维是 k（相邻盒子慢慢变），每排换一个偏移。
# 宽的色带加稀疏的细线，域扭曲让它弯、有折。证据见 cassette-recipe7.md 的"色带是什么"。量的：angle（走向）、color（冷暖）、幅度的目标。其余是看图调的：
#   angle            走向，相对盒面 x，y 向下为正（度）。原片量的 5–6°；给 5.5 时我们量出来只有 3.4（光本身的渐变把它往 0 拉），所以给 7
#   k_scale、k_shift 相邻盒子：第三维每 k_scale 块走一格；每块沿走向错开 k_shift PC。量的相关 r=2 0.73–0.89，r=1 0.44–0.74，r=0 0.36，隔排无关
#   h_slope          第三维坐标里 h 的系数：场在棱上连续，顶面、近端面用同一个场
#   band_u、band_v   宽色带沿走向、垂直走向的尺度（PC）
#   warp、warp_u、warp_v  域扭曲的幅度和尺度（PC）
#   fold、fold_u     折：|噪声| 的折痕让色带拐一下（PC）
#   line_u、line_v、line_s  细线：噪声的等值线，一暗一亮。s 越小越细
#   mask_u、mask_v、mask    细线不是到处都有：低频噪声过一个 smoothstep
#   band、line       幅度（ln 线性值，淡出之后）
#   top、near、pulled 顶面、近端面、抽出盒的幅度倍数
#   color            ln R、G、B 对亮度的斜率。量的：暗的更暖（R 0.77，G 0.84，B 1.42，15 块盒子两帧的中值）
#   fade_cap、fade_off    淡出按 (1 − f) 压对比度，先除掉（f 到 fade_cap 为止），f 过了 fade_off 往 0 收。量的：淡出后的相对深度基本不随 f 变
#
# 导光盒旁边（gold_side，可选，只有 00:26 有；24.0 量的符号不一样，那份配置没有它，见 array-0024.md 阶段 B 记录）。量的：相邻盒子正面偏亮偏暖、顶面偏暗偏冷，发光面长度、散射都改不了（cassette-recipe7.md 主会话验收阶段 4、阶段 5 记录）。按面、按 k 给一个颜色系数：
#   rows             要改的排（量到只有 r=2 明显）
#   k                {"k": {"front": [R, G, B], "top": [R, G, B]}}：ln 线性值（淡出之后，和色带一样先除掉淡出的压缩）。k<0 一侧账不一样，没给。数值是原片减没有线的图集，乘一个比例
#
# 比例用到了这一刻的屏幕淡出（默认 lab/materials/baked_light_<排布名>.tres，bake_shot.py 按 --layout 选），淡出重新拟合后要重跑。不依赖 cv2、scipy（在 Blender 的 Python 里跑），种子固定。
import json
import math
import os
import re
import numpy as np
import cassette_layout as L

HERE = os.path.dirname(os.path.abspath(__file__))
DEFAULT_CONFIG = os.path.join(HERE, 'bake_lines_0026.json')
FADE_RECIPE = os.path.normpath(os.path.join(HERE, '..', '..', 'lab', 'materials', 'baked_light_0026.tres'))
FRAME = (1920, 1080)
# 内腔顶边那条亮线在盒面上看到的位置（26.0s 量的，盒面坐标，不是版面读数，加上 shift_y 是 y=181）和范围
CAVITY_SEAM_Y = 179.0
CAVITY_SEAM_X = (60.0, 2940.0)
# 平滑前按多长重新取点、平滑后每隔几个点留一个（PC、个）
SMOOTH_STEP_PC = 4.0
SMOOTH_KEEP_EVERY = 4
# 遮罩的高斯截断到几个 σ
MASK_REACH_SIGMAS = 4.0
# 线切成多长一小段（PC）
MASK_PIECE_PC = 40.0
# 顶面剖面量到的排（再往外的排差不多全融进背景了）
TOP_ROWS = (0, 2)
# 色带只算阵列盒面看得到的范围（y 再往下被前一块挡住）
GRAIN_Y_MAX = 900.0
# 噪声表的长度（2 的幂）和哈希用的三个质数
NOISE_SIZE = 4096
NOISE_PRIMES = (73856093, 19349663, 83492791)
# 宽色带的层数和每层的衰减。每层垂直走向缩一半，沿走向只缩这么多：细层拉得长，读成纤维，不是一团一团的云
BAND_OCTAVES = 3
BAND_GAIN = 0.5
BAND_STRETCH = 1.4
# 各层噪声在第三维上的错开（避开相关）
NOISE_OFFSETS = dict(band=0.0, warp=11.3, fold=23.7, line=37.1, mask=53.9)
# 换一排，第三维跳这么多（隔排无关）
ROW_OFFSET = 101.7
# min_fade 隔多少个 texel 算一次
MIN_FADE_STEP = 16
# t·exp(−t²) 的峰值是 0.429，除掉让细线的幅度就是 line
PAIR_NORM = 2.332


def load_config(path):
    return json.load(open(path, encoding='utf-8'))


def to_linear(c):
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def to_encoded(c):
    c = np.clip(c, 0.0, 1.0)
    return np.where(c <= 0.0031308, c * 12.92, 1.055 * np.power(c, 1.0 / 2.4) - 0.055)


def fade_recipe(path=FADE_RECIPE):
    text = open(path, encoding='utf-8').read()

    def numbers(name):
        m = re.search(r'shader_parameter/%s = (?:\w+\()?([-0-9., ]+)\)?' % name, text)
        return [float(v) for v in m.group(1).split(',')]
    return dict(strength=numbers('fade_strength')[0], center=numbers('fade_center'), axes=numbers('fade_axes'), power=numbers('fade_power')[0], range=numbers('fade_range'))


def fade_at(u, v, p):
    # 公式和 addons/vitrine/shaders/baked_light.gdshader 一样。u、v 是画面坐标，v 向上
    right, left, up, down = p['axes']
    dx, dy = u - p['center'][0], v - p['center'][1]
    dx, dy = dx / np.where(dx < 0, left, right), dy / np.where(dy > 0, up, down)
    r = (np.abs(dx) ** p['power'] + np.abs(dy) ** p['power']) ** (1.0 / p['power'])
    t = np.clip((r - p['range'][0]) / (p['range'][1] - p['range'][0]), 0.0, 1.0)
    return p['strength'] * t * t * (3.0 - 2.0 * t)


def _layout_path(name):
    # 折点（盒面真实坐标）和是否闭合。版面数字是 35s 校正图的读数，要过 yt，y=152 这段差 4.6 PC
    if name == 'CAVITY_SEAM':
        return [(CAVITY_SEAM_X[0], CAVITY_SEAM_Y), (CAVITY_SEAM_X[1], CAVITY_SEAM_Y)], False
    path = getattr(L, name)
    points = []
    for p in path:
        if p[0] == 'arc':
            _, cx, cy, r, a0, a1 = p
            arc = 12
            points += [(cx + r * math.cos(math.radians(a0 + (a1 - a0) * i / arc)), L.yt(cy - r * math.sin(math.radians(a0 + (a1 - a0) * i / arc)))) for i in range(arc + 1)]
        else:
            points.append((float(p[0]), L.yt(float(p[1]))))
    return points, name.startswith('PANEL')


def _smooth_path(points, closed, sigma):
    # 按弧长重新取点，坐标做高斯平滑
    if closed:
        points = points + [points[0]]
    a = np.array(points, np.float64)
    lengths = np.hypot(*(a[1:] - a[:-1]).T)
    s = np.concatenate(((0.0,), np.cumsum(lengths)))
    u = np.arange(0.0, s[-1], SMOOTH_STEP_PC)
    xy = np.stack((np.interp(u, s, a[:, 0]), np.interp(u, s, a[:, 1])), axis=1)
    radius = int(math.ceil(3.0 * sigma / SMOOTH_STEP_PC))
    weights = np.exp(-0.5 * (np.arange(-radius, radius + 1) * SMOOTH_STEP_PC / sigma) ** 2)
    weights /= weights.sum()
    mode = 'wrap' if closed else 'edge'
    padded = np.pad(xy, ((radius, radius), (0, 0)), mode=mode)
    smooth = np.stack([np.convolve(padded[:, i], weights, mode='valid') for i in range(2)], axis=1)
    kept = smooth[::SMOOTH_KEEP_EVERY]
    if closed:
        kept = np.concatenate((kept, kept[:1]))
    return [tuple(v) for v in kept]


def _table(value, x):
    # 一个数，或者 [[x, 值], ...] 分段线性
    if isinstance(value, (int, float)):
        return float(value)
    return float(np.interp(x, [a for a, _ in value], [b for _, b in value]))


def line_masks(config, pulled=False):
    # 盒面坐标里的软线（行是 y，列是 x），返回 (weight 的, keep 的)，暗为正、亮为负。长线段切成小段，每段自己的宽度和权重
    density = config['px_per_pc']
    w, h = int(L.W * density), int(L.H * density)
    masks = dict(weight=[np.zeros((h, w), np.float32), np.zeros((h, w), np.float32)], keep=[np.zeros((h, w), np.float32), np.zeros((h, w), np.float32)])
    xs = (np.arange(w) + 0.5) / density
    ys = (np.arange(h) + 0.5) / density
    shift, vertical = config['shift_y'], config['vertical']
    for line in config['lines_pulled' if pulled else 'lines']:
        points, closed = _layout_path(line['path'])
        if config['smooth_pc'] > 0.0:
            points = _smooth_path(points, closed, config['smooth_pc'])
        elif closed:
            points = points + [points[0]]
        pieces = []
        for (x0, y0), (x1, y1) in zip(points, points[1:]):
            count = max(int(math.ceil(math.hypot(x1 - x0, y1 - y0) / MASK_PIECE_PC)), 1)
            pieces += [(x0 + (x1 - x0) * i / count, y0 + (y1 - y0) * i / count, x0 + (x1 - x0) * (i + 1) / count, y0 + (y1 - y0) * (i + 1) / count) for i in range(count)]
        offset = shift + line.get('dy', 0.0)
        for x0, y0, x1, y1 in pieces:
            y0, y1 = y0 + offset, y1 + offset
            dx, dy = x1 - x0, y1 - y0
            length = math.hypot(dx, dy)
            if length < 1e-6:
                continue
            mid = 0.5 * (x0 + x1)
            sigma = _table(line['sigma'], mid)
            reach = sigma * MASK_REACH_SIGMAS
            i0, i1 = np.searchsorted(xs, min(x0, x1) - reach), np.searchsorted(xs, max(x0, x1) + reach)
            j0, j1 = np.searchsorted(ys, min(y0, y1) - reach), np.searchsorted(ys, max(y0, y1) + reach)
            if i1 <= i0 or j1 <= j0:
                continue
            gx, gy = np.meshgrid(xs[i0:i1], ys[j0:j1])
            t = np.clip(((gx - x0) * dx + (gy - y0) * dy) / (length * length), 0.0, 1.0)
            d2 = (gx - x0 - t * dx) ** 2 + (gy - y0 - t * dy) ** 2
            profile = (vertical + (1.0 - vertical) * abs(dx) / length) * np.exp(-0.5 * d2 / (sigma * sigma))
            for name in masks:
                value = _table(line.get(name, 0.0), mid)
                if value == 0.0:
                    continue
                target = masks[name][0 if value > 0 else 1]
                target[j0:j1, i0:i1] = np.maximum(target[j0:j1, i0:i1], abs(value) * profile)
    return masks['weight'][0] - masks['weight'][1], masks['keep'][0] - masks['keep'][1]


def sample_mask(mask, config, grid):
    density = config['px_per_pc']
    rows = np.clip((grid[1] * density).astype(np.int32), 0, mask.shape[0] - 1)
    columns = np.clip((grid[0] * density).astype(np.int32), 0, mask.shape[1] - 1)
    return mask[rows, columns]


def _rotation(shot):
    rvec = np.array(shot['rvec'], np.float64)
    theta = float(np.linalg.norm(rvec))
    k = rvec / theta
    cross = np.array(((0, -k[2], k[1]), (k[2], 0, -k[0]), (-k[1], k[0], 0)))
    return np.eye(3) + math.sin(theta) * cross + (1.0 - math.cos(theta)) * cross @ cross


def plate_fade(plate, x, y, h, shot, fade):
    # 盒面坐标 (x, y, h) 投到画面上的淡出系数
    world = np.stack((x + plate['dx'], y + plate['dy'], plate['dz'] - h), axis=-1)
    cam = world @ _rotation(shot).T + np.array(shot['tvec'], np.float64)
    u = (shot['f_px'] * cam[..., 0] / cam[..., 2] + shot['cx']) / FRAME[0]
    v = 1.0 - (shot['f_px'] * cam[..., 1] / cam[..., 2] + shot['cy']) / FRAME[1]
    return fade_at(u, v, fade)


def min_fade(plate_index, plate, x, y, h, window):
    # 这张图集用的时间里，每个 texel 最小的淡出（白玉纹的增益用它）。window 是 [(盒子每帧的 dy, 相机, 淡出), ...]。淡出很平滑，隔 MIN_FADE_STEP 个 texel 算，再线性放回去
    rows = np.unique(np.append(np.arange(0, x.shape[0], MIN_FADE_STEP), x.shape[0] - 1))
    columns = np.unique(np.append(np.arange(0, x.shape[1], MIN_FADE_STEP), x.shape[1] - 1))
    grid = np.ix_(rows, columns)
    least = None
    for dy, shot, fade in window:
        f = plate_fade(dict(plate, dy=dy[plate_index]), x[grid], y[grid], h[grid], shot, fade)
        least = f if least is None else np.minimum(least, f)
    along = np.stack([np.interp(np.arange(x.shape[1]), columns, row) for row in least])
    return np.stack([np.interp(np.arange(x.shape[0]), rows, column) for column in along.T], axis=1)


def falloff(f, band):
    t = np.clip((f - band[0]) / (band[1] - band[0]), 0.0, 1.0)
    return 1.0 - t * t * (3.0 - 2.0 * t)


def array_strength(config, f, weight_mask):
    return (config['tint0'] + config['tint1'] * f * f) * falloff(f, config['fade_off']) * weight_mask


def pulled_strength(config, weight_mask):
    return config['depth_pulled'] * weight_mask


# ---------- 色带 ----------
def make_noise_table(seed):
    return np.random.RandomState(seed).uniform(-1.0, 1.0, NOISE_SIZE).astype(np.float32)


def _noise3(table, x, y, z):
    # 值噪声，三线性加 smoothstep，−1…1。不用任何外部库
    x = x.astype(np.float32)
    y = y.astype(np.float32)
    z = np.broadcast_to(np.float32(z), x.shape)
    ix, iy, iz = np.floor(x), np.floor(y), np.floor(z)
    fx, fy, fz = x - ix, y - iy, z - iz
    ix, iy, iz = ix.astype(np.int64), iy.astype(np.int64), iz.astype(np.int64)
    fx, fy, fz = fx * fx * (3.0 - 2.0 * fx), fy * fy * (3.0 - 2.0 * fy), fz * fz * (3.0 - 2.0 * fz)
    a, b, c = NOISE_PRIMES
    mask = NOISE_SIZE - 1

    def corner(dx, dy, dz):
        return table[((ix + dx) * a ^ (iy + dy) * b ^ (iz + dz) * c) & mask]
    z0 = (corner(0, 0, 0) * (1 - fx) + corner(1, 0, 0) * fx) * (1 - fy) + (corner(0, 1, 0) * (1 - fx) + corner(1, 1, 0) * fx) * fy
    z1 = (corner(0, 0, 1) * (1 - fx) + corner(1, 0, 1) * fx) * (1 - fy) + (corner(0, 1, 1) * (1 - fx) + corner(1, 1, 1) * fx) * fy
    return z0 * (1 - fz) + z1 * fz


def grain_field(config, table, x, y, h, row, k):
    # 盒面坐标 (x, y, h) 上色带的值（ln 线性值，亮为正）。场在棱上连续：不同的面只是同一个函数取不同的坐标
    g = config['grain']
    angle = math.radians(g['angle'])
    cosine, sine = math.cos(angle), math.sin(angle)
    u = x * cosine + y * sine + k * g['k_shift']
    v = y * cosine - x * sine + (L.T - h) * g['h_slope']
    w = k / g['k_scale'] + row * ROW_OFFSET
    off = NOISE_OFFSETS
    warp = g['warp'] * _noise3(table, u / g['warp_u'], v / g['warp_v'], w + off['warp'])
    # 折：噪声的绝对值在过零的地方有折痕
    fold = g['fold'] * np.abs(_noise3(table, u / g['fold_u'], v / (g['warp_v'] * 2.0), w + off['fold']))
    bent = v + warp + fold
    band = np.zeros_like(warp)
    along, scale, gain = 1.0, 1.0, 1.0
    for _ in range(BAND_OCTAVES):
        band += gain * _noise3(table, u * along / g['band_u'], bent * scale / g['band_v'], w * scale + off['band'])
        along *= BAND_STRETCH
        scale *= 2.0
        gain *= BAND_GAIN
    contour = _noise3(table, u / g['line_u'], bent / g['line_v'], w + off['line']) / g['line_s']
    pair = contour * np.exp(-contour * contour) * PAIR_NORM
    t = np.clip((_noise3(table, u / g['mask_u'], bent / g['mask_v'], w + off['mask']) - g['mask'][0]) / (g['mask'][1] - g['mask'][0]), 0.0, 1.0)
    return g['band'] * band + g['line'] * pair * t * t * (3.0 - 2.0 * t)


def grain_gain(config, f):
    # 阵列：淡出按 (1 − f) 压对比度，先除掉，淡出之后的深度基本不随 f 变
    g = config['grain']
    return falloff(f, g['fade_off']) / (1.0 - np.minimum(f, g['fade_cap']))


def chart_grid(chart, width, height):
    # 块里每个 texel 中心的 (u, v)，含义看块：正面 (x, y)，顶面 (x, h)，近端面 (y, h)
    tx, ty = np.meshgrid(np.arange(width) + 0.5, np.arange(height) + 0.5)
    return (chart.u_range[0] + tx / width * (chart.u_range[1] - chart.u_range[0]),
            chart.v_range[0] + ty / height * (chart.v_range[1] - chart.v_range[0]))


def top_profile_field(config, h, row):
    # 顶面的 h 剖面（ln 线性值，淡出之前）。row 是排号，表外的排用最近的；'pulled' 是抽出盒
    table = config['top_profile']
    key = row if row == 'pulled' else str(min(max(row, TOP_ROWS[0]), TOP_ROWS[1]))
    field = np.interp(h, table['h'], table['rows'][key]).astype(np.float32)
    # 不改顶面的平均亮度
    return field - field.mean()


def gold_side_tint(config, plate, face):
    # 导光盒旁边这块盒子这个面的颜色系数（ln 线性值，淡出之后）。没有就是 None
    table = config.get('gold_side')
    if not table or plate.get('r') not in table['rows']:
        return None
    entry = table['k'].get(str(plate.get('k', 0)))
    if not entry or face not in entry:
        return None
    return np.array(entry[face], np.float32)


def near_edge_factor(config, chart, height):
    # 近端面块每一行（h）的系数，形状 H×1×1，可以直接乘图集的一块
    h = chart.v_range[0] + (np.arange(height) + 0.5) / height * (chart.v_range[1] - chart.v_range[0])
    t = np.clip((h - config['near_edge'][0]) / (config['near_edge'][1] - config['near_edge'][0]), 0.0, 1.0)
    return (1.0 - config['depth_edge'] * t * t * (3.0 - 2.0 * t))[:, None, None]
