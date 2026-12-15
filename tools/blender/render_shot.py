# 命令行渲染：blender -b cassette.blend -P tools/blender/render_shot.py -- --out x.png [--scene Box|Shot_0026] [--samples 64] [--scale 100]
#   [--front] 正交正视图（Box）  [--holdout 27|28|31|33|35] 留出帧机位（Box）  [--clarity 0|1]  [--wb] Workbench 线稿
#   [--crop x0 y0 x1 y1] 像素裁切（1920×1080 坐标）  [--exr] 线性 EXR 输出（做光的线性分解用）
#   Shot_0026 按别的时刻摆（docs/lab-notes/array-0024.md），世界系还是 26.0s 的（局部灯跟着阵列不动）：
#   [--path-key t24.0] 相机摆到 shots/path_24_27.json 的这一刻（--path-file 换文件），盒子不动  [--path-pulled] 抽出盒也摆到这一刻
#   [--layout shots/0024.json] 盒子、相机、抽出盒都按这份排布（格式同 0026.json）  [--no-fade] 关屏幕淡出（只在这个进程里）
import bpy, sys, math, os, json

HERE = os.path.dirname(os.path.abspath(__file__))
argv = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []


def arg(name, default=None, n=1):
    if name in argv:
        i = argv.index(name)
        if n == 0:
            return True
        return argv[i + 1] if n == 1 else argv[i + 1:i + 1 + n]
    return default if n != 0 else False


# 绝对路径：Blender 把没有盘符的相对路径解析到当前盘的根目录
out = os.path.abspath(arg('--out', 'render.png'))
samples = int(arg('--samples', 64))
scale = int(arg('--scale', 100))
hold = arg('--holdout')
front = arg('--front', n=0)
scene = bpy.data.scenes[arg('--scene', 'Box' if (hold or front) else 'Shot_0026')]

if arg('--clarity') is not None:
    scene['clarity'] = float(arg('--clarity'))

if hold:
    sys.path.insert(0, HERE)
    import shot_common as SC
    h = json.load(open(os.path.join(HERE, 'shots', 'holdout.json'), encoding='utf-8'))[hold]
    cam = scene.camera
    SC.set_camera(cam, h['rvec'], h['tvec'], h['f_px'])
    cam.data.dof.use_dof = False


def move_camera(data):
    # 解算的世界原点是阵列的盒 A，Blender 的原点是 26.0s 的抽出盒，所以按 26.0s 的 pulled 平移（见 build_shot_0026.py）
    R = SC.rodrigues(data['rvec'])
    p26 = shot26['pulled']
    t = Vector(data['tvec']) + R @ Vector((p26['dx'], p26['dy'], p26['dz']))
    cam = scene.camera
    # 焦点留在原相机视线上那个点
    view = cam.matrix_basis.to_3x3() @ Vector((0.0, 0.0, -1.0))
    focus = cam.matrix_basis.translation + view * cam.data.dof.focus_distance
    SC.set_camera(cam, data['rvec'], list(t), data['f_px'])
    view = cam.matrix_basis.to_3x3() @ Vector((0.0, 0.0, -1.0))
    cam.data.dof.focus_distance = (focus - cam.matrix_basis.translation).dot(view)
    print('相机', tuple(round(v, 3) for v in cam.matrix_basis.translation), '焦距', round(cam.data.lens, 2), '对焦', round(cam.data.dof.focus_distance, 2))


def move_pulled(pulled):
    p26 = shot26['pulled']
    delta = Vector(((pulled['dx'] - p26['dx']) * SC.S, (pulled['dz'] - p26['dz']) * SC.S, -(pulled['dy'] - p26['dy']) * SC.S))
    for ob in bpy.data.collections['Cassette'].all_objects:
        ob.location += delta
    # 发光面跟着盒子，亮不亮按世界 z（cassette_materials.GOLD 的 pulled_ramp_z）
    bpy.data.objects['GoldSheet_pulled'].location += delta
    print('抽出盒平移', tuple(round(v, 3) for v in delta))


def move_plates(plates):
    # 带发光面的盒子：发光面跟着盒子（build_shot_0026.py 的 GOLD_K、GOLD_ROWS）
    p26 = shot26['pulled']
    for p in plates:
        location = ((p['dx'] - p26['dx']) * SC.S, (p['dz'] - p26['dz']) * SC.S, -(p['dy'] - p26['dy']) * SC.S)
        bpy.data.objects['P_r%d_k%d' % (p['r'], p['k'])].location = location
        sheet = bpy.data.objects.get('GoldSheet_r%d' % p['r']) if p['k'] == 0 else None
        if sheet:
            sheet.location = location


path_key = arg('--path-key')
layout = arg('--layout')
if path_key or layout:
    sys.path.insert(0, HERE)
    import shot_common as SC
    from mathutils import Vector
    shot26 = json.load(open(os.path.join(HERE, 'shots', '0026.json'), encoding='utf-8'))
if path_key:
    entry = json.load(open(arg('--path-file', os.path.join(HERE, 'shots', 'path_24_27.json')), encoding='utf-8'))[path_key]
    move_camera(entry)
    if arg('--path-pulled', n=0):
        move_pulled(entry['pulled'])
if layout:
    entry = json.load(open(layout, encoding='utf-8'))
    move_camera(entry)
    move_pulled(entry['pulled'])
    move_plates(entry['plates'])
if arg('--no-fade', n=0):
    # 只关屏幕淡出，scene['fog'] 和 pass_index 还管别的（见 bake_shot.py 的 disable_screen_fade）
    ranges = [n for n in bpy.data.node_groups['FX_CameraFog'].nodes if n.type == 'MAP_RANGE']
    if len(ranges) != 1:
        raise RuntimeError('FX_CameraFog 里的 Map Range 不是一个：%d' % len(ranges))
    ranges[0].inputs['To Max'].default_value = 0.0

# 正交正视：1 像素 = 1 PC，用于和校正图叠加
if front:
    cd = bpy.data.cameras.new('Cam_Front')
    cd.type = 'ORTHO'
    cd.ortho_scale = 5.0
    co = bpy.data.objects.new('Cam_Front', cd)
    scene.collection.objects.link(co)
    co.location = (0.0, -10.0, 5.0 / 3.0)
    co.rotation_euler = (math.pi * 0.5, 0.0, 0.0)
    scene.camera = co
    scene.render.resolution_x = 3000
    scene.render.resolution_y = 2000

if arg('--wb', n=0):
    scene.render.engine = 'BLENDER_WORKBENCH'
    scene.display.shading.show_cavity = True
    scene.display.shading.cavity_type = 'WORLD'
    # 线稿不要半透明，也不要看不见的地面
    scene.display.shading.show_xray = False
    for m in bpy.data.materials:
        c = m.diffuse_color
        m.diffuse_color = (c[0], c[1], c[2], 1.0)
    for name in ('ArrayFloor',):
        fo = bpy.data.objects.get(name)
        if fo:
            fo.hide_render = True
else:
    scene.render.engine = 'CYCLES'
    # 只改这次命令行进程里的偏好，不会存回用户的 Blender
    prefs = bpy.context.preferences.addons['cycles'].preferences
    prefs.compute_device_type = 'OPTIX'
    prefs.get_devices()
    for d in prefs.devices:
        d.use = d.type == 'OPTIX'
    scene.cycles.device = 'GPU'
    scene.cycles.samples = samples

scene.render.resolution_percentage = scale
if arg('--exr', n=0):
    scene.render.image_settings.file_format = 'OPEN_EXR'
    scene.render.image_settings.color_mode = 'RGB'
    scene.render.image_settings.color_depth = '16'
else:
    scene.render.image_settings.file_format = 'PNG'
    scene.render.image_settings.color_mode = 'RGB'
scene.render.filepath = out

c = arg('--crop', None, 4)
if c:
    x0, y0, x1, y1 = [float(v) for v in c]
    rx, ry = scene.render.resolution_x, scene.render.resolution_y
    scene.render.use_border = True
    scene.render.use_crop_to_border = True
    scene.render.border_min_x = x0 / rx
    scene.render.border_max_x = x1 / rx
    scene.render.border_min_y = 1.0 - y1 / ry
    scene.render.border_max_y = 1.0 - y0 / ry

bpy.ops.render.render(write_still=True, scene=scene.name)
print('RENDERED', out)
