# 淡出跟什么走：阵列静止、相机转的一段（26.0 → 27.x），只看原片，跟踪同一个盒面点。亮度变了多少；屏幕淡出预测变多少；跟着世界的淡出预测不变。从项目根目录跑：
#   fade_track.py 序列目录 [--first f056.png] [--first-t 26.0] [--t0 26.04] [--times 26.52,26.88,27.04,27.16] [--step 0.04]
# 序列是连续抽的帧（--first 对应 --first-t，往后每帧 --step 秒），相机取 shots/path_24_27_frames.json 里最近的一帧，淡出参数读配方。只用顶面中线上的点。
import argparse
import json
import os
import sys

import cv2
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.dont_write_bytecode = True
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.normpath(os.path.join(HERE, '..')))
import path_common as C
from recipe7_common import fade_at, fade_recipe, to_encoded, to_linear

FRAMES_FILE = 'tools/blender/shots/path_24_27_frames.json'
XS = np.arange(150, 2900, 150.0)
TOP_MID_H = 75
F_MAX = 0.8
EDGE_PX = 4
BG = to_linear(np.array((226, 230, 235), np.float32) / 255)  # BGR


def read(path):
    return cv2.imdecode(np.fromfile(path, np.uint8), cv2.IMREAD_COLOR).astype(np.float32) / 255


def cam_of(frame):
    return (np.array(frame['rvec'], float), np.array(frame['tvec'], float), float(frame['f_px']))


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('seq')
    parser.add_argument('--first', default='f056.png')
    parser.add_argument('--first-t', type=float, default=26.0)
    parser.add_argument('--t0', type=float, default=26.04)
    parser.add_argument('--times', default='26.52,26.88,27.04,27.16')
    parser.add_argument('--step', type=float, default=0.04)
    args = parser.parse_args()
    names = sorted(os.listdir(args.seq))
    first = names.index(args.first)

    def image_at(t):
        return read(os.path.join(args.seq, names[first + int(round((t - args.first_t) / args.step))]))

    frames = sorted(json.load(open(FRAMES_FILE, encoding='utf-8')).values(), key=lambda f: f['t'])
    shot = C.load_shot()
    recipe = fade_recipe()
    ui = np.zeros((C.FRAME_H, C.FRAME_W), bool)
    for x0, x1, y0, y1 in C.UI_RECTS:
        ui[y0:y1, x0:x1] = True

    def labels_of(cam):
        labels = np.zeros((C.FRAME_H, C.FRAME_W), np.int32)
        C.raster(cam, shot['plates'], labels=labels, pulled=None)
        return labels

    def fade(q):
        return float(fade_at(np.array((q[0] + 0.5) / C.FRAME_W), np.array(1 - (q[1] + 0.5) / C.FRAME_H), recipe))

    f0 = min(frames, key=lambda f: abs(f['t'] - args.t0))
    cam0 = cam_of(f0)
    lab0, im0 = labels_of(cam0), image_at(f0['t'])
    for t1 in (float(v) for v in args.times.split(',')):
        f1 = min(frames, key=lambda f: abs(f['t'] - t1))
        cam1 = cam_of(f1)
        lab1, im1 = labels_of(cam1), image_at(f1['t'])
        rows = []
        for p in shot['plates']:
            code = (C.plate_key_index(p) + 1) * 16  # 顶面
            points = C.plate_points(p, [(x, 0, TOP_MID_H) for x in XS])
            for a, b in zip(C.project(cam0, points), C.project(cam1, points)):
                u0, v0, u1, v1 = [int(round(c)) for c in (a[0], a[1], b[0], b[1])]
                if not (EDGE_PX <= u0 < C.FRAME_W - EDGE_PX and EDGE_PX <= v0 < C.FRAME_H - EDGE_PX and EDGE_PX <= u1 < C.FRAME_W - EDGE_PX and EDGE_PX <= v1 < C.FRAME_H - EDGE_PX):
                    continue
                if lab0[v0, u0] != code or lab1[v1, u1] != code or ui[v0, u0] or ui[v1, u1]:
                    continue
                c0 = np.median(im0[v0 - 1:v0 + 2, u0 - 2:u0 + 3].reshape(-1, 3), axis=0)
                c1 = np.median(im1[v1 - 1:v1 + 2, u1 - 2:u1 + 3].reshape(-1, 3), axis=0)
                fa, fb = fade(a), fade(b)
                if fa > F_MAX:
                    continue
                light = BG * (to_linear(c0) / BG) ** (1 / (1 - fa))
                predicted = to_encoded(BG * (light / BG) ** (1 - fb))
                rows.append((c0.mean() * 255, c1.mean() * 255, predicted.mean() * 255, b[0] - a[0], b[1] - a[1]))
        r = np.array(rows)
        actual, predicted = r[:, 1] - r[:, 0], r[:, 2] - r[:, 0]
        print('t=%.2f 点数 %d，屏幕位移均值 (%.0f, %.0f)' % (f1['t'], len(r), r[:, 3].mean(), r[:, 4].mean()))
        print('   实际变化 |ΔL| %.2f（也就是跟着世界的淡出的残差）；屏幕淡出预测的残差 %.2f；相关 %.2f；斜率（实际 / 预测）%.2f' % (
            np.abs(actual).mean(), np.abs(actual - predicted).mean(), np.corrcoef(actual, predicted)[0, 1], (actual * predicted).sum() / (predicted * predicted).sum()))


main()
