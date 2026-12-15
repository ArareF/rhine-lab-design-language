# 按原片低频修正烘好的图集。是修图，不是物理：光和材质解决不了的低频差（00:26 的暗谷）从原片量出来，乘进图集。
# 为什么用、留出帧验证见 docs/lab-notes/cassette-recipe7.md 的"主会话验收阶段 5"。
#
# 不用 Blender，用有 numpy、cv2 的 Python。从项目根目录跑：
#   1. 截没有修正的图（路径都写绝对路径）：
#      godot --path . res://lab/lab.tscn -- --shot=array_0026 --capture=<绝对路径>/raw.png --node.Array:bake_file=<绝对路径>/bake_0026.png
#   2. bake_lf.py <截图> [--config tools/blender/bake_lf_0026.json]
#   00:24 是 --shot=array、bake_0024.png，配置 tools/blender/bake_lf_0024.json。
#   array_motion 两张图集：bake_lf_motion_v.json、bake_lf_motion_cone.json，截图是 freeze_time=24.0、26.0（见 array-motion.md M2）。
# 输入的图集（--lines 的输出）不动。--lines、淡出、光改了都要重跑。
# 开关：镜头的 bake_file 指回没有修正的图集。
#
# 做法：屏幕上按面（顶面、近端面、正面、方块顶面、方块正面）算 ln(原片 / 我们) 的显示线性比值，只在同一类面的像素里做高斯低通，遮掉 UI。
# 投回图集每个 texel，除以 (1 − f) 换算到淡出之前（baked_light 的 out = bg × (light / bg) ^ (1 − f)），乘进光。
# 螺丝不动，抽出盒是另一张图集，也不动。
import argparse
import json
import os
import shutil
import sys
import types

import cv2
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.dont_write_bytecode = True
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(HERE, 'solve'))
# bake_layout 只在写 UV 时用 bmesh，这里只读它的块表
sys.modules.setdefault('bmesh', types.ModuleType('bmesh'))
import bake_layout as BL
import bake_lines as LN
import path_common as C

DEFAULT_CONFIG = os.path.join(HERE, 'bake_lf_0026.json')
# 标号图里的面序号（path_common.plate_faces 的顺序）对应图集的块
FACE_OF_CHART = dict(top=0, near=1, front=2, block_top=3, block_front=4)
PULLED_PLATE = dict(r=1, k=0)
# 低通时权重的底：离这类面很远的地方修正收到 0，不外推
WEIGHT_EPS = 0.02
MIN_LINEAR = 1e-3
PNG_COMPRESSION = 1


def read_rgb(path):
    return cv2.imdecode(np.fromfile(path, np.uint8), cv2.IMREAD_COLOR)[..., ::-1].astype(np.float32) / 255.0


def chart_masks(shot, ui_rects, seam_px):
    cam = (shot['rvec'], shot['tvec'], shot['f_px'])
    labels = np.zeros((C.FRAME_H, C.FRAME_W), np.int32)
    C.raster(cam, shot['plates'], labels=labels, pulled=shot['pulled'])
    ui = np.zeros(labels.shape, bool)
    for x0, x1, y0, y1 in ui_rects:
        ui[y0:y1, x0:x1] = True
    # 缝上的像素不要：标号变化的地方往外扩
    gx = np.diff(labels, axis=1, prepend=labels[:, :1]) != 0
    gy = np.diff(labels, axis=0, prepend=labels[:1]) != 0
    seam = cv2.dilate((gx | gy).astype(np.uint8), np.ones((2 * seam_px + 1, 2 * seam_px + 1), np.uint8)) > 0
    pulled_code = C.plate_key_index(PULLED_PLATE) + 1
    return {name: (labels > 0) & (labels % 16 == face) & (labels // 16 != pulled_code) & ~ui & ~seam
            for name, face in FACE_OF_CHART.items()}


def correction_fields(capture, film, masks, sigma):
    # 每类面一张屏幕上的 ln 比值低频场（显示线性，淡出之后）
    ratio = np.log(np.maximum(LN.to_linear(read_rgb(film)), MIN_LINEAR)) - np.log(np.maximum(LN.to_linear(read_rgb(capture)), MIN_LINEAR))
    fields = {}
    for name, mask in masks.items():
        weight = cv2.GaussianBlur(mask.astype(np.float32), (0, 0), sigma)
        value = cv2.GaussianBlur(ratio * mask[..., None], (0, 0), sigma)
        fields[name] = value / (weight[..., None] + WEIGHT_EPS)
        print('%-5s 场的 P1/P50/P99：%s' % (name, np.round(np.percentile(fields[name][mask], (1, 50, 99)), 3)), flush=True)
    return fields


def apply_fields(fields, shot, config):
    atlas = read_rgb(config['bake'])
    meta = json.load(open(os.path.splitext(config['bake'])[0] + '.json', encoding='utf-8'))
    tile_w, tile_h = meta['tile']
    columns = meta['grid'][0]
    scale = tile_w // BL.TILE_W
    fade = LN.fade_recipe(config['fade_recipe'])
    rotation = cv2.Rodrigues(np.array(shot['rvec'], np.float64))[0]
    translation = np.array(shot['tvec'], np.float64)
    charts = {name: BL.CHARTS[name] for name in FACE_OF_CHART}
    grids = {name: LN.chart_grid(c, c.w * scale, c.h * scale) for name, c in charts.items()}
    # 每个面在盒面坐标里的 (x, y, h)，前三个和 bake_shot.run_lines 一样。方块正面在方块顶面块的 h 上沿
    block_h = charts['block_top'].v_range[1]
    coords = dict(front=(grids['front'][0], grids['front'][1], np.full(grids['front'][0].shape, BL.BOX_H)),
                  top=(grids['top'][0], np.zeros(grids['top'][0].shape), grids['top'][1]),
                  near=(np.zeros(grids['near'][0].shape), grids['near'][0], grids['near'][1]),
                  block_front=(grids['block_front'][0], grids['block_front'][1], np.full(grids['block_front'][0].shape, block_h)),
                  block_top=(grids['block_top'][0], np.zeros(grids['block_top'][0].shape), grids['block_top'][1]))
    for plate, tile in zip(shot['plates'], meta['tile_of_plate']):
        if tile < 0:
            continue
        ox, oy = (tile % columns) * tile_w, (tile // columns) * tile_h
        for name, chart in charts.items():
            x, y, h = coords[name]
            world = np.stack((x + plate['dx'], y + plate['dy'], plate['dz'] - h), axis=-1)
            camera = world @ rotation.T + translation
            px = shot['f_px'] * camera[..., 0] / camera[..., 2] + shot['cx']
            py = shot['f_px'] * camera[..., 1] / camera[..., 2] + shot['cy']
            f = LN.fade_at(px / C.FRAME_W, 1.0 - py / C.FRAME_H, fade)
            d = cv2.remap(fields[name].astype(np.float32), px.astype(np.float32), py.astype(np.float32), cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE)
            if 'outside_taper_px' in config:
                # 运动镜头的图集：这一刻在画外的盒子量不到。画面边上的修正接着用，离开画面这么多像素内渐变到 0。直接切 0 的话，相机一转这条边就露在盒面上
                beyond = np.maximum.reduce([-px, px - C.FRAME_W, -py, py - C.FRAME_H, np.zeros_like(px)])
                d = d * np.clip(1.0 - beyond / config['outside_taper_px'], 0.0, 1.0)[..., None]
            d = np.clip(d / np.maximum(1.0 - f, config['fade_floor'])[..., None], -config['limit'], config['limit'])
            patch = atlas[oy + chart.y0 * scale:oy + (chart.y0 + chart.h) * scale, ox + chart.x0 * scale:ox + (chart.x0 + chart.w) * scale]
            patch[:] = LN.to_encoded(LN.to_linear(patch) * np.exp(d))
    result = (atlas[..., ::-1] * 255.0 + 0.5).astype(np.uint8)
    ok, buffer = cv2.imencode('.png', result, [cv2.IMWRITE_PNG_COMPRESSION, PNG_COMPRESSION])
    if not ok:
        raise RuntimeError('图集编码失败')
    with open(config['out'], 'wb') as output:
        output.write(buffer.tobytes())
    shutil.copy(os.path.splitext(config['bake'])[0] + '.json', os.path.splitext(config['out'])[0] + '.json')


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('capture')
    parser.add_argument('--config', default=DEFAULT_CONFIG)
    args = parser.parse_args()
    config = json.load(open(args.config, encoding='utf-8'))
    shot = C.load_shot(config['shot'])
    masks = chart_masks(shot, config['ui'], config['seam_px'])
    fields = correction_fields(args.capture, config['film'], masks, config['sigma_px'])
    apply_fields(fields, shot, config)
    print('写好 %s' % config['out'], flush=True)


main()
