# array_motion 的烘焙计划（方案和记录见 docs/lab-notes/array-motion.md M2）：
#   写 shots/motion_v.json（V 形，24.0s 这一帧）、shots/motion_cone.json（锥，26.0s 这一帧：相机、抽出盒是 26.0 的，dy 和 motion_24_27.json 最后一帧一样），格式同 0026.json；
#   算整段的盒子并集，两张图集用同一份清单、同一个 tile 序号；能复用的 tile 从静帧的目录链接过来，打印要补烘的盒子。
#   第三张（--new-layouts，盒子升走以后，27.6s 这一帧，加槽里的片光，见 array-motion.md M3）用同一份清单；grain_window 是这张图集在动画里用的时间（从 atlas_mix 的轨道算）。
# 复用的判据：这块盒子的 dy 和那张静帧的排布差不到 REUSE_MAX_DY_PC，旁边的盒子（同排 k±1，邻排 k±1）差不到 NEIGHBOR_MAX_DY_PC。
# 某张图集的时间窗里看不到的盒子不用烘，等另一张烘完用 --fill 抄过去（三张图集的 tile 集合才一样）。
# 抽出盒按高度：--pulled-layouts 是 M2 的（shots/motion_p<高度>.json，发光列同锥，−305、−971 直接用静帧的图）。
#   --new-layouts 是 M3 的（shots/motion_h<高度><后缀>.json，七个高度全部另存，发光列同那个时候用的阵列图集，带动画的抽出盒材质，SLOT_SHEET_FROM_DY 以上的高度带槽里的片光）。静帧的 bake_0024_pulled、bake_0026_pulled 不动。
# 用法（从 tools/blender/solve 跑，要 cv2）：motion_bake_plan.py [--write] [--fill] [--pulled-layouts]
#   不带参数只打印；--write 写两份排布、链接 tile；--fill 把一张有、另一张没有的 tile 抄过去（补烘都完了再跑）
#   --new-layouts <后缀> [--pulled-only]：读 motion_24_27<后缀>.json，写第三张和抽出盒七个高度的排布（motion_up<后缀>、motion_h<高度><后缀>），打印 V、锥白玉纹的窗口
import json
import os
import shutil
import sys

import numpy as np

import path_common as C

SHOTS = os.path.join(C.ROOT, 'tools', 'blender', 'shots')
LOCAL = os.path.join(C.ROOT, 'assets', 'local', 'cassette')
MOTION_FILE = os.path.join(SHOTS, 'motion_24_27.json')
MATERIALS = os.path.join(C.ROOT, 'lab', 'materials')
FRAME_24 = 5
FRAME_26 = 55
FRAME_UP = 95    # f095 = 27.60s：第三张图集的相机和抽出盒。盒子已经升走（dy −2644）
# 两张图集混的时间窗（秒）：窗外这张图集用不到。留一点余量，atlas_mix 定下来还在里面
V_UNTIL = 25.2
CONE_FROM = 24.24
REUSE_MAX_DY_PC = 5.0
# 旁边的盒子动得少，这块的光变不了多少：r=−1 的右臂只动了 +22 PC 以内（盒高的 1%），r=0 那几块是画面上最要紧的，有第二遍，不值得换成一遍的
NEIGHBOR_MAX_DY_PC = 50.0
# 这块盒子在画面上露出这么多像素才算看得到
MIN_VISIBLE_PX = 30
# 淡出超过这个就算看不到（方案：f>0.98 的可以不补）。淡出用静帧的两份配方，按时间取
MAX_FADE = 0.98
# 算并集时隔几帧看一次
FRAME_STEP = 2
SWITCH_FADE_TIME = 25.0
# 发光列（bake_shot.py 读）：V 是 24.0s（array-0024.md 阶段 B），抽出盒那片关掉；锥是 26.0s（build_shot_0026.py），抽出盒那片留着
GOLD_V = dict(k=-1, rows=[1, 2, 3], strength=1.15, pulled_sheet=False)
GOLD_CONE = dict(k=0, rows=[-1, 0, 2, 3], strength=1.0, pulled_sheet=True)
# 第三张：现状光加槽里的片光（亮度、颜色在 cassette_materials.SLOT_SHEET）
GOLD_UP = dict(GOLD_CONE, slot_sheet={})
UV_FILE = 'aux.npy'
# M2 新烘的抽出盒高度（--pulled-layouts）
M2_PULLED_HEIGHTS = (-650, -1400, -1765, -2200, -2740)
# M3 抽出盒的高度（dy，--new-layouts，全部另存，带动画的抽出盒材质）。比 SLOT_SHEET_FROM_DY 高的带片光
PULLED_HEIGHTS = (-305, -650, -971, -1400, -1765, -2200, -2740)
SLOT_SHEET_FROM_DY = -971
# 盒子还在槽里的高度（−971 以下）吸收用默认：发光片透进来，cassette_materials.PULLED_MOTION 的低吸收会让整块太亮（26.0 盒面 |dL| 3.7 → 9.3）。升走以后没有这个问题
IN_SLOT_ABSORB = 0.8
# 这个高度以下（dy 更大）盒子还在 V 的时候，发光列按 V
PULLED_V_FROM_DY = -305


def fade_recipe(name):
    import re
    text = open(os.path.join(MATERIALS, name + '.tres'), encoding='utf-8').read()

    def numbers(key):
        return [float(v) for v in re.search(r'shader_parameter/%s = (?:\w+\()?([-0-9., ]+)\)?' % key, text).group(1).split(',')]
    return dict(strength=numbers('fade_strength')[0], center=numbers('fade_center'), axes=numbers('fade_axes'), power=numbers('fade_power')[0], range=numbers('fade_range'))


def fade_at(u, v, p):
    # 公式和 vt_screen_fade.gdshaderinc 一样，u、v 是画面坐标，v 向上
    right, left, up, down = p['axes']
    dx, dy = u - p['center'][0], v - p['center'][1]
    dx, dy = dx / np.where(dx < 0, left, right), dy / np.where(dy > 0, up, down)
    r = (np.abs(dx) ** p['power'] + np.abs(dy) ** p['power']) ** (1.0 / p['power'])
    t = np.clip((r - p['range'][0]) / (p['range'][1] - p['range'][0]), 0.0, 1.0)
    return p['strength'] * t * t * (3.0 - 2.0 * t)


def grain_window(frames, stage):
    """这张图集（0 V，1 锥，2 升走以后）在动画里用的时间：图集位置离它不到 1 的那段。"""
    used = [f['t'] for f in frames if abs(f['atlas_mix'] - stage) < 1.0]
    return [used[0], used[-1]]


def layout_of(motion, frame, gold, name, window=None):
    root = dict(frame_s=frame['t'], f_px=motion['f_px'], cx=motion['cx'], cy=motion['cy'], rvec=frame['rvec'], tvec=frame['tvec'],
                pulled=dict(dx=frame['pulled_dx'], dy=frame['pulled_dy'], dz=frame['pulled_dz']), pitch=motion['pitch'], row_spacing=motion['row_spacing'], gold=gold, grain_window=window,
                plates=[dict(r=p['r'], k=p['k'], dx=p['dx'], dy=v, dz=p['dz']) for p, v in zip(motion['plates'], frame['dy'])])
    path = os.path.join(SHOTS, name + '.json')
    with open(path, 'w', encoding='utf-8') as fh:
        json.dump(root, fh, indent=0)
    print('写好', path)
    return root


def visible_sets(motion):
    """每帧看得到的盒子（挡住的、淡出的不算）。返回 {帧号: set(盒序号)}。"""
    fade_24, fade_26 = fade_recipe('baked_light_0024'), fade_recipe('baked_light_0026')
    plates = motion['plates']
    yy, xx = np.mgrid[0:C.FRAME_H, 0:C.FRAME_W]
    u, v = (xx + 0.5) / C.FRAME_W, 1.0 - (yy + 0.5) / C.FRAME_H
    fades = (fade_at(u, v, fade_24), fade_at(u, v, fade_26))
    result = {}
    for index in range(1, len(motion['frames']) + 1, FRAME_STEP):
        frame = motion['frames'][index - 1]
        cam = (np.array(frame['rvec'], float), np.array(frame['tvec'], float), float(motion['f_px']))
        placed = [dict(p, dy=d) for p, d in zip(plates, frame['dy'])]
        labels = np.zeros((C.FRAME_H, C.FRAME_W), np.int32)
        C.raster(cam, placed, labels=labels, pulled=dict(dx=frame['pulled_dx'], dy=frame['pulled_dy'], dz=frame['pulled_dz']))
        fade = fades[0] if frame['t'] < SWITCH_FADE_TIME else fades[1]
        seen = labels[fade < MAX_FADE] // 16
        counts = np.bincount(seen.ravel())
        visible = set()
        for n, p in enumerate(plates):
            code = C.plate_key_index(p) + 1
            if code < len(counts) and counts[code] >= MIN_VISIBLE_PX:
                visible.add(n)
        result[index] = visible
    return result


def neighbors(index_of, row, k):
    for r in (row - 1, row, row + 1):
        for j in (k - 1, k, k + 1):
            if (r, j) in index_of:
                yield index_of[(r, j)]


def reusable(motion_dy, static_plates, plates):
    """plates 的顺序。静帧排布里没有的（k<−20）当成动过。"""
    static = {(p['r'], p['k']): p['dy'] for p in static_plates}
    change = np.array([abs(d - static[(p['r'], p['k'])]) if (p['r'], p['k']) in static else np.inf for p, d in zip(plates, motion_dy)])
    index_of = {(p['r'], p['k']): n for n, p in enumerate(plates)}
    ok = [change[n] <= REUSE_MAX_DY_PC and all(change[m] <= NEIGHBOR_MAX_DY_PC for m in neighbors(index_of, p['r'], p['k'])) for n, p in enumerate(plates)]
    return np.array(ok), change > REUSE_MAX_DY_PC


def key_of(plate):
    return 'r%d_k%d' % (plate['r'], plate['k'])


def link(source, target):
    if os.path.exists(target):
        return
    os.makedirs(os.path.dirname(target), exist_ok=True)
    os.link(source, target)


def write_new_layouts(motion, suffix):
    # 第三张和抽出盒各高度的排布、窗口。V、锥不重烘，排布不动；白玉纹的窗口在 --lines 的命令行给（打印出来）
    frames = motion['frames']
    if '--pulled-only' not in sys.argv:
        layout_of(motion, frames[FRAME_UP - 1], GOLD_UP, 'motion_up' + suffix, grain_window(frames, 2))
    for height in PULLED_HEIGHTS:
        frame = min(frames, key=lambda f: abs(f['pulled_dy'] - height))
        root = dict(frame, pulled_dy=float(height), pulled_dx=motion['pulled']['dx'], pulled_dz=motion['pulled']['dz'])
        gold = GOLD_V if height >= PULLED_V_FROM_DY else GOLD_UP if height < SLOT_SHEET_FROM_DY else GOLD_CONE
        look = dict(absorb=IN_SLOT_ABSORB) if height >= SLOT_SHEET_FROM_DY else {}
        layout_of(motion, root, dict(gold, pulled_motion=look), 'motion_h%d%s' % (-height, suffix))
    print('白玉纹的窗口：V %s，锥 %s，升走后 %s' % (grain_window(frames, 0), grain_window(frames, 1), grain_window(frames, 2)))


def main():
    write = '--write' in sys.argv
    fill = '--fill' in sys.argv
    if '--new-layouts' in sys.argv:
        suffix = sys.argv[sys.argv.index('--new-layouts') + 1]
        with open(MOTION_FILE.replace('.json', suffix + '.json'), encoding='utf-8') as fh:
            write_new_layouts(json.load(fh), suffix)
        return
    with open(MOTION_FILE, encoding='utf-8') as fh:
        motion = json.load(fh)
    frames = motion['frames']
    plates = motion['plates']
    if '--pulled-layouts' in sys.argv:
        for height in M2_PULLED_HEIGHTS:
            frame = min(frames, key=lambda f: abs(f['pulled_dy'] - height))
            root = dict(frame, pulled_dy=float(height), pulled_dx=motion['pulled']['dx'], pulled_dz=motion['pulled']['dz'])
            print('%d：%.2fs（这一帧 dy %.0f）' % (height, frame['t'], frame['pulled_dy']))
            layout_of(motion, root, GOLD_CONE, 'motion_p%d' % -height)
            target = os.path.join(LOCAL, 'bake_motion_p%d_pulled_tiles' % -height)
            link(os.path.join(LOCAL, 'bake_0026_pulled_tiles', UV_FILE), os.path.join(target, UV_FILE))
        return
    v_dir = os.path.join(LOCAL, 'bake_motion_v_tiles')
    cone_dir = os.path.join(LOCAL, 'bake_motion_cone_tiles')
    if fill:
        for src, dst in ((v_dir, cone_dir), (cone_dir, v_dir)):
            copied = 0
            for name in os.listdir(src):
                if name.endswith('.npy') and name != UV_FILE and not os.path.exists(os.path.join(dst, name)):
                    shutil.copy(os.path.join(src, name), os.path.join(dst, name))
                    copied += 1
            print('抄到 %s：%d 块' % (dst, copied))
        return
    visible = visible_sets(motion)
    in_v = set().union(*[s for i, s in visible.items() if frames[i - 1]['t'] <= V_UNTIL])
    in_cone = set().union(*[s for i, s in visible.items() if frames[i - 1]['t'] >= CONE_FROM])
    union = in_v | in_cone
    print('并集 %d 块（V 时间窗 %d，锥时间窗 %d），网格 %d' % (len(union), len(in_v), len(in_cone), int(np.ceil(np.sqrt(len(union))))))
    plates_24 = C.load_shot(os.path.join(SHOTS, '0024.json'))['plates']
    plates_26 = C.load_shot(os.path.join(SHOTS, '0026.json'))['plates']
    reuse_v, moved_v = reusable(frames[FRAME_24 - 1]['dy'], plates_24, plates)
    reuse_cone, moved_cone = reusable(frames[-1]['dy'], plates_26, plates)
    print('动过的盒子：V %d，锥 %d' % (moved_v.sum(), moved_cone.sum()))
    for name, window, reuse, static_dir, target_dir in (('motion_v', in_v, reuse_v, 'bake_0024', v_dir), ('motion_cone', in_cone, reuse_cone, 'bake_0026', cone_dir)):
        have = {key_of(plates[n]) for n in window if reuse[n] and os.path.exists(os.path.join(LOCAL, static_dir + '_tiles', key_of(plates[n]) + '.npy'))}
        todo = [n for n in sorted(window) if key_of(plates[n]) not in have]
        print('%s：复用 %d，补烘 %d' % (name, len(have), len(todo)))
        print('  --plates "%s"' % ' '.join('%d,%d' % (plates[n]['r'], plates[n]['k']) for n in todo))
        if write:
            for key in have:
                link(os.path.join(LOCAL, static_dir + '_tiles', key + '.npy'), os.path.join(target_dir, key + '.npy'))
                second = os.path.join(LOCAL, static_dir + '_tiles2', key + '.npy')
                if os.path.exists(second):
                    link(second, os.path.join(target_dir + '2', key + '.npy'))
            link(os.path.join(LOCAL, static_dir + '_tiles', UV_FILE), os.path.join(target_dir, UV_FILE))
    if write:
        layout_of(motion, frames[FRAME_24 - 1], GOLD_V, 'motion_v')
        # 26.0 这一帧：相机、抽出盒（−971）是静帧 0026 那一刻，dy 和最后一帧一样（25.40s 起阵列不动）
        layout_of(motion, frames[FRAME_26 - 1], GOLD_CONE, 'motion_cone')


if __name__ == '__main__':
    main()
