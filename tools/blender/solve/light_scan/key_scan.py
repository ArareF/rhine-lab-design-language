# 定稿材质下的主光方向扫描：方位 −60…+40、仰角 −10…40，再加前方对照（±120、180）。
# 每个方向渲一张主光基底（28、31、26s），和 basis.py 的其余基底一起解权重，比较残差。
# 用法：key_scan.py <basis.py 的目录>（新基底也存在这里）
import json, os, re, subprocess, sys
import numpy as np
from scipy.optimize import least_squares
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import fit_common as FC

PROJ = '.'
BL = 'C:/Program Files/Blender Foundation/Blender 5.2/blender.exe'
EXP = PROJ + '/tools/blender/solve/light_scan/exp3.py'
d = sys.argv[1]
FRAMES = ('28', '31', '26')
DIRS = [(-40, 5), (-20, 5), (0, -10), (0, 5), (0, 20), (0, 40), (20, 5), (40, 5), (-90, 5), (90, 5), (-120, 20), (120, 20), (180, 20)]
dark = dict(dome=0.0, key=1.0, fill=0.0, low=0.0, tint=[1, 1, 1], key_tint=[1, 1, 1])
for az, el in DIRS:
    for fr in FRAMES:
        out = os.path.join(d, '%s_K_%d_%d.exr' % (fr, az, el))
        if os.path.exists(out):
            continue
        E = dict(box=dark, shot=dark, light=dict(camera_bg=0.0, front_color=[0, 0, 0], key_az=az, key_el=el), cm=dict(FOG_COLOR=[0, 0, 0], GOLD={'strength': 0.0, 'strength_far': 0.0}), floor=0.0, shot_lights=[])
        args = ['--out', out, '--exr', '--samples', '32', '--scale', '50']
        args += ['--scene', 'Shot_0026', '--clarity', '0'] if fr == '26' else ['--holdout', fr, '--clarity', '0']
        subprocess.run([BL, '-b', PROJ + '/assets/local/cassette/cassette.blend', '-P', EXP, '--'] + args, env=dict(os.environ, EXP=json.dumps(E)), capture_output=True)
    print('dir', az, el, flush=True)

T = FC.targets(FRAMES)
V = {fr: {b: FC.probe_vals(os.path.join(d, '%s_%s.exr' % (fr, b)), fr) for b in ['B0', 'DOME', 'FILL'] + (['L1', 'L2', 'L3', 'GOLD'] if fr == '26' else ['LOW'])} for fr in FRAMES}
rowsB = [(fr, n) for fr in ('28', '31') for n in FC.USE[fr] if n in T[fr]]
TB = np.array([T[fr][n] for fr, n in rowsB])
rows6 = FC.USE['26']
T6 = np.array([T['26'][n] for n in rows6])
tintB = np.array([0.973, 1, 1.055])
tintS = np.array([1.08, 1, 0.85])   # 环境光的颜色固定，主光的颜色在 fit_shot 里解


def fit_box(K):
    def model(x):
        return np.array([V[fr]['B0'][n] + (x[0] * V[fr]['DOME'][n] + x[1] * K[fr][n] + x[2] * V[fr]['FILL'][n] + x[3] * V[fr]['LOW'][n]) * tintB for fr, n in rowsB])
    r = least_squares(lambda x: (FC.lin2srgb(model(x)) - TB).ravel(), [.9, .2, .3, .05], bounds=([0, 0, 0, 0], [3, 30, 5, 10]))
    return r.x, np.sqrt((r.fun ** 2).mean())


def fit_shot(K):
    V6 = V['26']
    def model(x):
        tk = np.array([x[6], 1, x[7]])
        return np.array([V6['B0'][n] + (x[0] * V6['DOME'][n] + x[2] * V6['FILL'][n]) * tintS + x[1] * K['26'][n] * tk + x[3] * V6['L1'][n] + x[4] * V6['GOLD'][n] + x[5] * V6['L2'][n] + x[8] * V6['L3'][n] for n in rows6])
    r = least_squares(lambda x: (FC.lin2srgb(model(x)) - T6).ravel(), [.1, 12, 3.4, .4, 1.3, 1.3, .9, 1.25, .28], bounds=([0, 0, 0, 0, 0, 0, .4, .4, 0], [2, 60, 10, 5, 10, 10, 1.6, 1.6, 3]))
    return r.x, np.sqrt((r.fun ** 2).mean())


res = []
for az, el in DIRS:
    K = {fr: FC.probe_vals(os.path.join(d, '%s_K_%d_%d.exr' % (fr, az, el)), fr) for fr in FRAMES}
    xb, eb = fit_box(K)
    xs, es = fit_shot(K)
    res.append((az, el, eb, es, xb[1], xs[1]))
print('方位 仰角 | Box RMS  26s RMS | 主光权重 Box  26s（按两者之和排序）')
for r in sorted(res, key=lambda r: r[2] * 2 + r[3]):
    print('%4d %4d | %6.2f %6.2f | %6.2f %6.2f' % r)
K0 = {fr: {n: np.zeros(3) for n in V[fr]['DOME']} for fr in FRAMES}
print('无主光 Box %.2f 26s %.2f' % (fit_box(K0)[1], fit_shot(K0)[1]))
