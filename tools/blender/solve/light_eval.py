# 第 5 步：用 26s 的光渲别的时刻（盒子按量到的 dy 摆），和原片比，只回答光差多少、差在哪，不拟合。
# 出 light_<时刻>.jpg：左原片右 Cycles，全图缩到 960 宽，下面一块放大裁切。再按面分组读原片和 Cycles 的颜色（方块、端面、板面、顶面）。
# 用法：light_eval.py 原片.png Cycles.png 排布.json 输出.jpg [--crop x0 y0 x1 y1] [--ref 26s原片.png 26s排布.json] [--baked-fade 加了淡出的图.png]
#   --baked-fade 时输入是关了淡出的 Cycles，这里加上 baked_light_0026 的屏幕淡出（Cycles 配方里那份 FOG 是旧的，Godot 用的是这份）
#   --ref 时同时读 26.0s 原片同一批盒子的同一个面，比原片自己这两刻差多少（方块是不透明的，直接读光强）
import json
import sys

import numpy as np
import cv2

import path_common as C

FACES = {0: 'top', 1: 'end', 2: 'front', 3: 'block_top', 4: 'block_front'}
MIDDLE = (500, 1450, 300, 850)   # 画面中间（淡出少的地方）：x0, x1, y0, y1
HALF_WIDTH = 960
ERODE_PX = 2
MIN_FACE_PIXELS = 30


# baked_light_0026.tres 的淡出（着色器 baked_light.gdshader 的 screen_fade）：不重新拟合，直接用
BAKED_FADE = dict(center=(0.706, 0.269), axes=(0.372, 1.189, 0.625, 0.282), power=2.668, range=(0.094, 1.035), color=(0.9216, 0.902, 0.8863))
PULLED_FACES = 16


def srgb_to_linear(c):
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def linear_to_srgb(c):
    return np.where(c <= 0.0031308, c * 12.92, 1.055 * np.maximum(c, 1e-6) ** (1 / 2.4) - 0.055)


def apply_baked_fade(image, labels):
    """把 baked_light_0026 的屏幕淡出加到关了淡出的 Cycles 图上：显示线性值的对数空间里混向背景，抽出盒不淡。"""
    h, w = image.shape[:2]
    y, x = np.mgrid[0:h, 0:w]
    dx = (x + 0.5) / w - BAKED_FADE['center'][0]
    dy = 1.0 - (y + 0.5) / h - BAKED_FADE['center'][1]
    dx = dx / np.where(dx < 0, BAKED_FADE['axes'][1], BAKED_FADE['axes'][0])
    dy = dy / np.where(dy > 0, BAKED_FADE['axes'][2], BAKED_FADE['axes'][3])
    p = BAKED_FADE['power']
    r = (np.abs(dx) ** p + np.abs(dy) ** p) ** (1.0 / p)
    t = np.clip((r - BAKED_FADE['range'][0]) / (BAKED_FADE['range'][1] - BAKED_FADE['range'][0]), 0.0, 1.0)
    f = t * t * (3.0 - 2.0 * t)
    pulled = (C.plate_key_index(dict(r=1, k=0)) + 1) * 16
    f[(labels >= pulled) & (labels < pulled + PULLED_FACES)] = 0.0
    color = np.array(BAKED_FADE['color'][::-1], np.float32)    # BGR；配方里的颜色是 sRGB 编码值
    linear = srgb_to_linear(np.clip(image.astype(np.float32) / 255.0, 1e-4, 1.0))
    target = srgb_to_linear(color)
    mixed = target * (linear / target) ** (1.0 - f[..., None])
    return np.clip(linear_to_srgb(mixed) * 255.0 + 0.5, 0, 255).astype(np.uint8)


def plate_labels(layout):
    cam = (np.array(layout['rvec'], float), np.array(layout['tvec'], float), float(layout['f_px']))
    labels = np.zeros((C.FRAME_H, C.FRAME_W), np.int32)
    C.raster(cam, layout['plates'], labels=labels, pulled=layout['pulled'])
    edge = np.zeros(labels.shape, np.uint8)
    edge[:, 1:] |= (labels[:, 1:] != labels[:, :-1]).astype(np.uint8)
    edge[1:, :] |= (labels[1:, :] != labels[:-1, :]).astype(np.uint8)
    inner = cv2.dilate(edge, np.ones((2 * ERODE_PX + 1, 2 * ERODE_PX + 1), np.uint8)) == 0
    return labels, inner


def face_colors(image, labels, inner, plate):
    """这块盒子每个面的平均颜色（BGR → (R, G, B)）和像素数。"""
    own = (C.plate_key_index(plate) + 1) * 16
    result = {}
    for index, name in FACES.items():
        mask = (labels == own + index) & inner
        if mask.sum() >= MIN_FACE_PIXELS:
            c = image[mask].mean(axis=0)
            result[name] = (float(c[2]), float(c[1]), float(c[0]), int(mask.sum()))
    return result


def main():
    argv = sys.argv[1:]

    def arg(name, default=None, n=1):
        if name not in argv:
            return default
        i = argv.index(name)
        return argv[i + 1] if n == 1 else argv[i + 1:i + 1 + n]

    orig_path, cycles_path, layout_path, out_path = argv[:4]
    orig = C.read_image(orig_path)
    cycles = C.read_image(cycles_path)
    with open(layout_path, encoding='utf-8') as fh:
        layout = json.load(fh)
    labels, inner = plate_labels(layout)
    # 关了淡出的 Cycles 加上 baked_light_0026 的淡出，存一张给 grid_eval.py 比
    faded_out = arg('--baked-fade')
    if faded_out:
        cycles = apply_baked_fade(cycles, labels)
        C.write_image(faded_out, cycles)
    # 对比图
    top = np.hstack([cv2.resize(a, (HALF_WIDTH, HALF_WIDTH * C.FRAME_H // C.FRAME_W), interpolation=cv2.INTER_AREA) for a in (orig, cycles)])
    x0, y0, x1, y1 = [int(v) for v in arg('--crop', ['900', '430', '1500', '830'], 4)]
    zoom = HALF_WIDTH / (x1 - x0)
    bottom = np.hstack([cv2.resize(a[y0:y1, x0:x1], None, fx=zoom, fy=zoom, interpolation=cv2.INTER_CUBIC) for a in (orig, cycles)])
    C.write_image(out_path, np.vstack([top, bottom]), quality=92)
    # 按面读颜色
    ref = None
    ref_args = arg('--ref', None, 2)
    if ref_args:
        ref_image = C.read_image(ref_args[0])
        with open(ref_args[1], encoding='utf-8') as fh:
            ref_layout = json.load(fh)
        ref_labels, ref_inner = plate_labels(ref_layout)
        ref_plates = {(p['r'], p['k']): p for p in ref_layout['plates']}
        ref = (ref_image, ref_labels, ref_inner, ref_plates)
    # 选的盒子：画面中间、原片里淡出少的
    groups = {}
    for plate in layout['plates']:
        anchor = C.project((layout['rvec'], layout['tvec'], layout['f_px']), C.plate_points(plate, [(C.BLOCK_X0, C.BLOCK_Y0, C.BLOCK_H1)]))[0]
        if not (MIDDLE[0] <= anchor[0] <= MIDDLE[1] and MIDDLE[2] <= anchor[1] <= MIDDLE[3]):
            continue
        a = face_colors(orig, labels, inner, plate)
        b = face_colors(cycles, labels, inner, plate)
        c = None
        if ref:
            rp = ref[3].get((plate['r'], plate['k']))
            if rp is not None:
                # 26s 里这块盒子也要在画面中间，否则淡出不一样，比的不是光
                ra = C.project((ref_layout['rvec'], ref_layout['tvec'], ref_layout['f_px']), C.plate_points(rp, [(C.BLOCK_X0, C.BLOCK_Y0, C.BLOCK_H1)]))[0]
                if MIDDLE[0] <= ra[0] <= MIDDLE[1] and MIDDLE[2] <= ra[1] <= MIDDLE[3]:
                    c = face_colors(ref[0], ref[1], ref[2], rp)
        for name in a:
            if name in b:
                groups.setdefault(name, []).append((a[name], b[name], c.get(name) if c else None))
    # 画面中间的亮度、冷暖分布：暗谷（P5）、中间（P50）、亮线（P95、P99），遮掉 UI
    mask = np.zeros(labels.shape, bool)
    mask[MIDDLE[2]:MIDDLE[3], MIDDLE[0]:MIDDLE[1]] = True
    for x0, x1, y0, y1 in C.UI_RECTS:
        mask[y0:y1, x0:x1] = False
    for name, image in (('原片', orig), ('Cycles', cycles)):
        f = image.astype(np.float32)
        L = f.mean(axis=2)[mask]
        warm = (f[..., 2] - f[..., 0])[mask]
        low = L <= np.percentile(L, 10)
        high = L >= np.percentile(L, 95)
        print('  %-6s L P5/P50/P95/P99 %3.0f/%3.0f/%3.0f/%3.0f；R-B 中值 %2.0f，最暗 10%% 的 R-B %2.0f，最亮 5%% 的 R-B %2.0f' % (name, *np.percentile(L, (5, 50, 95, 99)), np.median(warm), warm[low].mean(), warm[high].mean()))
    print('中间 %d 组面（方块锚点在 x 500–1450、y 300–850）：原片 / Cycles / 26s 原片同一批面（R,G,B，L=三通道平均，R−B）' % sum(len(v) for v in groups.values()))
    for name in ('block_top', 'block_front', 'end', 'front', 'top'):
        items = groups.get(name, [])
        if not items:
            continue
        o = np.array([i[0][:3] for i in items])
        y = np.array([i[1][:3] for i in items])
        line = '  %-11s n=%2d 原片 (%3.0f,%3.0f,%3.0f) L%.0f R-B%.0f | Cycles (%3.0f,%3.0f,%3.0f) L%.0f R-B%.0f | 差 L%+.1f R-B%+.1f' % (
            name, len(items), *o.mean(axis=0), o.mean(), (o[:, 0] - o[:, 2]).mean(), *y.mean(axis=0), y.mean(), (y[:, 0] - y[:, 2]).mean(), (y - o).mean(), ((y[:, 0] - y[:, 2]) - (o[:, 0] - o[:, 2])).mean())
        with_ref = [i for i in items if i[2] is not None]
        if with_ref:
            r = np.array([i[2][:3] for i in with_ref])
            oo = np.array([i[0][:3] for i in with_ref])
            line += ' | 26s 原片 (%3.0f,%3.0f,%3.0f) L%.0f R-B%.0f，这一刻减 26s：L%+.1f R-B%+.1f（%d 块）' % (
                *r.mean(axis=0), r.mean(), (r[:, 0] - r[:, 2]).mean(), (oo - r).mean(), ((oo[:, 0] - oo[:, 2]) - (r[:, 0] - r[:, 2])).mean(), len(with_ref))
        print(line)


if __name__ == '__main__':
    main()
