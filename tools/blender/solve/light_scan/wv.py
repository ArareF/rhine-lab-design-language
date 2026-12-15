# 宽柔光变体对比：在命令行进程里覆盖 look.LIGHT，重建世界后渲染，不存盘
import os, sys, json, subprocess
SP = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BL = 'C:/Program Files/Blender Foundation/Blender 5.2/blender.exe'
PROJ = '.'
PY = os.path.join(SP, 'venv', 'Scripts', 'python.exe')
OVERRIDE = """
import bpy, sys, json, importlib
sys.path.insert(0, './tools/blender')
import cassette_materials as CM
import look
J = json.loads(sys.argv[sys.argv.index('--') + 1])
look.LIGHT.update({k: v for k, v in J.items() if k in look.LIGHT})
w = look.build_world()
for s in bpy.data.scenes:
    s.world = w
for k, v in J.items():
    if k.startswith('mat:'):
        pass
del sys.argv[sys.argv.index('--') + 1]
"""
open(os.path.join(SP, 'lt', 'wv_over.py'), 'w', encoding='utf-8').write(OVERRIDE)
specs = json.loads(sys.argv[1])
for name, P in specs.items():
    for tag, extra in (('s', ['--scale', '50']), ('b', ['--holdout', '31', '--clarity', '0'])):
        out = os.path.join(SP, 'lt', 'wv_%s_%s.png' % (name, tag))
        subprocess.run([BL, '-b', PROJ + '/assets/local/cassette/cassette.blend', '-P', os.path.join(SP, 'lt', 'wv_over.py'), '-P', PROJ + '/tools/blender/render_shot.py', '--', json.dumps(P), '--out', out, '--samples', '48'] + extra, capture_output=True)
    print('=====', name, P, flush=True)
    r = subprocess.run([PY, os.path.join(SP, 'lt', 'probes.py'), os.path.join(SP, 'lt', 'wv_%s_s.png' % name)], capture_output=True, text=True, encoding='utf-8', errors='replace')
    print('\n'.join(l[:96] for l in r.stdout.splitlines()), flush=True)
    r = subprocess.run([PY, os.path.join(SP, 'lt', 'hprobes.py'), '31', os.path.join(SP, 'lt', 'wv_%s_b.png' % name)], capture_output=True, text=True, encoding='utf-8', errors='replace')
    print('\n'.join(l for l in r.stdout.splitlines() if l.startswith(('cover_right', 'block_front', 'label', 'cover-block', 'hole-ring'))), flush=True)
    r = subprocess.run([PY, PROJ + '/tools/blender/solve/thickness_model_vs_orig.py', '31', os.path.join(SP, 'seq2', 'h31.png'), os.path.join(SP, 'lt', 'wv_%s_b.png' % name)], capture_output=True, text=True, encoding='utf-8', errors='replace')
    print('\n'.join(r.stdout.splitlines()[-2:]), flush=True)
