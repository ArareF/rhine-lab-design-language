# 配方第七轮阶段 4（docs/lab-notes/cassette-recipe7.md）：进程内改 Shot_0026 的世界、局部灯、吸收后渲染，不存盘，不碰 .blend。一个进程渲多张，BVH 复用。
# 屏幕淡出永远关掉（和 bake_shot.py 一样），淡出离线套。景深关掉（Godot 显示的烘焙光没有景深）。
#
# 用法（从项目根目录）：
#   blender -b assets/local/cassette/cassette_r7.blend -P tools/blender/solve/light_scan/sky_render.py -- --out 目录 [--jobs 任务.json | --basis]
#       [--scale 33] [--samples 64] [--absorb 1.6] [--layout tools/blender/shots/0024.json --gold-k -1 --gold-rows 1,2,3] [--only 名字,名字] [--png]
#   --basis：全球面分区打光的基底（每区一张白光），见 basis_jobs()。输出 EXR（线性），已有的跳过，可以断点续跑。
#   任务 JSON 是一个列表，每项：
#     name    输出文件名（不含扩展名）
#     shot    look.SHOT 的亮度字典（dome、key、fill、side、low 和各自的 _tint）。没写的亮度是 0
#     light   look.LIGHT 的覆盖（key_az、key_el、key_in、key_out、camera_bg…）。只在这个进程里，也只重建 W_Shot
#     lights  局部灯：{灯名: 功率倍数或 [R, G, B] 倍数}，没列出的不亮。灯名见 look.SHOT_LIGHTS，也可以写 "现在的配方" 全开
#     gold、gold_color  发光面强度和颜色（覆盖 cassette_materials.GOLD），0 不亮。不写用配方的
import bpy, json, math, os, sys

HERE = os.path.dirname(os.path.abspath(__file__))
TOOLS = os.path.normpath(os.path.join(HERE, '..', '..'))
sys.dont_write_bytecode = True
sys.path.insert(0, TOOLS)
import cassette_materials as CM
import look
import shot_common as SC

argv = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
FOG_GROUP = 'FX_CameraFog'
SCENE = 'Shot_0026'
ALL_LIGHTS = '现在的配方'
# 分区：天顶、天底，加四圈，每圈 8 个方位。方位 0 = 盒背 +Y，90 = +X，−90 = −X，180 = 盒面正前方（look.direction）
RINGS = (60, 30, 0, -30)
AZIMUTHS = tuple(range(-180, 180, 45))
CONE = dict(key_in=12.0, key_out=38.0)
BLACK = dict(camera_bg=0.0, front_color=(0.0, 0.0, 0.0))
WHITE = (1.0, 1.0, 1.0)
# 局部灯分开看（标签灯、端面灯阶段 5 从配方去掉了）
UNUSED_SHEETS = set()
LOCAL_BASES = dict(CORRIDOR={'ShotLight_Corridor': 1.0, 'ShotLight_CorridorB': 1.0})


def arg(name, default=None):
    return argv[argv.index(name) + 1] if name in argv else default


def flag(name):
    return name in argv


def directions():
    return [(0, 90)] + [(az, el) for el in RINGS for az in AZIMUTHS] + [(0, -90)]


def basis_jobs():
    jobs = [dict(name='B0', shot={}, light=dict(BLACK, camera_bg=1.0), lights={}, gold=0.0),
            dict(name='DOME', shot=dict(dome=1.0, dome_tint=WHITE), light=BLACK, lights={}, gold=0.0),
            dict(name='GOLD', shot={}, light=BLACK, lights={})]
    for az, el in directions():
        jobs.append(dict(name='K_%d_%d' % (az, el), shot=dict(key=1.0, key_tint=WHITE), light=dict(BLACK, key_az=az, key_el=el, **CONE), lights={}, gold=0.0))
    for name, lights in LOCAL_BASES.items():
        jobs.append(dict(name=name, shot={}, light=BLACK, lights=lights, gold=0.0))
    return jobs


def disable_screen_fade():
    ranges = [n for n in bpy.data.node_groups[FOG_GROUP].nodes if n.type == 'MAP_RANGE']
    if len(ranges) != 1:
        raise RuntimeError('%s 里的 Map Range 不是一个：%d' % (FOG_GROUP, len(ranges)))
    ranges[0].inputs['To Max'].default_value = 0.0


def rebuild_materials():
    CM.build_all()
    disable_screen_fade()


def set_lights(on):
    # 灯留在配方的位置，只开关和改功率
    for d in look.SHOT_LIGHTS:
        ob = bpy.data.objects[d['name']]
        factor = 1.0 if on == ALL_LIGHTS else on.get(d['name'], 0.0)
        # 一个数：功率倍数。三个数：三个通道分别的倍数（解出来的 RGB 权重）
        rgb = factor if isinstance(factor, list) else [factor] * 3
        peak = max(rgb)
        ob.hide_render = peak <= 0.0
        ob.data.energy = d['power'] * peak
        ob.data.color = [c * v / max(peak, 1e-6) for c, v in zip(d.get('color', WHITE), rgb)]


def set_gold(strength, color=None):
    # 0 不亮：隐藏发光面（它们对光是透明的）
    for ob in bpy.data.objects:
        if ob.name.startswith('GoldSheet'):
            ob.hide_render = strength == 0.0 or ob.name in UNUSED_SHEETS
    color = tuple(color) if color else CM.GOLD['color']
    if strength and (abs(strength - CM.GOLD['strength']) > 1e-6 or color != tuple(CM.GOLD['color'])):
        CM.GOLD['strength'] = strength
        CM.GOLD['color'] = color
        rebuild_materials()


def set_world(scene, job):
    # 全部从配方的默认值出发，只改这一项的。这个进程只渲 Shot_0026，W_Box 不重建
    levels = dict(dome=0.0, key=0.0, fill=0.0, side=0.0, low=0.0, tint=WHITE)
    levels.update(job.get('shot', look.SHOT))
    saved = dict(look.LIGHT)
    look.LIGHT.update(job.get('light', {}))
    scene.world = look.build_world('W_Shot', levels)
    look.LIGHT.clear()
    look.LIGHT.update(saved)


def move_to_layout(scene, path, gold_k, gold_rows):
    # 和 render_shot.py 的 --layout 一样，发光面的 k、排可以换（24.0s 亮的是 r=1、2、3 的 k=−1，抽出盒不亮，array-0024.md）。发光面只有 r=−1、0、2、3 和抽出盒那几片，r=1 借空着的
    entry = json.load(open(path, encoding='utf-8'))
    shot26 = json.load(open(os.path.join(TOOLS, 'shots', '0026.json'), encoding='utf-8'))
    p26 = shot26['pulled']
    from mathutils import Vector
    R = SC.rodrigues(entry['rvec'])
    t = Vector(entry['tvec']) + R @ Vector((p26['dx'], p26['dy'], p26['dz']))
    SC.set_camera(scene.camera, entry['rvec'], list(t), entry['f_px'])
    pulled = entry['pulled']
    delta = Vector(((pulled['dx'] - p26['dx']) * SC.S, (pulled['dz'] - p26['dz']) * SC.S, -(pulled['dy'] - p26['dy']) * SC.S))
    for ob in bpy.data.collections['Cassette'].all_objects:
        ob.location += delta
    bpy.data.objects['GoldSheet_pulled'].location += delta
    sheets = {r: 'GoldSheet_r%d' % r for r in gold_rows if bpy.data.objects.get('GoldSheet_r%d' % r)}
    spare = [n for n in ('GoldSheet_r0', 'GoldSheet_r-1', 'GoldSheet_r2', 'GoldSheet_r3') if n not in sheets.values()]
    for r in gold_rows:
        if r not in sheets:
            sheets[r] = spare.pop(0)
    UNUSED_SHEETS.update(spare)
    UNUSED_SHEETS.add('GoldSheet_pulled')
    for p in entry['plates']:
        location = ((p['dx'] - p26['dx']) * SC.S, (p['dz'] - p26['dz']) * SC.S, -(p['dy'] - p26['dy']) * SC.S)
        ob = bpy.data.objects.get('P_r%d_k%d' % (p['r'], p['k']))
        if ob is None:
            raise RuntimeError('排布里有 %s，场景里没有' % str((p['r'], p['k'])))
        ob.location = location
        if p['k'] == gold_k and p['r'] in sheets:
            bpy.data.objects[sheets[p['r']]].location = location


def main():
    out_dir = os.path.abspath(arg('--out'))
    os.makedirs(out_dir, exist_ok=True)
    scale, samples = int(arg('--scale', 33)), int(arg('--samples', 64))
    scene = bpy.data.scenes[SCENE]
    bpy.context.window.scene = scene
    scene.render.engine = 'CYCLES'
    prefs = bpy.context.preferences.addons['cycles'].preferences
    prefs.compute_device_type = 'OPTIX'
    prefs.get_devices()
    for d in prefs.devices:
        d.use = d.type == 'OPTIX'
    scene.cycles.device = 'GPU'
    scene.cycles.samples = samples
    scene.render.resolution_percentage = scale
    scene.render.use_persistent_data = True
    scene.camera.data.dof.use_dof = False
    if arg('--absorb'):
        CM.RESIN['absorb_shot'] = float(arg('--absorb'))
    if arg('--absorb-color'):
        CM.RESIN['absorb_color'] = tuple(float(v) for v in arg('--absorb-color').split(','))
    rebuild_materials()
    if arg('--layout'):
        move_to_layout(scene, arg('--layout'), int(arg('--gold-k', 0)), [int(v) for v in arg('--gold-rows', '-1,0,2,3').split(',')])
    jobs = basis_jobs() if flag('--basis') else json.load(open(arg('--jobs'), encoding='utf-8'))
    only = arg('--only').split(',') if arg('--only') else None
    png = flag('--png')
    scene.render.image_settings.file_format = 'PNG' if png else 'OPEN_EXR'
    scene.render.image_settings.color_mode = 'RGB'
    scene.render.image_settings.color_depth = '8' if png else '16'
    for job in jobs:
        if only and job['name'] not in only:
            continue
        path = os.path.join(out_dir, job['name'] + ('.png' if png else '.exr'))
        if os.path.exists(path) and flag('--basis'):
            continue
        set_world(scene, job)
        set_lights(job.get('lights', ALL_LIGHTS))
        set_gold(job.get('gold', CM.GOLD['strength']), job.get('gold_color'))
        scene.render.filepath = path
        bpy.ops.render.render(write_still=True, scene=scene.name)
        print('SKY_DONE', job['name'], flush=True)
    print('SKY_ALL_DONE', flush=True)


main()
