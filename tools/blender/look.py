# 光：Box 和 Shot_0026 各一个世界（W_Box、W_Shot），由同一个函数生成，亮度和颜色不同。
# 均匀穹顶 + 后方主光 + 前上方补光 + 正下方的光（Shot_0026 再加走道方向的侧光）+ 反射里很窄的前方暗区。相机光线只看到背景色。
# 世界的颜色按时刻写在各自的 tint 里。原片单层 R−B 8 还低于背景的 9，树脂又有吸收，所以 Box 的世界比背景冷；这是补偿。
# 方向和强度的证据见 docs/lab-notes/cassette-model.md §5。
import bpy, math, os, sys
from mathutils import Matrix

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import cassette_materials as CM

LIGHT = dict(
    volume_bounces=24,
    key_az=0.0,          # 主光方位角：0 = 盒背 +Y，负值偏向 -X
    key_el=0.0,
    key_in=20.0,
    key_out=45.0,
    fill_az=180.0,       # 补光在盒面正前方的上方
    fill_el=50.0,
    fill_in=20.0,
    fill_out=45.0,
    side_az=-90.0,       # 侧光：顺着走道从 −X 来，端面和靠 −X 的板面靠它发亮
    side_el=5.0,
    side_in=15.0,
    side_out=40.0,
    low_in=20.0,         # 正下方的光。Box 里盒子底边朝它敞开；阵列里被地面挡住，所以顶面在 Box 亮、在阵列暗
    low_out=60.0,
    # 螺丝的暗斑说明反射里盒面正前方是暗的，只对光泽光线生效，范围很窄
    front_in=6.0,
    front_out=18.0,
    front_color=(0.10, 0.105, 0.15),
    # 清晰态掠射的面（35s 顶面）几乎全是反射，反射方向在盒背低空。原片这里是暖的 (213,200,192)，不是世界的中性白
    back_el=10.0,
    back_in=15.0,
    back_out=35.0,
    back_color=(0.67, 0.58, 0.53),
    camera_bg=1.0,       # 相机光线看到的背景色倍数（做线性分解时设 0）
)

# 28–31s（Box）：抽出来以后四面都是亮的，穹顶为主，不需要主光
BOX = dict(dome=0.92, key=0.0, fill=0.30, low=0.145, back=0.0, tint=(0.973, 1.0, 1.055))
# 35s（Box，clarity=1）：盖板清晰后直接看到背后的世界，主光和下方光都收掉。标签、方块比 28s 亮（L234 对 216，L190 对 162），补光加强。
# Box 的世界按 clarity 在 BOX 和 BOX_CLEAR 之间插值
BOX_CLEAR = dict(dome=0.86, key=0.049, fill=2.3, low=0.0, back=1.0, tint=(1.0, 1.0, 1.0))
# 26s（Shot_0026）：按现在的屏幕淡出把原片反算回无淡出，全球面解出来的（solve/light_scan/fit_sky.py，cassette-recipe7.md 阶段 4、主会话验收阶段 4）。
# 暖的穹顶加一盏很大的冷背光，方向只有盒背这一个。后方的光不可少（去掉后全图差很多），但亮度上穹顶占七成。权重连抽出盒、方块一起解（阶段 5 记录）。
# 同一个世界解不了两个时刻：标签、方块是不透明的，从 26s 到 28s 暗了 1.18、1.25 倍，而 26s 它们还被阵列挡着一半天空。
# 环境光偏暖、背光单独偏冷还是补偿：背光占抽出盒三成、阵列一成多，靠它把两边的暖度分开。只按阵列解时抽出盒 R−B 34–41（原片 21–26）。
# key_in、key_out 写在这里：LIGHT 是共用的，BOX_CLEAR 的主光还是 20–45°。
SHOT = dict(
    dome=1.0, dome_tint=(1.387, 1.197, 0.993),
    key=1.0, key_tint=(1.419, 2.093, 3.224), key_in=30.0, key_out=75.0,
    fill=0.0,
    side=0.0,
    low=0.0, tint=(1.0, 1.0, 1.0),
)

# 26s 的局部灯。走道里的灯要穿过树脂（through=True）：光从端面进去在板里散开，靠近端面的板面才跟着亮。
# 原片端面上暗下亮、k 越大越暗，而且 V 形两侧对称，世界光解释不了，所以灯在走道里、顺着 V 形放两块。这还是补偿：去掉后画面中间的近端面暗 16 级。
# 第五、六轮的标签灯、端面灯阶段 4 量到不需要了（加上全图 |dL| 只差 0.01、0.03），去掉。
SHOT_LIGHTS = [
    # 走道面光，朝 +X。k>0 一侧、k<0 一侧各一块，k 小的一头离端面近。功率、颜色是和世界一起解的权重，峰值进功率
    dict(name='ShotLight_Corridor', loc=(-2.85, -2.2, 1.28), power=13.6, area=(0.8, 4.2), tilt=16.0, yaw=-5.0, color=(0.895, 0.935, 1.0), through=True),
    dict(name='ShotLight_CorridorB', loc=(-2.83, 2.6, 1.285), power=16.7, area=(0.8, 5.0), tilt=-16.0, yaw=4.0, color=(0.895, 0.935, 1.0), through=True),
]


def build_shot_lights(scene):
    # 配方里已经没有的灯要删掉，否则旧文件里还亮着
    keep = {d['name'] for d in SHOT_LIGHTS}
    for o in [o for o in bpy.data.objects if o.name.startswith('ShotLight_') and o.name not in keep]:
        ld = o.data
        bpy.data.objects.remove(o)
        bpy.data.lights.remove(ld)
    for d in SHOT_LIGHTS:
        o = bpy.data.objects.get(d['name'])
        if o is None:
            ld = bpy.data.lights.new(d['name'], 'POINT')
            o = bpy.data.objects.new(d['name'], ld)
            scene.collection.objects.link(o)
        if d.get('area'):
            # 长条面光，朝 +X。size 是竖向，size_y 沿走道；tilt 让它顺着阵列的斜度
            o.data.type = 'AREA'
            o.data.shape = 'RECTANGLE'
            o.data.size, o.data.size_y = d['area']
            o.rotation_euler = (Matrix.Rotation(math.radians(d.get('yaw', 0.0)), 3, 'Z') @ Matrix.Rotation(math.radians(d.get('tilt', 0.0)), 3, 'X') @ Matrix.Rotation(-math.pi / 2, 3, 'Y')).to_euler('XYZ')
        o.data.energy = d['power']
        o.data.color = d.get('color', (1.0, 1.0, 1.0))
        o.data.shadow_soft_size = d.get('radius', 0.3)
        o.location = d['loc']
        # 只给漫反射用：纸、方块、端面的散射层。不进光泽和透射，否则树脂表面上有一团高光
        o.visible_camera = False
        o.visible_glossy = False
        o.visible_transmission = d.get('through', False)


def direction(az, el):
    a, e = math.radians(az), math.radians(el)
    return (math.sin(a) * math.cos(e), math.cos(a) * math.cos(e), math.sin(e))


def build_world(name, levels, clear=None):
    w = bpy.data.worlds.get(name) or bpy.data.worlds.new(name)
    w.use_nodes = True
    nt = w.node_tree
    nt.nodes.clear()
    out = nt.nodes.new('ShaderNodeOutputWorld')
    bg = nt.nodes.new('ShaderNodeBackground')
    tc = nt.nodes.new('ShaderNodeTexCoord')
    lp = nt.nodes.new('ShaderNodeLightPath')
    n = nt.nodes.new('ShaderNodeVectorMath')
    n.operation = 'NORMALIZE'
    nt.links.new(tc.outputs['Generated'], n.inputs[0])

    def cone(d, a_in, a_out):
        dp = nt.nodes.new('ShaderNodeVectorMath')
        dp.operation = 'DOT_PRODUCT'
        dp.inputs[1].default_value = d
        nt.links.new(n.outputs[0], dp.inputs[0])
        m = nt.nodes.new('ShaderNodeMapRange')
        m.interpolation_type = 'SMOOTHSTEP'
        m.inputs['From Min'].default_value = math.cos(math.radians(a_out))
        m.inputs['From Max'].default_value = math.cos(math.radians(a_in))
        nt.links.new(dp.outputs['Value'], m.inputs['Value'])
        return m.outputs[0]

    def level(k):
        # 亮度：没有 clear 时是常数，有 clear 时按场景属性 clarity 插值
        v = nt.nodes.new('ShaderNodeMapRange')
        v.inputs['To Min'].default_value = levels[k] if isinstance(k, str) else levels['tint'][k]
        v.inputs['To Max'].default_value = (clear.get(k, levels[k]) if isinstance(k, str) else clear['tint'][k]) if clear else (levels[k] if isinstance(k, str) else levels['tint'][k])
        a = nt.nodes.new('ShaderNodeAttribute')
        a.attribute_type = 'VIEW_LAYER'
        a.attribute_name = 'clarity'
        nt.links.new(a.outputs['Fac'], v.inputs['Value'])
        return v.outputs[0]

    def scaled(sock, col, s):
        ms = nt.nodes.new('ShaderNodeMath')
        ms.operation = 'MULTIPLY'
        nt.links.new(s, ms.inputs[1])
        nt.links.new(sock, ms.inputs[0])
        v = nt.nodes.new('ShaderNodeVectorMath')
        v.operation = 'SCALE'
        nt.links.new(col, v.inputs[0])
        nt.links.new(ms.outputs[0], v.inputs['Scale'])
        return v.outputs[0]

    def add(a, b):
        v = nt.nodes.new('ShaderNodeVectorMath')
        v.operation = 'ADD'
        nt.links.new(a, v.inputs[0])
        nt.links.new(b, v.inputs[1])
        return v.outputs[0]

    tc3 = nt.nodes.new('ShaderNodeCombineXYZ')
    for i, name_ in enumerate('XYZ'):
        nt.links.new(level(i), tc3.inputs[name_])
    tint = tc3.outputs[0]
    one = nt.nodes.new('ShaderNodeValue')
    one.outputs[0].default_value = 1.0
    def col_of(name):
        # 这盏光自己的颜色；没写就用世界的 tint
        if name + '_tint' not in levels:
            return tint
        c = nt.nodes.new('ShaderNodeCombineXYZ')
        for i, axis in enumerate('XYZ'):
            c.inputs[axis].default_value = levels[name + '_tint'][i]
        return c.outputs[0]

    dome = scaled(one.outputs[0], col_of('dome'), level('dome'))
    # 主光的锥角可以按世界给（SHOT），不写用 LIGHT 的
    key = scaled(cone(direction(LIGHT['key_az'], LIGHT['key_el']), levels.get('key_in', LIGHT['key_in']), levels.get('key_out', LIGHT['key_out'])), col_of('key'), level('key'))
    fill = scaled(cone(direction(LIGHT['fill_az'], LIGHT['fill_el']), LIGHT['fill_in'], LIGHT['fill_out']), col_of('fill'), level('fill'))
    low = scaled(cone((0.0, 0.0, -1.0), LIGHT['low_in'], LIGHT['low_out']), tint, level('low'))
    total = add(add(add(dome, key), fill), low)
    if 'side' in levels:
        total = add(total, scaled(cone(direction(LIGHT['side_az'], LIGHT['side_el']), LIGHT['side_in'], LIGHT['side_out']), col_of('side'), level('side')))

    # 反射里很窄的前方暗区
    front = cone((0.0, -1.0, 0.0), LIGHT['front_in'], LIGHT['front_out'])
    gf = nt.nodes.new('ShaderNodeMath')
    gf.operation = 'MULTIPLY'
    nt.links.new(front, gf.inputs[0])
    nt.links.new(lp.outputs['Is Glossy Ray'], gf.inputs[1])
    mg = nt.nodes.new('ShaderNodeMix')
    mg.data_type = 'RGBA'
    nt.links.new(gf.outputs[0], mg.inputs['Factor'])
    nt.links.new(total, mg.inputs['A'])
    mg.inputs['B'].default_value = (*LIGHT['front_color'], 1)
    reflected = mg.outputs['Result']
    if 'back' in levels:
        gb = nt.nodes.new('ShaderNodeMath')
        gb.operation = 'MULTIPLY'
        nt.links.new(cone(direction(0.0, LIGHT['back_el']), LIGHT['back_in'], LIGHT['back_out']), gb.inputs[0])
        nt.links.new(lp.outputs['Is Glossy Ray'], gb.inputs[1])
        gb2 = nt.nodes.new('ShaderNodeMath')
        gb2.operation = 'MULTIPLY'
        nt.links.new(gb.outputs[0], gb2.inputs[0])
        nt.links.new(level('back'), gb2.inputs[1])
        # 只算反射：粗糙透射的光线也算光泽光线，它们直接穿过盒子朝这个方向走
        nr = nt.nodes.new('ShaderNodeMath')
        nr.operation = 'SUBTRACT'
        nr.inputs[0].default_value = 1.0
        nt.links.new(lp.outputs['Is Transmission Ray'], nr.inputs[1])
        gb3 = nt.nodes.new('ShaderNodeMath')
        gb3.operation = 'MULTIPLY'
        nt.links.new(gb2.outputs[0], gb3.inputs[0])
        nt.links.new(nr.outputs[0], gb3.inputs[1])
        mb = nt.nodes.new('ShaderNodeMix')
        mb.data_type = 'RGBA'
        nt.links.new(gb3.outputs[0], mb.inputs['Factor'])
        nt.links.new(reflected, mb.inputs['A'])
        mb.inputs['B'].default_value = (*LIGHT['back_color'], 1)
        reflected = mb.outputs['Result']

    # 相机光线只看到背景色
    cam_col = nt.nodes.new('ShaderNodeRGB')
    cam_col.outputs[0].default_value = (*(c * LIGHT['camera_bg'] for c in CM.BG), 1)
    mc = nt.nodes.new('ShaderNodeMix')
    mc.data_type = 'RGBA'
    nt.links.new(lp.outputs['Is Camera Ray'], mc.inputs['Factor'])
    nt.links.new(reflected, mc.inputs['A'])
    nt.links.new(cam_col.outputs[0], mc.inputs['B'])
    nt.links.new(mc.outputs['Result'], bg.inputs['Color'])
    bg.inputs['Strength'].default_value = 1.0
    nt.links.new(bg.outputs[0], out.inputs['Surface'])
    return w


def setup_scene(scene, world, fog):
    scene.world = world
    scene['fog'] = float(fog)
    if 'clarity' not in scene:
        scene['clarity'] = 0.0
    scene.id_properties_ui('clarity').update(min=0.0, max=1.0, soft_min=0.0, soft_max=1.0, description='0 磨砂（00:26），1 清晰（35s）')
    # 色彩管理不染色：Standard、无 look
    scene.view_settings.view_transform = 'Standard'
    scene.view_settings.look = 'None'
    scene.view_settings.exposure = 0.0
    scene.view_settings.gamma = 1.0
    scene.render.engine = 'CYCLES'
    scene.render.resolution_x = 1920
    scene.render.resolution_y = 1080
    c = scene.cycles
    c.device = 'GPU'
    c.samples = 128
    c.use_adaptive_sampling = True
    c.adaptive_threshold = 0.02
    c.use_denoising = True
    c.denoiser = 'OPTIX'
    c.max_bounces = 64
    c.diffuse_bounces = 8
    c.glossy_bounces = 16
    c.transmission_bounces = 64
    c.transparent_max_bounces = 32
    c.volume_bounces = LIGHT['volume_bounces']
    c.caustics_reflective = True
    c.caustics_refractive = True
    c.blur_glossy = 0.0
    c.sample_clamp_direct = 0.0
    c.sample_clamp_indirect = 0.0
