# 把 Cycles 里 Shot_0026 的光烘到每块盒子的贴图上，Godot 直接显示。方案和记录见 docs/lab-notes/cassette-bake.md。
# 命令行跑，不存 .blend（所有改动都只在这个进程的内存里）。从项目根目录运行（用户开着 cassette.blend 时打开副本 cassette_r7.blend，见 cassette-recipe7.md）：
#
#   烘阵列：blender -b assets/local/cassette/cassette.blend -P tools/blender/bake_shot.py -- --plates visible --samples 128 --scale 2 --clamp 100
#   烘抽出盒：...  -- --pulled --samples 256 --scale 4 --clamp 100
#   辅助图（降噪器用，同一份网格只烘一次）：... -- --aux --scale 2（抽出盒 -- --pulled --aux --scale 4）
#   拼图集（出 bake_0026_base.png，没有刻线）：blender -b -P tools/blender/bake_shot.py -- --assemble（抽出盒 --assemble --pulled）
#   乘刻线、顶面剖面、白玉纹（出 Godot 读的 bake_0026.png，调这些只重跑这一步）：blender -b -P tools/blender/bake_shot.py -- --lines（抽出盒 --lines --pulled）
#
# 参数：
#   --plates "1,1 2,3" | all | visible  要烘的盒子（排号,k）。visible 只烘盒子外框在画内的
#   --samples N          每个 texel 的采样数
#   --scale N            tile 分辨率是基准（bake_layout.TILE_*）的 N 倍
#   --view-from X        ACTIVE_CAMERA（默认）或 ABOVE_SURFACE
#   --tiles DIR          tile 的 .npy 目录（默认 assets/local/cassette/bake_0026_tiles，抽出盒 bake_0026_pulled_tiles）
#   --clamp X            单个采样的间接光上限（默认 0 不钳）。bake 没有降噪器兜底，见 cassette-bake.md 的记录
#   --seed N             种子偏移，第二遍要换一个，噪点才独立。--assemble 加 --extra-tiles DIR 时，有第二遍的盒子两遍取平均
#   --in、--out          --lines 的输入、输出图集；--out 也是 --assemble 的输出
#   --lines-config FILE  刻线、顶面剖面、白玉纹的参数（默认 tools/blender/bake_lines_<排布名>.json，见 bake_lines.py）
#   --fade FILE          --lines 用的屏幕淡出（默认 lab/materials/baked_light_<排布名>.tres）
#   --layout FILE        按这份排布烘（默认 shots/0026.json）。文件名是排布名，决定上面几个的默认值：tile 目录、图集都是 bake_<排布名> 开头。
#                        相机、抽出盒、阵列、发光列只在这个进程的内存里摆（place_layout），发光列见 SHOT_GOLD。四种模式都要带上，比如 24.0：-- --layout tools/blender/shots/0024.json --plates visible ...
#                        排布里有 gold（同 SHOT_GOLD 的一项）就用它；pulled_sheet 为真时抽出盒的发光片跟着盒子。动画的排布（motion_bake_plan.py 写）用这两项
#                        gold 里再有 slot_sheet（字典，可以盖 cassette_materials.SLOT_SHEET 的值）就加槽里的片光；有 pulled_motion 就用动画的抽出盒材质。没有这两项和原来一字不差
#   --paper r,k          不烘 tile：同样的光下，这块盒子的标签位置放一片不透光的纸，烘它的颜色并打印（显示线性值，写进 motion_tracks 的 slot_paper）
#                        排布有 grain_window（秒，两个数；或者 --lines 带 --grain-window t0,t1）时，白玉纹增益用这段时间里最小的淡出（bake_lines.py 的 min_fade），每帧的相机、dy、淡出从 --grain-motion 读（默认 motion_24_27.json）。没有就是这一帧的
#   已经有 .npy 的盒子跳过，所以可以断点续烘。
#
# 每个 tile 的 .npy：float32，H×W×4，上下约定见 bake_layout，RGB 是线性辐射度，A>0 表示这个 texel 真的烘到了。
import bpy, json, math, os, struct, sys, time, warnings, zlib
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import bake_layout as BL

ROOT = os.path.normpath(os.path.join(HERE, '..', '..'))
LOCAL = os.path.join(ROOT, 'assets', 'local', 'cassette')
SHOT_FILE = os.path.join(HERE, 'shots', '0026.json')
SCENE_NAME = 'Shot_0026'
ARRAY_COLLECTION = 'Shot_0026_Array'
BAKE_COLLECTION = 'Bake_Array'
MATERIALS = ('M_Resin', 'M_Block', 'M_Screw', 'M_ScrewSlot')
FOG_GROUP = 'FX_CameraFog'
PASS_FILTER = {'EMIT', 'DIRECT', 'INDIRECT', 'COLOR', 'DIFFUSE', 'GLOSSY', 'TRANSMISSION'}
PC_PER_UNIT = 600.0
BOX_UNITS = ((-2.5, 2.5), (-0.125, 0.125), (0.0, 10.0 / 3.0))
FRAME = (1920, 1080)
# 盒子外框离画面多远算在画内（像素）
FRAME_MARGIN_PX = 8.0
AUX_FILE = 'aux.npy'
# 辅助图没有光照噪点，采样只用来抗锯齿
AUX_SAMPLES = 16
# 去萤火虫：亮度超过周围中值的这么多倍（再加一个底）才算离群
DESPECKLE_RATIO = 3.0
DESPECKLE_FLOOR = 0.05
# 补洞用的低通半径（基准 tile 的 texel）
FILL_RADIUS_TEXELS = 4
# 降噪时块四周镜像的宽度（基准 tile 的 texel）
MIRROR_TEXELS = 16

argv = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []


def arg(name, default=None):
    return argv[argv.index(name) + 1] if name in argv else default


def flag(name):
    return name in argv


# 这些块的降噪器看法线辅助图
AUX_NORMAL_CHARTS = ('near', 'block_front', 'block_top', 'screw_tr', 'screw_bl')
# 降噪之后沿 u 方向再平均的高斯 σ（基准 tile 的 texel）
ALONG_BLUR_TEXELS = {'near': 1.25, 'top': 1.0}
# 其余的块（正面、顶面）看法线和不看法线的结果按这个比例混。V 槽比 texel 窄，全看法线会描成很亮的细线（渲染里被像素滤波和降噪器压得几乎看不到），全不看又没了
AUX_NORMAL_BLEND = 0.25
# 按排布烘
LAYOUT_FILE = os.path.abspath(arg('--layout', SHOT_FILE))
LAYOUT_NAME = os.path.splitext(os.path.basename(LAYOUT_FILE))[0]
PREFIX = 'bake_' + LAYOUT_NAME
# 00:26 以外的镜头的发光列（00:26 的摆在 .blend 里，见 build_shot_0026.py，这里不写）：k、排，亮度是 cassette_materials.GOLD 的倍数。值的来历见 array-0024.md 阶段 B 记录
# 排布文件里有 gold（array_motion 的 motion_*.json）就用它的，pulled_sheet 说抽出盒那片留不留（留着就跟着盒子走）。这里的默认关
SHOT_GOLD = {'0024': dict(k=-1, rows=(1, 2, 3), strength=1.15)}
# 发光面只有这几片，排里没有自己那片的（r=1）借空着的
GOLD_SHEETS = ('GoldSheet_r0', 'GoldSheet_r-1', 'GoldSheet_r2', 'GoldSheet_r3')
GOLD_SHEET_PULLED = 'GoldSheet_pulled'
# 动画文件（白玉纹的时间窗从这里取每帧的相机、dy、淡出），隔几帧取一帧
MOTION_FILE = os.path.join(HERE, 'shots', 'motion_24_27.json')
GRAIN_FRAME_STEP = 3
REEL_SMALL = 'Reel_Small'
# 盒子局部坐标（和 plate_in_frame 一样）：盒面 x（PC）/ 600 − 2.5，盒面 y（PC）→ 10/3 − y / 600，h=150 的面在局部 y = −75 PC。纸比盒面抬一点
BOX_X_OFFSET = 2.5
BOX_Z_TOP = 10.0 / 3.0
BOX_Y_FRONT_PC = -75.0
PAPER_LIFT_PC = 0.5
PAPER_SAMPLES = 512
PAPER_SIZE = (64, 32)
# 槽里的片光在哪一排、盒子厚度（PC）
SLOT_ROW = 1
SLOT_BOX_T_PC = 150.0
CASSETTE_COLLECTION = 'Cassette'


def load_json(path):
    with open(path, encoding='utf-8') as f:
        return json.load(f)


def scene_origin():
    # 场景原点是 00:26 的抽出盒。别的排布也相对它摆，局部灯才留在原地
    return load_json(SHOT_FILE)['pulled']


def plate_origin(plate, origin):
    # 和 build_shot_0026.py 一样：世界偏移（PC）→ Blender，dx→x，dz→y，dy→-z，都相对场景原点
    return ((plate['dx'] - origin['dx']) / PC_PER_UNIT, (plate['dz'] - origin['dz']) / PC_PER_UNIT, -(plate['dy'] - origin['dy']) / PC_PER_UNIT)


def rodrigues(rv):
    theta = math.sqrt(sum(v * v for v in rv))
    if theta < 1e-12:
        return np.eye(3)
    k = np.array(rv) / theta
    K = np.array(((0, -k[2], k[1]), (k[2], 0, -k[0]), (-k[1], k[0], 0)))
    return np.eye(3) + math.sin(theta) * K + (1.0 - math.cos(theta)) * K @ K


def plate_in_frame(plate, shot):
    # 盒子八个角投到画面（OpenCV 约定，世界是 PC 坐标 (x, y, −h)），外框和画面相交就算在画内
    R = rodrigues(shot['rvec'])
    t = np.array(shot['tvec'])
    xs, ys = [], []
    for bx in BOX_UNITS[0]:
        for by in BOX_UNITS[1]:
            for bz in BOX_UNITS[2]:
                world = np.array(((bx + 2.5) * PC_PER_UNIT + plate['dx'], (10.0 / 3.0 - bz) * PC_PER_UNIT + plate['dy'], by * PC_PER_UNIT - 75.0 + plate['dz']))
                cam = R @ world + t
                xs.append(shot['f_px'] * cam[0] / cam[2] + shot['cx'])
                ys.append(shot['f_px'] * cam[1] / cam[2] + shot['cy'])
    return max(xs) > -FRAME_MARGIN_PX and min(xs) < FRAME[0] + FRAME_MARGIN_PX and max(ys) > -FRAME_MARGIN_PX and min(ys) < FRAME[1] + FRAME_MARGIN_PX


def plate_key(plate):
    return 'r%d_k%d' % (plate['r'], plate['k'])


# ---------- 场景 ----------
def build_merged_mesh(scene, name):
    # Cover（应用 Bevel，内腔留着，光要穿过它）、Block、两颗螺丝合成一个网格，所有盒子共用
    depsgraph = bpy.context.evaluated_depsgraph_get()
    parts = []
    for part in BL.PARTS:
        src = bpy.data.objects[part]
        mesh = bpy.data.meshes.new_from_object(src.evaluated_get(depsgraph))
        print(part, BL.write_bake_uv(mesh, part))
        ob = bpy.data.objects.new('BakeTmp_' + part, mesh)
        scene.collection.objects.link(ob)
        parts.append(ob)
    with bpy.context.temp_override(active_object=parts[0], object=parts[0], selected_objects=parts, selected_editable_objects=parts):
        bpy.ops.object.join()
    merged = parts[0]
    mesh = merged.data
    mesh.name = name
    scene.collection.objects.unlink(merged)
    bpy.data.objects.remove(merged)
    print('合并网格：%d 面，材质 %s，属性 %s' % (len(mesh.polygons), [m.name for m in mesh.materials], [a.name for a in mesh.attributes if a.name.startswith('cst_')]))
    return mesh


def place_layout(scene, shot):
    # 00:26 以外的排布：相机、抽出盒、阵列的集合实例、发光面摆到这一刻，和 sky_render.py 的 move_to_layout 一样。只在内存里，不存 .blend
    from mathutils import Vector
    import cassette_materials as CM
    import shot_common as SC
    origin = scene_origin()
    tvec = Vector(shot['tvec']) + SC.rodrigues(shot['rvec']) @ Vector((origin['dx'], origin['dy'], origin['dz']))
    SC.set_camera(scene.camera, shot['rvec'], list(tvec), shot['f_px'])
    delta = Vector(plate_origin(shot['pulled'], origin))
    for ob in bpy.data.collections[CASSETTE_COLLECTION].all_objects:
        ob.location += delta
    plates = {(p['r'], p['k']): p for p in shot['plates']}
    for p in shot['plates']:
        # 排布可以比场景里多（k<−20）：setup_array 会给每块建物体，这里只挪场景里有的
        instance = bpy.data.objects.get('P_' + plate_key(p))
        if instance is not None:
            instance.location = plate_origin(p, origin)
    gold = shot.get('gold', SHOT_GOLD.get(LAYOUT_NAME))
    sheets = {r: 'GoldSheet_r%d' % r for r in gold['rows'] if 'GoldSheet_r%d' % r in GOLD_SHEETS}
    spare = [name for name in GOLD_SHEETS if name not in sheets.values()]
    for r in gold['rows']:
        if r not in sheets:
            sheets[r] = spare.pop(0)
    for name in spare:
        bpy.data.objects[name].hide_render = True
    if gold.get('pulled_sheet', False):
        # 这片在场景里摆在 26.0s 的抽出盒上，跟着盒子走。亮区按世界高度算（cassette_materials.GOLD 的 pulled_ramp_z）
        bpy.data.objects[GOLD_SHEET_PULLED].location = delta
    else:
        bpy.data.objects[GOLD_SHEET_PULLED].hide_render = True
    for r, name in sheets.items():
        bpy.data.objects[name].location = plate_origin(plates[(r, gold['k'])], origin)
    # 亮度在材质节点里，改完重建（disable_screen_fade 要在这之后）。倍数是 1 就不动，和 .blend 里存的材质完全一样
    if gold['strength'] != 1.0:
        CM.GOLD['strength'] *= gold['strength']
        CM.build_all()
    if 'pulled_motion' in gold:
        pulled_look = CM.apply_pulled_motion(gold['pulled_motion'])
        CM.build_all()
        reel = bpy.data.objects[REEL_SMALL]
        reel_center = sum((Vector(corner) for corner in reel.bound_box), Vector()) / 8.0
        reel.material_slots[0].material = CM.reel_film_small(pulled_look, reel_center, 1.0 / PC_PER_UNIT)
    if 'slot_sheet' in gold:
        add_slot_sheet(scene, shot, origin, dict(CM.SLOT_SHEET, **gold['slot_sheet']), CM)
    print('排布 %s：发光列 k=%d %s，亮度 %.3f' % (LAYOUT_NAME, gold['k'], sorted(sheets.items()), CM.GOLD['strength']), flush=True)


def add_slot_sheet(scene, shot, origin, slot, CM):
    # 槽里的片光（cassette_materials.SLOT_SHEET）：世界固定，贴在抽出盒那个槽的 k=0 盒背后面，x 只覆盖 r=1 这一排。只在内存里，不存 .blend
    row = next(p for p in shot['plates'] if p['r'] == SLOT_ROW)
    x0 = (row['dx'] - origin['dx'] - slot['width_pc'] / 2.0) / PC_PER_UNIT
    x1 = x0 + slot['width_pc'] / PC_PER_UNIT
    y = (SLOT_BOX_T_PC / 2.0 + slot['behind_pc']) / PC_PER_UNIT
    z0, z1 = slot['bottom_z'], CM.GOLD['pulled_ramp_z'][1]
    mesh = bpy.data.meshes.new('SlotSheet')
    mesh.from_pydata([(x0, y, z0), (x1, y, z0), (x1, y, z1), (x0, y, z1)], [], [(0, 1, 2, 3)])
    mesh.materials.append(CM.slot_sheet_material(slot))
    ob = bpy.data.objects.new('SlotSheet', mesh)
    scene.collection.objects.link(ob)
    print('槽里的片光 x %.2f..%.2f y %.3f z %.2f..%.2f 亮度 %.3f 颜色 %s' % (x0, x1, y, z0, z1, slot['strength'], slot['color']), flush=True)


def setup_array(scene, shot, mesh):
    # 阵列的集合实例换成真物体，每块一个，共用网格。发光面（GoldSheet*）留着
    origin = scene_origin()
    arr = bpy.data.collections[ARRAY_COLLECTION]
    for ob in list(arr.objects):
        if ob.type == 'EMPTY':
            bpy.data.objects.remove(ob)
    coll = bpy.data.collections.new(BAKE_COLLECTION)
    scene.collection.children.link(coll)
    objects = {}
    for plate in shot['plates']:
        ob = bpy.data.objects.new('Bake_' + plate_key(plate), mesh)
        ob.location = plate_origin(plate, origin)
        ob.pass_index = 1   # 吸收靠它（cassette_materials 的 absorb_shot），不能动
        coll.objects.link(ob)
        objects[plate_key(plate)] = ob
    return objects


def setup_pulled(scene, shot, mesh):
    # 抽出盒：部件藏起来，换成合并后的真物体，pass_index 保持 0。卷盘、薄膜、标签留在场景里
    for part in BL.PARTS:
        bpy.data.objects[part].hide_render = True
    coll = bpy.data.collections.new(BAKE_COLLECTION)
    scene.collection.children.link(coll)
    ob = bpy.data.objects.new('Bake_pulled', mesh)
    ob.location = plate_origin(shot['pulled'], scene_origin())
    ob.pass_index = 0
    coll.objects.link(ob)
    return {'pulled': ob}


def disable_screen_fade():
    # 只关屏幕淡出：Map Range 的 To Max 改成 0。scene['fog'] 还管端面散射层、腔壁、不透明件底色，pass_index 还管吸收，都不能动
    group = bpy.data.node_groups[FOG_GROUP]
    ranges = [n for n in group.nodes if n.type == 'MAP_RANGE']
    if len(ranges) != 1:
        raise RuntimeError('%s 里的 Map Range 不是一个：%d' % (FOG_GROUP, len(ranges)))
    ranges[0].inputs['To Max'].default_value = 0.0


def setup_bake_nodes():
    # 每个材质加一个不连线的贴图节点设为活动，所有材质指向同一张图
    nodes = []
    for name in MATERIALS:
        tree = bpy.data.materials[name].node_tree
        node = tree.nodes.new('ShaderNodeTexImage')
        tree.nodes.active = node
        nodes.append(node)
    return nodes


def setup_cycles(scene, samples, view_from):
    scene.render.engine = 'CYCLES'
    # 只改这个进程里的偏好，不会存回用户的 Blender
    prefs = bpy.context.preferences.addons['cycles'].preferences
    prefs.compute_device_type = 'OPTIX'
    prefs.get_devices()
    for device in prefs.devices:
        device.use = device.type == 'OPTIX'
    scene.cycles.device = 'GPU'
    scene.cycles.samples = samples
    scene.cycles.use_denoising = False
    scene.render.bake.view_from = view_from
    scene.render.bake.use_selected_to_active = False
    scene.render.bake.use_clear = True
    scene.render.bake.margin = 0


def read_image(image):
    w, h = image.size
    pixels = np.empty(w * h * 4, np.float32)
    image.pixels.foreach_get(pixels)
    # Blender 的图是下往上，翻成 texel 坐标（左上为原点）
    return pixels.reshape(h, w, 4)[::-1].copy()


def select_target(ob, image, nodes):
    for node in nodes:
        node.image = image
    bpy.ops.object.select_all(action='DESELECT')
    ob.select_set(True)
    bpy.context.view_layer.objects.active = ob


def bake_one(ob, image, nodes):
    select_target(ob, image, nodes)
    bpy.ops.object.bake(type='COMBINED', pass_filter=PASS_FILTER, margin=0, use_clear=True, use_selected_to_active=False, save_mode='INTERNAL', target='IMAGE_TEXTURES')
    return read_image(image)


def bake_aux(ob, image, nodes, tiles):
    # 降噪器的辅助图：法线和表面颜色，在 tile 空间里没有光照噪点，接缝、端面亮条的边界才不会被抹掉。所有盒子共用一份
    select_target(ob, image, nodes)
    results = {}
    common = dict(margin=0, use_clear=True, use_selected_to_active=False, save_mode='INTERNAL', target='IMAGE_TEXTURES')
    for name, kwargs in (
            ('normal', dict(type='NORMAL', normal_space='OBJECT', normal_r='POS_X', normal_g='POS_Y', normal_b='POS_Z')),
            ('diffuse', dict(type='DIFFUSE', pass_filter={'COLOR'})),
            ('transmission', dict(type='TRANSMISSION', pass_filter={'COLOR'}))):
        bpy.ops.object.bake(**kwargs, **common)
        results[name] = read_image(image)
    normal = results['normal'][..., :3] * 2.0 - 1.0
    albedo = np.clip(results['diffuse'][..., :3] + results['transmission'][..., :3], 0.0, 1.0)
    path = os.path.join(tiles, AUX_FILE)
    temp = path + '.tmp.npy'
    np.save(temp, np.concatenate((normal, albedo), axis=2))
    os.replace(temp, path)
    print('AUX_DONE %s' % path, flush=True)


def run_paper():
    # 第三张图集同一个光下，一片不透光的纸贴在 --paper r,k 那块盒子的标签位置，烘它被照成什么颜色。结果是显示线性值，写进 motion_tracks 的 slot_paper
    import cassette_layout as L
    import cassette_materials as CM
    shot = load_json(LAYOUT_FILE)
    scene = bpy.data.scenes[SCENE_NAME]
    bpy.context.window.scene = scene
    place_layout(scene, shot)
    disable_screen_fade()
    setup_array(scene, shot, build_merged_mesh(scene, 'BakeUnit'))
    row, k = [int(v) for v in arg('--paper').split(',')]
    plate = next(p for p in shot['plates'] if (p['r'], p['k']) == (row, k))
    x0, x1 = L.LABEL['x0'] / PC_PER_UNIT - BOX_X_OFFSET, L.LABEL['x1'] / PC_PER_UNIT - BOX_X_OFFSET
    z0, z1 = BOX_Z_TOP - L.yt(L.LABEL['y1']) / PC_PER_UNIT, BOX_Z_TOP - L.yt(L.LABEL['y0']) / PC_PER_UNIT
    y = (BOX_Y_FRONT_PC - PAPER_LIFT_PC) / PC_PER_UNIT
    mesh = bpy.data.meshes.new('SlotPaper')
    mesh.from_pydata([(x0, y, z0), (x1, y, z0), (x1, y, z1), (x0, y, z1)], [], [(0, 1, 2, 3)])
    mesh.uv_layers.new(name='UVMap')
    for loop, uv in zip(mesh.uv_layers[0].data, ((0, 0), (1, 0), (1, 1), (0, 1))):
        loop.uv = uv
    material, tex = CM.paper_material()
    mesh.materials.append(material)
    ob = bpy.data.objects.new('SlotPaper', mesh)
    ob.location = plate_origin(plate, scene_origin())
    scene.collection.objects.link(ob)
    setup_cycles(scene, int(arg('--samples', PAPER_SAMPLES)), 'ACTIVE_CAMERA')
    scene.cycles.sample_clamp_indirect = float(arg('--clamp', 0.0))
    image = bpy.data.images.new('PaperTile', PAPER_SIZE[0], PAPER_SIZE[1], alpha=True, float_buffer=True)
    image.colorspace_settings.name = 'Non-Color'
    result = bake_one(ob, image, [tex])[..., :3]
    print('PAPER_DONE 平均 %s 上半 %s 下半 %s 左 %s 右 %s' % tuple(np.round(a.reshape(-1, 3).mean(0), 4).tolist() for a in (result, result[:PAPER_SIZE[1] // 2], result[PAPER_SIZE[1] // 2:], result[:, :PAPER_SIZE[0] // 2], result[:, PAPER_SIZE[0] // 2:])), flush=True)


def run_bake():
    shot = load_json(LAYOUT_FILE)
    scene = bpy.data.scenes[SCENE_NAME]
    bpy.context.window.scene = scene
    pulled = flag('--pulled')
    scale = int(arg('--scale', 1))
    samples = int(arg('--samples', 256))
    view_from = arg('--view-from', 'ACTIVE_CAMERA')
    tiles = arg('--tiles', os.path.join(LOCAL, PREFIX + ('_pulled_tiles' if pulled else '_tiles')))
    os.makedirs(tiles, exist_ok=True)
    if LAYOUT_FILE != SHOT_FILE:
        place_layout(scene, shot)
    disable_screen_fade()
    mesh = build_merged_mesh(scene, 'BakeUnit')
    if pulled:
        objects = setup_pulled(scene, shot, mesh)
        targets = ['pulled']
    else:
        objects = setup_array(scene, shot, mesh)
        selection = arg('--plates', '1,1' if flag('--aux') else 'visible')
        if selection == 'all':
            targets = [plate_key(p) for p in shot['plates']]
        elif selection == 'visible':
            targets = [plate_key(p) for p in shot['plates'] if plate_in_frame(p, shot)]
        else:
            targets = ['r%s_k%s' % tuple(item.split(',')) for item in selection.split()]
    setup_cycles(scene, samples, view_from)
    scene.cycles.sample_clamp_indirect = float(arg('--clamp', 0.0))
    nodes = setup_bake_nodes()
    w, h = BL.TILE_W * scale, BL.TILE_H * scale
    image = bpy.data.images.new('BakeTile', w, h, alpha=True, float_buffer=True)
    image.colorspace_settings.name = 'Non-Color'
    if flag('--aux'):
        scene.cycles.samples = AUX_SAMPLES
        bake_aux(objects[targets[0]], image, nodes, tiles)
        return
    print('要烘 %d 块，tile %d×%d，%d 采样，%s，输出 %s' % (len(targets), w, h, samples, view_from, tiles), flush=True)
    start = time.time()
    done = 0
    for index, key in enumerate(targets):
        path = os.path.join(tiles, key + '.npy')
        if os.path.exists(path):
            continue
        # 每块不同的种子，噪点不要每块重复
        scene.cycles.seed = index + 1 + int(arg('--seed', 0))
        began = time.time()
        result = bake_one(objects[key], image, nodes)
        temp = path + '.tmp.npy'
        np.save(temp, result)
        os.replace(temp, path)
        done += 1
        print('BAKED %s %.1fs（%d/%d，累计 %.0fs，覆盖 %.1f%%）' % (key, time.time() - began, index + 1, len(targets), time.time() - start, 100.0 * float((result[..., 3] > 0).mean())), flush=True)
    print('BAKE_DONE 新烘 %d 块，用时 %.0fs' % (done, time.time() - start), flush=True)


# ---------- 拼图集 ----------
def fill_holes(rgb, mask, iterations):
    # 没烘到的 texel 用相邻烘到的 texel 的平均往外扩（块边、方块安装槽）。一圈一圈扩，块之间留的空隙也填满，防止双线性串色
    rgb = rgb.copy()
    mask = mask.copy()
    for _ in range(iterations):
        if mask.all():
            break
        acc = np.zeros_like(rgb)
        cnt = np.zeros(mask.shape, np.float32)
        for dy, dx in ((-1, 0), (1, 0), (0, -1), (0, 1), (-1, -1), (-1, 1), (1, -1), (1, 1)):
            shifted_m = np.roll(mask, (dy, dx), (0, 1))
            if dy == 1:
                shifted_m[0, :] = False
            elif dy == -1:
                shifted_m[-1, :] = False
            if dx == 1:
                shifted_m[:, 0] = False
            elif dx == -1:
                shifted_m[:, -1] = False
            acc += np.roll(rgb, (dy, dx), (0, 1)) * shifted_m[..., None]
            cnt += shifted_m
        grow = (~mask) & (cnt > 0)
        rgb[grow] = acc[grow] / cnt[grow][..., None]
        mask = mask | grow
    return rgb, mask


class Denoiser:
    # 直接调 Blender 自带的 OpenImageDenoise（C 接口），不走合成器。Bake 不走降噪器，tile 的噪点在这里处理
    def __init__(self):
        import ctypes
        folder = os.path.join(os.path.dirname(bpy.app.binary_path), 'blender.shared')
        os.add_dll_directory(folder)
        self.ct = ctypes
        lib = ctypes.CDLL(os.path.join(folder, 'OpenImageDenoise.dll'))
        lib.oidnNewDevice.restype = ctypes.c_void_p
        lib.oidnNewDevice.argtypes = [ctypes.c_int]
        lib.oidnCommitDevice.argtypes = [ctypes.c_void_p]
        lib.oidnNewFilter.restype = ctypes.c_void_p
        lib.oidnNewFilter.argtypes = [ctypes.c_void_p, ctypes.c_char_p]
        lib.oidnSetSharedFilterImage.argtypes = [ctypes.c_void_p, ctypes.c_char_p, ctypes.c_void_p, ctypes.c_int, ctypes.c_size_t, ctypes.c_size_t, ctypes.c_size_t, ctypes.c_size_t, ctypes.c_size_t]
        lib.oidnSetFilterBool.argtypes = [ctypes.c_void_p, ctypes.c_char_p, ctypes.c_bool]
        lib.oidnCommitFilter.argtypes = [ctypes.c_void_p]
        lib.oidnExecuteFilter.argtypes = [ctypes.c_void_p]
        lib.oidnReleaseFilter.argtypes = [ctypes.c_void_p]
        lib.oidnGetDeviceError.argtypes = [ctypes.c_void_p, ctypes.POINTER(ctypes.c_char_p)]
        lib.oidnGetDeviceError.restype = ctypes.c_int
        self.lib = lib
        # 1 = CPU：显卡可能还在烘别的
        self.device = lib.oidnNewDevice(1)
        lib.oidnCommitDevice(self.device)

    def run(self, rgb, normal, albedo):
        # rgb：H×W×3，float32。返回降噪后的同尺寸数组。辅助图没有噪点（cleanAux），normal 可以是 None
        ct, lib = self.ct, self.lib
        rgb = np.ascontiguousarray(rgb, np.float32)
        out = np.empty_like(rgb)
        h, w, _ = rgb.shape
        float3 = 3

        def bind(flt, name, array):
            lib.oidnSetSharedFilterImage(flt, name, array.ctypes.data_as(ct.c_void_p), float3, w, h, 0, 12, 12 * w)

        flt = lib.oidnNewFilter(self.device, b'RT')
        bind(flt, b'color', rgb)
        bind(flt, b'output', out)
        lib.oidnSetFilterBool(flt, b'hdr', True)
        albedo = np.ascontiguousarray(albedo, np.float32)
        bind(flt, b'albedo', albedo)
        lib.oidnSetFilterBool(flt, b'cleanAux', True)
        if normal is not None:
            normal = np.ascontiguousarray(normal, np.float32)
            bind(flt, b'normal', normal)
        lib.oidnCommitFilter(flt)
        lib.oidnExecuteFilter(flt)
        message = ct.c_char_p()
        if lib.oidnGetDeviceError(self.device, ct.byref(message)) != 0:
            raise RuntimeError('OIDN：%s' % message.value)
        lib.oidnReleaseFilter(flt)
        return out


def despeckle(rgb, mask):
    # 去萤火虫：比周围 5×5 中值亮很多倍的 texel 换成中值。降噪器会把孤立的亮点晕成一块斑，要在它之前去掉
    lum = rgb.mean(axis=2)
    padded = np.pad(np.where(mask, lum, np.nan), 2, mode='constant', constant_values=np.nan)
    windows = np.lib.stride_tricks.sliding_window_view(padded, (5, 5))
    with warnings.catch_warnings():
        warnings.simplefilter('ignore', category=RuntimeWarning)
        median = np.nanmedian(windows, axis=(2, 3))
    median = np.nan_to_num(median, nan=0.0)
    outlier = mask & (lum > DESPECKLE_RATIO * median + DESPECKLE_FLOOR)
    fixed = rgb.copy()
    fixed[outlier] = rgb[outlier] * (median[outlier] / np.maximum(lum[outlier], 1e-6))[..., None]
    return fixed


def box_blur(a, radius):
    # 方框模糊（积分图），a 是 H×W 或 H×W×C，边界按截断算
    h, w = a.shape[:2]
    integral = np.zeros((h + 1, w + 1) + a.shape[2:], np.float64)
    integral[1:, 1:] = a.cumsum(0).cumsum(1)
    ys, xs = np.arange(h), np.arange(w)
    y0, y1 = np.maximum(ys - radius, 0), np.minimum(ys + radius + 1, h)
    x0, x1 = np.maximum(xs - radius, 0), np.minimum(xs + radius + 1, w)
    return integral[y1][:, x1] - integral[y0][:, x1] - integral[y1][:, x0] + integral[y0][:, x0]


def smooth_fill(rgb, mask, radius):
    # 洞里填周围的低通值：直接往外扩会把噪点拉成条纹，降噪器当成结构留下来，读到块边时就是一串虚线
    weight = box_blur(mask.astype(np.float64), radius)
    blurred = box_blur(rgb * mask[..., None], radius) / np.maximum(weight, 1e-6)[..., None]
    filled, _ = fill_holes(np.where((weight > 0)[..., None], blurred, 0.0).astype(np.float32), weight > 0, max(mask.shape))
    return np.where(mask[..., None], rgb, filled).astype(np.float32)


def flatten_corner_aux(aux, scale):
    # 盒子的外轮廓在四个角是半径 12 PC 的圆角，比 texel 只宽两三倍，一格一个法线。降噪器看到法线在变，就不压这几格的噪声，读到端面顶上就是一串虚线。
    # 近端面块的两头按平面算，法线和颜色都用紧挨着的平面的值
    chart = BL.CHARTS['near']
    x0, x1 = chart.x0 * scale, (chart.x0 + chart.w) * scale
    y0, y1 = chart.y0 * scale, (chart.y0 + chart.h) * scale
    texels = math.ceil((BL.CORNER_PC - chart.u_range[0]) / (chart.u_range[1] - chart.u_range[0]) * (x1 - x0))
    aux[y0:y1, x0:x0 + texels] = aux[y0:y1, x0 + texels:x0 + texels + 1]
    aux[y0:y1, x1 - texels:x1] = aux[y0:y1, x1 - texels - 1:x1 - texels]


def blur_along_u(patch, sigma):
    # 沿块的 u 方向（盒长、近端面的 y）一维高斯。端面的结构几乎都是沿这个方向走的长条，只在这个方向上平均，既压斑块，又不碰接缝、亮条的边界
    radius = int(math.ceil(3.0 * sigma))
    weights = np.exp(-0.5 * (np.arange(-radius, radius + 1) / sigma) ** 2)
    weights /= weights.sum()
    padded = np.pad(patch, ((0, 0), (radius, radius), (0, 0)), mode='reflect')
    out = np.zeros_like(patch)
    for i, weight in enumerate(weights):
        out += weight * padded[:, i:i + patch.shape[1]]
    return out


def process_tile(tile, scale, denoiser, aux):
    # 按块处理：块裁出来，去萤火虫，补洞，四周镜像（降噪器在图像边上压不住噪声，还会把最外一行抬亮，读块边时是一条虚线），降噪；
    # 只留真烘到的 texel，再从它们往外扩，块边读到的就是干净的值
    h, w, _ = tile.shape
    rgb = np.nan_to_num(tile[..., :3].astype(np.float32), nan=0.0, posinf=0.0, neginf=0.0)
    mask = tile[..., 3] > 0
    rgb = despeckle(rgb, mask)
    out = np.zeros_like(rgb)
    out_mask = np.zeros(mask.shape, bool)
    radius = FILL_RADIUS_TEXELS * scale
    mirror = MIRROR_TEXELS * scale
    for name, chart in BL.CHARTS.items():
        x0, y0, x1, y1 = chart.x0 * scale, chart.y0 * scale, (chart.x0 + chart.w) * scale, (chart.y0 + chart.h) * scale
        patch_mask = mask[y0:y1, x0:x1]
        if not patch_mask.any():
            continue
        patch = smooth_fill(rgb[y0:y1, x0:x1], patch_mask, radius)
        wide = (min(mirror, y1 - y0 - 1), min(mirror, x1 - x0 - 1))
        pad_width = ((wide[0], wide[0]), (wide[1], wide[1]), (0, 0))
        big = np.pad(patch, pad_width, mode='reflect')
        big_aux = np.pad(aux[y0:y1, x0:x1], pad_width, mode='reflect')
        if name in AUX_NORMAL_CHARTS:
            big = denoiser.run(big, big_aux[..., :3], big_aux[..., 3:6])
        else:
            big = (1.0 - AUX_NORMAL_BLEND) * denoiser.run(big, None, big_aux[..., 3:6]) + AUX_NORMAL_BLEND * denoiser.run(big, big_aux[..., :3], big_aux[..., 3:6])
        patch = big[wide[0]:wide[0] + y1 - y0, wide[1]:wide[1] + x1 - x0]
        if name in ALONG_BLUR_TEXELS:
            patch = blur_along_u(patch, ALONG_BLUR_TEXELS[name] * scale)
        patch, _ = fill_holes(patch * patch_mask[..., None], patch_mask, max(x1 - x0, y1 - y0))
        out[y0:y1, x0:x1] = patch
        out_mask[y0:y1, x0:x1] = True
    out, _ = fill_holes(out, out_mask, BL.PAD_TEXELS * scale)
    return out


def linear_to_srgb8(rgb):
    # 第六轮是 Standard 视图、曝光 0：显示线性值 = 辐射度 clamp 到 1
    c = np.clip(rgb, 0.0, 1.0)
    encoded = np.where(c <= 0.0031308, c * 12.92, 1.055 * np.power(c, 1.0 / 2.4) - 0.055)
    return (encoded * 255.0 + 0.5).astype(np.uint8)


def write_png(path, rgb8):
    h, w, _ = rgb8.shape
    raw = b''.join(b'\x00' + rgb8[y].tobytes() for y in range(h))

    def chunk(kind, data):
        return struct.pack('>I', len(data)) + kind + data + struct.pack('>I', zlib.crc32(kind + data) & 0xffffffff)

    with open(path, 'wb') as f:
        f.write(b'\x89PNG\r\n\x1a\n' + chunk(b'IHDR', struct.pack('>IIBBBBB', w, h, 8, 2, 0, 0, 0)) + chunk(b'IDAT', zlib.compress(raw, 6)) + chunk(b'IEND', b''))


def run_assemble():
    # 图集只放烘了的盒子（完全在画外的不占地方）。JSON 的 tile_of_plate 按 plates 的顺序记每块盒子的 tile 序号，没烘的 −1，Godot 不画它们
    shot = load_json(LAYOUT_FILE)
    pulled = flag('--pulled')
    tiles = arg('--tiles', os.path.join(LOCAL, PREFIX + ('_pulled_tiles' if pulled else '_tiles')))
    out = arg('--out', os.path.join(LOCAL, PREFIX + ('_pulled_base.png' if pulled else '_base.png')))
    denoiser = Denoiser()
    aux_path = os.path.join(tiles, AUX_FILE)
    if not os.path.exists(aux_path):
        raise RuntimeError('没有辅助图 %s，先跑 --aux' % aux_path)
    aux = np.load(aux_path)
    flatten_corner_aux(aux, aux.shape[1] // BL.TILE_W)
    keys = ['pulled'] if pulled else [plate_key(p) for p in shot['plates']]
    present = [key for key in keys if os.path.exists(os.path.join(tiles, key + '.npy'))]
    if not present:
        raise RuntimeError('%s 里没有 tile' % tiles)
    columns = math.ceil(math.sqrt(len(present)))
    rows = math.ceil(len(present) / columns)
    atlas = None
    tile_size = None
    extra = arg('--extra-tiles')
    for index, key in enumerate(present):
        tile = np.load(os.path.join(tiles, key + '.npy'))
        if extra is not None and os.path.exists(os.path.join(extra, key + '.npy')):
            tile = (tile + np.load(os.path.join(extra, key + '.npy'))) * 0.5
        scale = tile.shape[1] // BL.TILE_W
        rgb8 = linear_to_srgb8(process_tile(tile, scale, denoiser, aux))
        if atlas is None:
            tile_size = rgb8.shape[:2]
            atlas = np.empty((rows * tile_size[0], columns * tile_size[1], 3), np.uint8)
        if rgb8.shape[:2] != tile_size:
            raise RuntimeError('%s 的 tile 大小 %s 和前面的 %s 不一样' % (key, rgb8.shape[:2], tile_size))
        row, column = index // columns, index % columns
        atlas[row * tile_size[0]:(row + 1) * tile_size[0], column * tile_size[1]:(column + 1) * tile_size[1]] = rgb8
        print('拼 %s（%d/%d）' % (key, index + 1, len(present)), flush=True)
    write_png(out, atlas)
    tile_of = {key: i for i, key in enumerate(present)}
    meta = dict(grid=[columns, rows], tile=[tile_size[1], tile_size[0]], plates=len(keys), tile_of_plate=[tile_of.get(key, -1) for key in keys])
    with open(os.path.splitext(out)[0] + '.json', 'w', encoding='utf-8') as f:
        json.dump(meta, f, ensure_ascii=False)
    print('ATLAS_DONE %s 网格 %s tile %s' % (out, meta['grid'], meta['tile']), flush=True)


# ---------- 乘刻线 ----------
def grain_window_frames(shot):
    # 排布的 grain_window（秒）：这张图集在动画里用的时间。返回 [(每块盒子的 dy, 相机, 淡出), ...]，隔 GRAIN_FRAME_STEP 帧取一帧，静帧的排布没有这一项，返回 None
    window = [float(v) for v in arg('--grain-window').split(',')] if arg('--grain-window') else shot.get('grain_window')
    if window is None:
        return None
    frames = load_json(arg('--grain-motion', MOTION_FILE))['frames']
    result = []
    for frame in frames[::GRAIN_FRAME_STEP]:
        if window[0] <= frame['t'] <= window[1]:
            p = frame['fade']
            camera = dict(rvec=frame['rvec'], tvec=frame['tvec'], f_px=shot['f_px'], cx=shot['cx'], cy=shot['cy'])
            result.append((frame['dy'], camera, dict(strength=1.0, center=p[:2], axes=p[2:6], power=p[6], range=p[7:9])))
    print('白玉纹按 %.2f–%.2fs 最小的淡出（%d 帧）' % (window[0], window[1], len(result)), flush=True)
    return result


def run_lines():
    # 拼好的图集上乘刻线。不用重烘、不用重新降噪，调线只跑这一步。比例和位置见 bake_lines.py
    import bake_lines as LN
    pulled = flag('--pulled')
    shot = load_json(LAYOUT_FILE)
    src = arg('--in', os.path.join(LOCAL, PREFIX + ('_pulled_base.png' if pulled else '_base.png')))
    out = arg('--out', os.path.join(LOCAL, PREFIX + ('_pulled.png' if pulled else '.png')))
    meta = json.load(open(os.path.splitext(src)[0] + '.json', encoding='utf-8'))
    config_path = arg('--lines-config', os.path.join(HERE, 'bake_lines_%s.json' % LAYOUT_NAME))
    config = LN.load_config(config_path)
    image = bpy.data.images.load(os.path.abspath(src))
    image.colorspace_settings.name = 'Non-Color'
    w, h = image.size
    pixels = np.empty(w * h * 4, np.float32)
    image.pixels.foreach_get(pixels)
    # 图是下往上，翻成 texel 坐标（左上为原点），只留 RGB
    atlas = pixels.reshape(h, w, 4)[::-1, :, :3]
    tile_w, tile_h = meta['tile']
    columns = meta['grid'][0]
    scale = tile_w // BL.TILE_W
    charts = {name: BL.CHARTS[name] for name in ('front', 'top', 'near')}
    boxes = {name: (c.x0 * scale, c.y0 * scale, c.w * scale, c.h * scale) for name, c in charts.items()}
    grids = {name: LN.chart_grid(charts[name], boxes[name][2], boxes[name][3]) for name in charts}
    weight_mask, keep_mask = LN.line_masks(config, pulled)
    weight_mask = LN.sample_mask(weight_mask, config, grids['front'])
    keep_mask = LN.sample_mask(keep_mask, config, grids['front'])
    near_factor = LN.near_edge_factor(config, charts['near'], boxes['near'][3])
    fade = LN.fade_recipe(arg('--fade', os.path.join(ROOT, 'lab', 'materials', 'baked_light_%s.tres' % LAYOUT_NAME)))
    table = LN.make_noise_table(config['grain']['seed'])
    color = np.array(config['grain']['color'], np.float32)
    plates = [shot['pulled']] if pulled else shot['plates']
    tiles = [0] if pulled else meta['tile_of_plate']
    grain_frames = None if pulled else grain_window_frames(shot)
    # 每个面在盒面坐标里的 (x, y, h)
    coords = dict(front=(grids['front'][0], grids['front'][1], np.full(grids['front'][0].shape, BL.BOX_H)),
                  top=(grids['top'][0], np.zeros(grids['top'][0].shape), grids['top'][1]),
                  near=(np.zeros(grids['near'][0].shape), grids['near'][0], grids['near'][1]))
    face_gain = dict(front=1.0, top=config['grain']['top'], near=config['grain']['near'])
    top_color = np.array(config['top_profile']['color'], np.float32)
    # 阵列的正面只算看得到的范围，省时间
    rows_of = {name: boxes[name][3] for name in charts}
    if not pulled:
        rows_of['front'] = int(np.searchsorted(grids['front'][1][:, 0], LN.GRAIN_Y_MAX))
    for plate_index, (plate, tile) in enumerate(zip(plates, tiles)):
        if tile < 0:
            continue
        row, column = tile // columns, tile % columns
        ox, oy = column * tile_w, row * tile_h
        for name in charts:
            x0, y0, width, height = boxes[name]
            patch = atlas[oy + y0:oy + y0 + height, ox + x0:ox + x0 + width]
            light = LN.to_linear(patch)
            x, y, h = coords[name]
            f = None if pulled else LN.plate_fade(plate, x, y, h, shot, fade)
            if name == 'front':
                strength = LN.pulled_strength(config, weight_mask) if pulled else LN.array_strength(config, f, weight_mask)
                light = light * (1.0 - strength)[..., None]
            elif name == 'near':
                light = light * near_factor
            else:
                # 顶面的 h 剖面：淡出照常压它，f 大的地方再往 0 收
                top_field = LN.top_profile_field(config, h, 'pulled' if pulled else plate['r'])
                scale = 1.0 if pulled else LN.falloff(f, config['top_profile']['fade_off'])
                light = light * np.exp((top_field * scale)[..., None] * top_color)
            n = rows_of[name]
            field = LN.grain_field(config, table, x[:n], y[:n], h[:n], plate.get('r', 1), plate.get('k', 0)) * face_gain[name]
            if name == 'front':
                field = field - keep_mask[:n]
            if pulled:
                gain = config['grain']['pulled']
            else:
                gain = LN.grain_gain(config, f[:n] if grain_frames is None else LN.min_fade(plate_index, plate, x[:n], y[:n], h[:n], grain_frames))
            light[:n] = light[:n] * np.exp((field * gain)[..., None] * color)
            tint = None if pulled else LN.gold_side_tint(config, plate, name)
            if tint is not None:
                light[:n] = light[:n] * np.exp(LN.grain_gain(config, f[:n])[..., None] * tint)
            patch[:] = LN.to_encoded(light)
    write_png(out, (atlas * 255.0 + 0.5).astype(np.uint8))
    with open(os.path.splitext(out)[0] + '.json', 'w', encoding='utf-8') as f:
        json.dump(meta, f, ensure_ascii=False)
    print('LINES_DONE %s（配置 %s）' % (out, config_path), flush=True)


try:
    if flag('--assemble'):
        run_assemble()
    elif flag('--lines'):
        run_lines()
    elif flag('--paper'):
        run_paper()
    else:
        run_bake()
except SystemExit:
    raise
except Exception:
    import traceback
    traceback.print_exc()
    sys.exit(1)
