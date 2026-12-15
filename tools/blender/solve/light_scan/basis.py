# 定稿世界的线性分解：背景底(B0)、穹顶(DOME)、主光(KEY)、补光(FILL)、下方光(LOW)，00:26 再加 地面(FLOOR)、导光条(GOLD)、局部光(L1)。
# 渲染对光是线性的，之后用 fit_basis.py 离线解权重。
# 用法：basis.py <绝对路径目录> '<配方 JSON>' 帧列表(26,28,31) [--scale 50] [--spp 32]
import json, os, subprocess, sys

PROJ = '.'
BL = 'C:/Program Files/Blender Foundation/Blender 5.2/blender.exe'
EXP = PROJ + '/tools/blender/solve/light_scan/exp3.py'


def run(out, E, frame, scale, spp):
    args = ['--out', out, '--exr', '--samples', str(spp), '--scale', str(scale)]
    args += ['--scene', 'Shot_0026', '--clarity', '0'] if frame == '26' else ['--holdout', frame, '--clarity', '0']
    env = dict(os.environ, EXP=json.dumps(E))
    r = subprocess.run([BL, '-b', PROJ + '/assets/local/cassette/cassette.blend', '-P', EXP, '--'] + args, env=env, capture_output=True, text=True, encoding='utf-8', errors='replace')
    if not os.path.exists(out):
        print('FAILED', out, r.stdout[-800:], r.stderr[-300:], flush=True)


def merge(recipe, job):
    # 配方里的 cm、light 和这一项的设置合并，GOLD 字典也合并
    E = json.loads(json.dumps(recipe))
    for k, v in job.items():
        if isinstance(v, dict) and isinstance(E.get(k), dict):
            for kk, vv in v.items():
                if isinstance(vv, dict) and isinstance(E[k].get(kk), dict):
                    E[k][kk].update(vv)
                else:
                    E[k][kk] = vv
        else:
            E[k] = v
    return E


def main():
    outdir, recipe, frames = sys.argv[1], json.loads(sys.argv[2]), sys.argv[3].split(',')
    scale = int(sys.argv[sys.argv.index('--scale') + 1]) if '--scale' in sys.argv else 50
    spp = int(sys.argv[sys.argv.index('--spp') + 1]) if '--spp' in sys.argv else 32
    os.makedirs(outdir, exist_ok=True)
    dark = dict(dome=0.0, key=0.0, fill=0.0, low=0.0, side=0.0, tint=[1, 1, 1], dome_tint=[1, 1, 1], key_tint=[1, 1, 1], fill_tint=[1, 1, 1], side_tint=[1, 1, 1])
    lt = dict(camera_bg=0.0, front_color=[0, 0, 0])
    gold0 = {'GOLD': {'strength': 0.0, 'strength_far': 0.0}}
    black = dict(gold0, FOG_COLOR=[0, 0, 0])
    def job(levels, cm=black, floor=0.0, light=lt, lights=()):
        return dict(box=levels, shot=levels, light=light, cm=cm, floor=floor, shot_lights=list(lights))

    jobs = {'B0': job(dark, gold0, light=dict(camera_bg=1.0)),
            'DOME': job(dict(dark, dome=1.0)),
            'KEY': job(dict(dark, key=1.0)),
            'FILL': job(dict(dark, fill=1.0)),
            'LOW': job(dict(dark, low=1.0))}
    only26 = {'SIDE': job(dict(dark, side=1.0)),
              'FLOOR': job(dark, floor=1.0),
              'GOLD': job(dark, dict(FOG_COLOR=[0, 0, 0], GOLD={'strength': 1.0, 'strength_far': 0.3})),
              'L1': job(dark, lights=[dict(name='ShotLight_Label', power=100.0)]),
              'L3': job(dark, lights=[dict(name='ShotLight_Corridor', power=100.0)])}
    only = sys.argv[sys.argv.index('--only') + 1].split(',') if '--only' in sys.argv else None
    for fr in frames:
        for name, job in dict(jobs, **(only26 if fr == '26' else {})).items():
            if only and name not in only:
                continue
            out = os.path.join(outdir, '%s_%s.exr' % (fr, name))
            if not os.path.exists(out):
                run(out, merge(recipe, job), fr, scale, spp)
        print('frame', fr, 'done', flush=True)
    print('BASIS_DONE', flush=True)


main()
