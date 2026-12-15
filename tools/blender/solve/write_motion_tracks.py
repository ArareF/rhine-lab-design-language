# 把光的轨道写进 shots/motion_24_27.json 的每一帧（方案和记录见 docs/lab-notes/array-motion.md M2）。write_motion.py 重跑以后要再跑一次。
# 轨道的来源是 shots/motion_tracks.json（关键时刻的值，人和拟合工具都改这份）：
#   atlas_mix：      [{"t": 秒, "v": 0–2}]，0 是 V，1 是锥，2 是盒子升走以后。motion_fade_fit.py mix 打分、看图定的
#   fade：           [{"t": 秒, "fade": [中心 u、v，半轴右、左、上、下，指数，范围起、止]}]。motion_fade_fit.py 写
#   pulled_bakes：   [{"dy": 高度, "file": 图集}]，高度从低到高（dy 从大到小）。原样写到根上，array_timeline.gd 按这一刻的高度实时取相邻两张混，超出两头用最边上那张
#   pulled_fade：    [{"t": 秒, "v": 抽出盒的 fade_strength}]
#   slot_paper：     可选，{"r": 排, "k": 序号, "color": [显示线性值]}：槽里那块盒子的标签纸被照成的颜色（bake_shot.py --paper 烘的），随第三张图集的比例淡入
#   pulled_label_gain：[{"t": 秒, "v": [R, G, B]}]，抽出盒标签纸的亮度
# 另外写 lab/materials/baked_light_motion_v.tres、_cone.tres（24.0、26.0 这一刻的淡出），--lines、bake_lf.py 用它们算线的比例和修正。
# 用法：write_motion_tracks.py [--suffix _quick]。带 suffix 时读写 motion_tracks<suffix>.json、motion_24_27<suffix>.json、baked_light_motion_*<suffix>.tres，别的版本不动（几何从 motion_24_27.json 抄）
import json
import os
import sys

import numpy as np
from scipy.interpolate import PchipInterpolator

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, '..', '..', '..'))
MOTION_FILE = os.path.join(ROOT, 'tools', 'blender', 'shots', 'motion_24_27.json')
TRACKS_FILE = os.path.join(ROOT, 'tools', 'blender', 'shots', 'motion_tracks.json')
MATERIALS = os.path.join(ROOT, 'lab', 'materials')
SHADER_PATH = 'res://addons/vitrine/shaders/baked_light.gdshader'
FADE_COLOR = 'Color(0.9216, 0.902, 0.8863, 1)'
RECIPE_TIMES = dict(baked_light_motion_v=24.0, baked_light_motion_cone=26.0, baked_light_motion_up=27.6)
ATLAS_POSITION_MAX = 2.0
RECIPE_TEXT = '''[gd_resource type="ShaderMaterial" load_steps=2 format=3]

[ext_resource type="Shader" path="%s" id="1_shader"]

[resource]
shader = ExtResource("1_shader")
shader_parameter/fade_strength = 1.0
shader_parameter/fade_center = Vector2(%.3f, %.3f)
shader_parameter/fade_axes = Vector4(%.3f, %.3f, %.3f, %.3f)
shader_parameter/fade_power = %.3f
shader_parameter/fade_range = Vector2(%.3f, %.3f)
shader_parameter/fade_color = %s
'''
ROUND_FADE = 4
ROUND_MIX = 4


def curve(keys, times, name):
    """关键时刻的值（数或数组）→ 每帧的值。保形插值，不过冲，两头保持。"""
    key_times = np.array([k['t'] for k in keys], float)
    values = np.array([k[name] for k in keys], float)
    if len(keys) == 1:
        return np.repeat(values, len(times), axis=0)
    return PchipInterpolator(key_times, values, axis=0)(np.clip(times, key_times[0], key_times[-1]))


def main():
    suffix = sys.argv[sys.argv.index('--suffix') + 1] if '--suffix' in sys.argv else ''
    with open(MOTION_FILE, encoding='utf-8') as fh:
        motion = json.load(fh)
    with open(TRACKS_FILE.replace('.json', suffix + '.json'), encoding='utf-8') as fh:
        tracks = json.load(fh)
    frames = motion['frames']
    times = np.array([f['t'] for f in frames])
    fade = curve(tracks['fade'], times, 'fade')
    pulled_fade = curve(tracks['pulled_fade'], times, 'v')
    gain = curve(tracks['pulled_label_gain'], times, 'v')
    mix = np.clip(curve(tracks['atlas_mix'], times, 'v'), 0.0, ATLAS_POSITION_MAX)
    bakes = sorted(tracks['pulled_bakes'], key=lambda b: -b['dy'])
    motion['pulled_bakes'] = bakes
    if 'slot_paper' in tracks:
        motion['slot_paper'] = tracks['slot_paper']
    for n, frame in enumerate(frames):
        frame['atlas_mix'] = round(float(mix[n]), ROUND_MIX)
        frame['fade'] = [round(float(v), ROUND_FADE) for v in fade[n]]
        frame['pulled_fade'] = round(float(pulled_fade[n]), ROUND_FADE)
        frame.pop('pulled_atlas', None)
        frame['pulled_label_gain'] = [round(float(v), ROUND_FADE) for v in gain[n]]
    out_file = MOTION_FILE.replace('.json', suffix + '.json')
    with open(out_file, 'w', encoding='utf-8') as fh:
        json.dump(motion, fh, ensure_ascii=False, separators=(',', ':'))
    for name, time in RECIPE_TIMES.items():
        values = curve(tracks['fade'], np.array([time]), 'fade')[0]
        with open(os.path.join(MATERIALS, name + suffix + '.tres'), 'w', encoding='utf-8', newline='\n') as fh:
            fh.write(RECIPE_TEXT % (SHADER_PATH, *values, FADE_COLOR))
    print('写好', out_file, os.path.getsize(out_file), '字节，抽出盒图集', len(bakes), '张')


if __name__ == '__main__':
    main()
