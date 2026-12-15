# 全球面光的线性分解：对每帧渲染 背景底(B0)、均匀穹顶(D) 和 26 个方向的软锥光（白色）。
# 渲染对光是线性的，之后用 fit_sphere.py 离线反解世界的亮度分布（反向打光）。
# 用法：sphere_basis.py <绝对路径目录> '<配方 JSON>' 帧列表(26,28,31) [--scale 50] [--spp 32]
import json, os, subprocess, sys

PROJ = '.'
BL = 'C:/Program Files/Blender Foundation/Blender 5.2/blender.exe'
EXP = PROJ + '/tools/blender/solve/light_scan/exp3.py'
AZ = tuple(range(-180, 180, 45))
DIRS = [(0, 90)] + [(a, 50) for a in AZ] + [(a, 10) for a in AZ] + [(a, -30) for a in AZ] + [(0, -90)]


def run(out, E, frame, scale, spp):
    args = ['--out', out, '--exr', '--samples', str(spp), '--scale', str(scale)]
    args += ['--scene', 'Shot_0026', '--clarity', '0'] if frame == '26' else ['--holdout', frame, '--clarity', '0']
    env = dict(os.environ, EXP=json.dumps(E))
    r = subprocess.run([BL, '-b', PROJ + '/assets/local/cassette/cassette.blend', '-P', EXP, '--'] + args, env=env, capture_output=True, text=True, encoding='utf-8', errors='replace')
    if not os.path.exists(out):
        print('FAILED', out, r.stdout[-800:], r.stderr[-300:], flush=True)


def main():
    outdir, recipe, frames = sys.argv[1], json.loads(sys.argv[2]), sys.argv[3].split(',')
    scale = int(sys.argv[sys.argv.index('--scale') + 1]) if '--scale' in sys.argv else 50
    spp = int(sys.argv[sys.argv.index('--spp') + 1]) if '--spp' in sys.argv else 32
    os.makedirs(outdir, exist_ok=True)
    dark = dict(dome=0.0, fill=0.0, key=0.0, low=0.0, tint=[1, 1, 1])
    lt = dict(camera_bg=0.0, front_color=[0, 0, 0], key_in=20.0, key_out=45.0)
    blackfog = {'FOG_COLOR': [0, 0, 0]}
    jobs = {'B0': dict(box=dark, shot=dark, light=dict(camera_bg=1.0), shot_lights=[]), 'D': dict(box=dict(dark, dome=1.0), shot=dict(dark, dome=1.0), light=lt, cm=blackfog, shot_lights=[])}
    for az, el in DIRS:
        jobs['K_%d_%d' % (az, el)] = dict(box=dict(dark, key=1.0), shot=dict(dark, key=1.0), light=dict(lt, key_az=az, key_el=el), cm=blackfog, shot_lights=[])
    for fr in frames:
        for name, E in jobs.items():
            E2 = json.loads(json.dumps(recipe))
            for k, v in E.items():
                if k in ('light', 'cm') and k in E2:
                    E2[k].update(v)
                else:
                    E2[k] = v
            out = os.path.join(outdir, '%s_%s.exr' % (fr, name))
            if not os.path.exists(out):
                run(out, E2, fr, scale, spp)
        print('frame', fr, 'done', flush=True)
    print('BASIS_DONE', flush=True)


main()
