# 实验：在命令行进程里临时改配方后渲染，不存盘。EXP 环境变量传 JSON：
#   resin / line（字典更新）、cm（模块常量）、light / box / shot（look.py 的三个字典）、shot_lights（覆盖局部光，没列出的强度清零）
#   floor（地面发光强度）、reel_h（卷盘高度）、hide（隐藏物体）
# 用法：EXP='{...}' blender -b cassette.blend -P exp3.py -- <render_shot 的参数>
import bpy, sys, os, json
PROJ = './tools/blender'
sys.path.insert(0, PROJ)
import cassette_materials as CM, look
import cassette_layout as L
E = json.loads(os.environ.get('EXP', '{}'))
CM.RESIN.update(E.get('resin', {}))
CM.LINE.update(E.get('line', {}))
for k, v in E.get('cm', {}).items():
    if isinstance(getattr(CM, k, None), dict):
        getattr(CM, k).update(v)
    else:
        setattr(CM, k, tuple(v) if isinstance(v, list) else v)
look.LIGHT.update(E.get('light', {}))
look.BOX.update(E.get('box', {}))
look.BOX_CLEAR.update(E.get('box_clear', {}))
look.SHOT.update(E.get('shot', {}))
if 'floor' in E:
    CM.FLOOR_LIGHT['strength'] = E['floor']
CM.build_all()
bpy.data.scenes['Box'].world = look.build_world('W_Box', look.BOX, look.BOX_CLEAR)
bpy.data.scenes['Shot_0026'].world = look.build_world('W_Shot', look.SHOT)
if 'shot_lights' in E:
    for d in look.SHOT_LIGHTS:
        d['power'] = 0.0
    names = [d['name'] for d in look.SHOT_LIGHTS]
    for d in E['shot_lights']:
        if d['name'] in names:
            look.SHOT_LIGHTS[names.index(d['name'])].update(d)
        else:
            look.SHOT_LIGHTS.append(d)
look.build_shot_lights(bpy.data.scenes['Shot_0026'])
for s in bpy.data.scenes:
    s.cycles.volume_bounces = look.LIGHT['volume_bounces']
cam_shot = bpy.data.objects['Cam_0026']
if 'fstop' in E:
    cam_shot.data.dof.aperture_fstop = E['fstop']
if 'focus' in E:
    from mathutils import Vector
    cam_shot.data.dof.focus_distance = (cam_shot.matrix_world.translation - Vector(E['focus'])).length
for n in E.get('hide', []):
    o = bpy.data.objects.get(n)
    if o:
        o.hide_render = True
if 'reel_h' in E:
    dh = L.REEL_H - E['reel_h']
    S = 1.0 / 600.0
    for c in bpy.data.collections:
        if 'Internals' in c.name:
            for o in c.objects:
                if o.name.startswith(('Reel_', 'Tape_', 'Fin', 'ThinLine')):
                    # 高度变了，沿 35s 相机的视线一起移，35s 里的位置才不变
                    n = max(len(o.data.vertices), 1)
                    X = sum(v.co.x for v in o.data.vertices) / n / S + L.W * 0.5
                    Y = L.H - sum(v.co.z for v in o.data.vertices) / n / S
                    o.location.x += (X - L.CAM_35[0]) * dh / L.CAM_35[2] * S
                    o.location.z -= (Y - L.CAM_35[1]) * dh / L.CAM_35[2] * S
                    o.location.y += dh * S


exec(compile(open(PROJ + '/render_shot.py', encoding='utf-8').read(), PROJ + '/render_shot.py', 'exec'), {'__file__': PROJ + '/render_shot.py', '__name__': '__main__'})
