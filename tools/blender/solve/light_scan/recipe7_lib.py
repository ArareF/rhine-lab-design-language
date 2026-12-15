# recipe7.py 的实现：进程内改场景，不存盘。配置项见 apply()。
import bpy, json, math, os, sys
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
TOOLS = os.path.normpath(os.path.join(HERE, '..', '..'))
sys.path.insert(0, HERE)
import recipe7_common as RC
FOG_GROUP = 'FX_CameraFog'


def disable_screen_fade():
    # 和 bake_shot.py 一样：只把 Map Range 的 To Max 改成 0。scene['fog'] 还管端面散射层、腔壁、不透明件底色，pass_index 还管吸收，都不能动
    group = bpy.data.node_groups[FOG_GROUP]
    ranges = [n for n in group.nodes if n.type == 'MAP_RANGE']
    if len(ranges) != 1:
        raise RuntimeError('%s 里的 Map Range 不是一个：%d' % (FOG_GROUP, len(ranges)))
    ranges[0].inputs['To Max'].default_value = 0.0


def setup_mask(scene):
    # 抽出盒遮罩：所有物体换成按物体索引发光的材质（索引 0 = 抽出盒发白，索引 1 = 阵列发黑），不要背景、不要灯
    mat = bpy.data.materials.new('R7_Mask')
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    out = nt.nodes.new('ShaderNodeOutputMaterial')
    em = nt.nodes.new('ShaderNodeEmission')
    info = nt.nodes.new('ShaderNodeObjectInfo')
    inv = nt.nodes.new('ShaderNodeMath')
    inv.operation = 'SUBTRACT'
    inv.inputs[0].default_value = 1.0
    nt.links.new(info.outputs['Object Index'], inv.inputs[1])
    nt.links.new(inv.outputs[0], em.inputs['Strength'])
    em.inputs['Color'].default_value = (1, 1, 1, 1)
    nt.links.new(em.outputs[0], out.inputs['Surface'])
    for ob in bpy.data.objects:
        if ob.type == 'MESH':
            if ob.name.startswith(('Reel', 'Tape', 'Fin', 'ThinLine', 'Lettering', 'Slider', 'GoldCore', 'GoldLine')):
                ob.hide_render = True
                continue
            ob.data.materials.clear()
            ob.data.materials.append(mat)
        elif ob.type == 'LIGHT':
            ob.hide_render = True
    world = bpy.data.worlds.new('R7_MaskWorld')
    world.use_nodes = True
    world.node_tree.nodes.clear()
    world.node_tree.nodes.new('ShaderNodeOutputWorld')
    scene.world = world
    scene.cycles.use_denoising = False
    scene.cycles.use_adaptive_sampling = False
    scene.cycles.max_bounces = 0
    scene.camera.data.dof.use_dof = False


# ---------- 导光盒 ----------
PC = 1.0 / 600.0
SHOT_FILE = os.path.join(TOOLS, 'shots', '0026.json')


def plate_location(key):
    # 和 build_shot_0026.py 一样：世界偏移（PC）→ Blender，都相对抽出盒。'pulled' 就是原点
    shot = json.load(open(SHOT_FILE, encoding='utf-8'))
    pulled = shot['pulled']
    if key == 'pulled':
        return (0.0, 0.0, 0.0)
    r, k = [int(v) for v in key.split(',')]
    p = next(p for p in shot['plates'] if p['r'] == r and p['k'] == k)
    return ((p['dx'] - pulled['dx']) * PC, (p['dz'] - pulled['dz']) * PC, -(p['dy'] - pulled['dy']) * PC)


def box_mesh(name, x, y, h):
    # 盒面坐标（PC）的长方体：x 宽、y 从上往下、h 距盒背
    bx = [(v - 1500.0) * PC for v in x]
    by = [(75.0 - v) * PC for v in h][::-1]
    bz = [(2000.0 - v) * PC for v in y][::-1]
    vs = [(a, b, c) for a in bx for b in by for c in bz]
    me = bpy.data.meshes.new(name)
    me.from_pydata(vs, [], [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)])
    return me


def glow_volume_material(name, color, strength, ramp=None):
    # 透明的表面 + 体积发光：放在盒子里面，光线穿过这一段就加一点光，也不挡光。
    # ramp = [z0, z1]：世界 z 从 z0（全亮）到 z1（不亮）平滑过渡，抽出盒升出阵列的部分不亮
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    out = nt.nodes.new('ShaderNodeOutputMaterial')
    tr = nt.nodes.new('ShaderNodeBsdfTransparent')
    nt.links.new(tr.outputs[0], out.inputs['Surface'])
    em = nt.nodes.new('ShaderNodeEmission')
    em.inputs['Color'].default_value = (*color, 1)
    em.inputs['Strength'].default_value = strength
    if ramp:
        geo = nt.nodes.new('ShaderNodeNewGeometry')
        sep = nt.nodes.new('ShaderNodeSeparateXYZ')
        nt.links.new(geo.outputs['Position'], sep.inputs[0])
        mr = nt.nodes.new('ShaderNodeMapRange')
        mr.interpolation_type = 'SMOOTHSTEP'
        mr.inputs['From Min'].default_value = ramp[0]
        mr.inputs['From Max'].default_value = ramp[1]
        mr.inputs['To Min'].default_value = strength
        mr.inputs['To Max'].default_value = 0.0
        nt.links.new(sep.outputs['Z'], mr.inputs['Value'])
        nt.links.new(mr.outputs[0], em.inputs['Strength'])
    nt.links.new(em.outputs[0], out.inputs['Volume'])
    return m


def glow_surface_material(name, color, strength, ramp=None):
    # 不挡相机的发光面，和 cassette_materials._gold_core 一样，多一个可选的世界 z 渐变
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    out = nt.nodes.new('ShaderNodeOutputMaterial')
    em = nt.nodes.new('ShaderNodeEmission')
    em.inputs['Color'].default_value = (*color, 1)
    em.inputs['Strength'].default_value = strength
    if ramp:
        geo = nt.nodes.new('ShaderNodeNewGeometry')
        sep = nt.nodes.new('ShaderNodeSeparateXYZ')
        nt.links.new(geo.outputs['Position'], sep.inputs[0])
        mr = nt.nodes.new('ShaderNodeMapRange')
        mr.interpolation_type = 'SMOOTHSTEP'
        mr.inputs['From Min'].default_value = ramp[0]
        mr.inputs['From Max'].default_value = ramp[1]
        mr.inputs['To Min'].default_value = strength
        mr.inputs['To Max'].default_value = 0.0
        nt.links.new(sep.outputs['Z'], mr.inputs['Value'])
        nt.links.new(mr.outputs[0], em.inputs['Strength'])
    tr = nt.nodes.new('ShaderNodeBsdfTransparent')
    lp = nt.nodes.new('ShaderNodeLightPath')
    mx = nt.nodes.new('ShaderNodeMixShader')
    nt.links.new(lp.outputs['Is Camera Ray'], mx.inputs[0])
    nt.links.new(em.outputs[0], mx.inputs[1])
    nt.links.new(tr.outputs[0], mx.inputs[2])
    nt.links.new(mx.outputs[0], out.inputs['Surface'])
    return m


def glow_sheet_material(name, color, strength, ramp=None, two_sided=False):
    # 贴着盒背的发光面：只朝盒面一侧发光（背后的盒子不亮），本身完全透明，不挡任何光线。相机看不到它（相机光线第一下先打到盒子）
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    out = nt.nodes.new('ShaderNodeOutputMaterial')
    em = nt.nodes.new('ShaderNodeEmission')
    em.inputs['Color'].default_value = (*color, 1)
    geo = nt.nodes.new('ShaderNodeNewGeometry')
    front = nt.nodes.new('ShaderNodeMath')
    front.operation = 'SUBTRACT'
    front.inputs[0].default_value = 1.0
    nt.links.new(geo.outputs['Backfacing'], front.inputs[1])
    amount = front.outputs[0]
    if two_sided:
        amount = None
    level = nt.nodes.new('ShaderNodeMath')
    level.operation = 'MULTIPLY'
    level.inputs[0].default_value = strength
    level.inputs[1].default_value = 1.0
    if amount is not None:
        nt.links.new(amount, level.inputs[1])
    if ramp:
        sep = nt.nodes.new('ShaderNodeSeparateXYZ')
        nt.links.new(geo.outputs['Position'], sep.inputs[0])
        mr = nt.nodes.new('ShaderNodeMapRange')
        mr.interpolation_type = 'SMOOTHSTEP'
        mr.inputs['From Min'].default_value = ramp[0]
        mr.inputs['From Max'].default_value = ramp[1]
        mr.inputs['To Min'].default_value = 1.0
        mr.inputs['To Max'].default_value = 0.0
        nt.links.new(sep.outputs['Z'], mr.inputs['Value'])
        lv2 = nt.nodes.new('ShaderNodeMath')
        lv2.operation = 'MULTIPLY'
        nt.links.new(level.outputs[0], lv2.inputs[0])
        nt.links.new(mr.outputs[0], lv2.inputs[1])
        level = lv2
    nt.links.new(level.outputs[0], em.inputs['Strength'])
    tr = nt.nodes.new('ShaderNodeBsdfTransparent')
    add = nt.nodes.new('ShaderNodeAddShader')
    nt.links.new(em.outputs[0], add.inputs[0])
    nt.links.new(tr.outputs[0], add.inputs[1])
    nt.links.new(add.outputs[0], out.inputs['Surface'])
    return m


def sheet_mesh(name, x, y, h):
    # 平行于盒面的一片，法线朝盒面（-Y）
    bx = [(v - 1500.0) * PC for v in x]
    bz = [(2000.0 - v) * PC for v in y]
    by = (75.0 - h) * PC
    me = bpy.data.meshes.new(name)
    me.from_pydata([(bx[0], by, bz[0]), (bx[1], by, bz[0]), (bx[1], by, bz[1]), (bx[0], by, bz[1])], [], [(0, 1, 2, 3)])
    me.update()
    if me.polygons[0].normal.y > 0:
        me.flip_normals()
    return me


def add_glow(scene, spec, index):
    # spec：plate（'2,0' 或 'pulled'）、kind（volume / surface / sheet）、x、y、h（盒面 PC 范围，sheet 的 h 是一个数）、color、strength、ramp
    name = 'R7Glow_%d' % index
    color = spec['color']
    x, y = spec.get('x', (6.0, 2994.0)), spec.get('y', (4.0, 1996.0))
    kind = spec.get('kind', 'volume')
    if kind == 'sheet':
        mat = glow_sheet_material(name, color, spec['strength'], spec.get('ramp'), spec.get('two_sided', False))
        me = sheet_mesh(name, x, y, spec['h'])
    else:
        maker = glow_volume_material if kind == 'volume' else glow_surface_material
        mat = maker(name, color, spec['strength'], spec.get('ramp'))
        me = box_mesh(name, x, y, spec['h'])
    me.materials.append(mat)
    ob = bpy.data.objects.new(name, me)
    ob.location = plate_location(spec['plate'])
    scene.collection.objects.link(ob)
    return ob


def rebuild(subs):
    # 重建模型（不存盘）。build_cassette.py、build_shot_0026.py 是脚本，常量按文本替换后 exec，源文件不动。subs：{文件名: [[原文, 新文], ...]}
    if TOOLS not in sys.path:
        sys.path.insert(0, TOOLS)
    for fname in ('build_cassette.py', 'build_shot_0026.py'):
        path = os.path.join(TOOLS, fname)
        src = open(path, encoding='utf-8').read()
        for a, b in subs.get(fname, []):
            if a not in src:
                raise RuntimeError('%s 里没有 %r' % (fname, a))
            src = src.replace(a, b)
        exec(compile(src, path, 'exec'), {'__file__': path, '__name__': '__main__'})
    import look
    look.setup_scene(bpy.data.scenes['Box'], look.build_world('W_Box', look.BOX, look.BOX_CLEAR), fog=0)
    look.setup_scene(bpy.data.scenes['Shot_0026'], look.build_world('W_Shot', look.SHOT), fog=1)
    look.build_shot_lights(bpy.data.scenes['Shot_0026'])


def rebuild_materials(cfg):
    # exp3.py 的办法：改 cassette_materials 的常量后重建节点树
    if TOOLS not in sys.path:
        sys.path.insert(0, TOOLS)
    import cassette_materials as CM
    CM.LINE.update(cfg.get('line_recipe', {}))
    CM.RESIN.update(cfg.get('resin', {}))
    CM.build_all()


# ---------- 刻线：配方里按到线的距离做软的吸收（试过，没留，见笔记） ----------
def line_mask_image(spec):
    mask = RC.line_mask(spec)
    h, w = mask.shape
    im = bpy.data.images.new('R7_LineMask', w, h, alpha=True, float_buffer=True)
    im.colorspace_settings.name = 'Non-Color'
    rgba = np.zeros((h, w, 4), np.float32)
    rgba[..., :3] = mask[::-1, :, None]
    rgba[..., 3] = 1.0
    im.pixels.foreach_set(rgba.ravel())
    return im


def add_soft_line(spec):
    # 透射色乘 1 − tint·遮罩，只在正面、只在 Shot_0026（场景属性 fog）。光线每穿过这里一次就少一点，所以跟着光走：亮处看得清，暗处和淡出区跟着淡
    if TOOLS not in sys.path:
        sys.path.insert(0, TOOLS)
    import cassette_materials as CM
    nt = bpy.data.materials['M_Resin'].node_tree
    b = next(n for n in nt.nodes if n.type == 'BSDF_PRINCIPLED' and n.inputs['Transmission Weight'].is_linked)
    src = b.inputs['Base Color'].links[0].from_socket
    tc = nt.nodes.new('ShaderNodeTexCoord')
    sep = nt.nodes.new('ShaderNodeSeparateXYZ')
    nt.links.new(tc.outputs['Object'], sep.inputs[0])
    uv = nt.nodes.new('ShaderNodeCombineXYZ')
    nt.links.new(CM._map_linear(nt, sep.outputs['X'], -2.5, 2.5, 0.0, 1.0), uv.inputs['X'])
    nt.links.new(CM._map_linear(nt, sep.outputs['Z'], 0.0, 10.0 / 3.0, 0.0, 1.0), uv.inputs['Y'])
    tex = nt.nodes.new('ShaderNodeTexImage')
    tex.image = line_mask_image(spec)
    tex.extension = 'EXTEND'
    nt.links.new(uv.outputs[0], tex.inputs['Vector'])
    # 正面：物体 y 约 -0.125（h = 150）
    front = CM._map(nt, sep.outputs['Y'], -0.118, -0.112, 1.0, 0.0)
    amount = CM._math(nt, 'MULTIPLY', CM._math(nt, 'MULTIPLY', tex.outputs['Color'], front), CM._scene_attr(nt, 'fog'))
    if 'x_ramp' in spec:
        # 阵列的盒子沿 x 的权重：原片里线在 x 大的那头才明显（x0、x1 之间从 low 到 1）。抽出盒（物体索引 0）全长都看得到，不用
        x0, x1, low = spec['x_ramp']
        ramp = CM._map(nt, sep.outputs['X'], (x0 - 1500.0) * PC, (x1 - 1500.0) * PC, low, 1.0)
        info = nt.nodes.new('ShaderNodeObjectInfo')
        amount = CM._math(nt, 'MULTIPLY', amount, CM._math(nt, 'MAXIMUM', ramp, CM._math(nt, 'SUBTRACT', 1.0, info.outputs['Object Index'])))
    tint = spec.get('tint', (0.96, 0.96, 0.96))
    mix = nt.nodes.new('ShaderNodeMix')
    mix.data_type = 'RGBA'
    mix.blend_type = 'MULTIPLY'
    nt.links.new(amount, mix.inputs['Factor'])
    nt.links.new(src, mix.inputs['A'])
    mix.inputs['B'].default_value = (*tint, 1)
    nt.links.new(mix.outputs['Result'], b.inputs['Base Color'])


# ---------- 刻线：盒内一条吸光的带子 ----------
def inner_line_mesh(spec):
    # 每条线一条薄带，平行于盒面，在深度 depth 处（距正面 PC）。光线穿过就乘透射色，粗糙透射把它糊开，所以边是软的，深度决定斜看时的位移
    verts, faces = [], []
    h = 150.0 - spec['depth']
    _yt, _layout_path = RC.layout_y, RC.layout_path
    def to3(x, y):
        return ((x - 1500.0) * PC, (75.0 - h) * PC, (2000.0 - y) * PC)
    for name, width in spec['lines']:
        path, closed = _layout_path(name)
        pts = [(x, _yt(y)) for x, y in path]
        if closed:
            pts = pts + [pts[0]]
        n = len(pts)
        rows = []
        for i in range(n):
            ax, ay = pts[i - 1] if i > 0 else pts[i]
            bx, by = pts[i + 1] if i < n - 1 else pts[i]
            if closed and i == 0:
                ax, ay = pts[n - 2]
            if closed and i == n - 1:
                bx, by = pts[1]
            d0 = (pts[i][0] - ax, pts[i][1] - ay)
            d1 = (bx - pts[i][0], by - pts[i][1])
            l0, l1 = math.hypot(*d0) or 1.0, math.hypot(*d1) or 1.0
            n0, n1 = (-d0[1] / l0, d0[0] / l0), (-d1[1] / l1, d1[0] / l1)
            if i == 0 and not closed:
                n0 = n1
            if i == n - 1 and not closed:
                n1 = n0
            mx, my = n0[0] + n1[0], n0[1] + n1[1]
            ml = math.hypot(mx, my) or 1.0
            mx, my = mx / ml, my / ml
            k = 1.0 / max(mx * n1[0] + my * n1[1], 0.45)
            base = len(verts)
            verts.append(to3(pts[i][0] + mx * k * width * 0.5, pts[i][1] + my * k * width * 0.5))
            verts.append(to3(pts[i][0] - mx * k * width * 0.5, pts[i][1] - my * k * width * 0.5))
            rows.append(base)
        for a, b in zip(rows, rows[1:]):
            faces.append((a, a + 1, b + 1, b))
    me = bpy.data.meshes.new('R7_InnerLines')
    me.from_pydata(verts, [], faces)
    return me


def add_inner_lines(scene, spec):
    # spec：depth、lines（[[路径名, 宽 PC], ...]）、through（透射色）、plates（默认全部，含抽出盒）。只进 Shot_0026，Box 不受影响
    me = inner_line_mesh(spec)
    mat = bpy.data.materials.new('R7_InnerLine')
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    out = nt.nodes.new('ShaderNodeOutputMaterial')
    tr = nt.nodes.new('ShaderNodeBsdfTransparent')
    tr.inputs['Color'].default_value = (*spec['through'], 1)
    nt.links.new(tr.outputs[0], out.inputs['Surface'])
    me.materials.append(mat)
    shot = json.load(open(SHOT_FILE, encoding='utf-8'))
    keys = ['%d,%d' % (p['r'], p['k']) for p in shot['plates']] + ['pulled']
    coll = bpy.data.collections.new('R7_InnerLines')
    scene.collection.children.link(coll)
    for key in spec.get('plates', keys):
        ob = bpy.data.objects.new('R7Line_' + key, me)
        ob.location = plate_location(key)
        coll.objects.link(ob)


# ---------- 闭包警告：静态估计，看实际有没有丢东西 ----------
def closure_test(mode):
    # zero：散射体积密度设 0，节点还连着（静态计数不变，有警告）；removed：把这个节点去掉（静态计数少，没有警告）。两张图应该只差噪声
    nt = bpy.data.materials['M_Resin'].node_tree
    vsc = next(n for n in nt.nodes if n.type == 'VOLUME_SCATTER')
    print('M_Resin 闭包节点：', sorted(n.type for n in nt.nodes if n.type in ('BSDF_PRINCIPLED', 'BSDF_DIFFUSE', 'BSDF_TRANSLUCENT', 'BSDF_TRANSPARENT', 'EMISSION', 'VOLUME_ABSORPTION', 'VOLUME_SCATTER')), flush=True)
    for link in list(vsc.inputs['Density'].links):
        nt.links.remove(link)
    vsc.inputs['Density'].default_value = 0.0
    if mode == 'removed':
        add = vsc.outputs[0].links[0].to_node
        ab = next(n for n in nt.nodes if n.type == 'VOLUME_ABSORPTION')
        out = add.outputs[0].links[0].to_socket
        nt.nodes.remove(add)
        nt.nodes.remove(vsc)
        nt.links.new(ab.outputs[0], out)


def setup_line_mask_view(scene, spec):
    # 软线遮罩从相机看的样子：盒子正面发遮罩的值，其余全黑，不要光。recipe7_fade.py --line 用它在画面上模拟"拼图集时按亮度乘线"，不用真烘
    if TOOLS not in sys.path:
        sys.path.insert(0, TOOLS)
    import cassette_materials as CM
    image = line_mask_image(spec)
    mat = bpy.data.materials.new('R7_LineView')
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    out = nt.nodes.new('ShaderNodeOutputMaterial')
    em = nt.nodes.new('ShaderNodeEmission')
    tc = nt.nodes.new('ShaderNodeTexCoord')
    sep = nt.nodes.new('ShaderNodeSeparateXYZ')
    nt.links.new(tc.outputs['Object'], sep.inputs[0])
    uv = nt.nodes.new('ShaderNodeCombineXYZ')
    nt.links.new(CM._map_linear(nt, sep.outputs['X'], -2.5, 2.5, 0.0, 1.0), uv.inputs['X'])
    nt.links.new(CM._map_linear(nt, sep.outputs['Z'], 0.0, 10.0 / 3.0, 0.0, 1.0), uv.inputs['Y'])
    tex = nt.nodes.new('ShaderNodeTexImage')
    tex.image = image
    tex.extension = 'EXTEND'
    nt.links.new(uv.outputs[0], tex.inputs['Vector'])
    front = CM._map(nt, sep.outputs['Y'], -0.118, -0.112, 1.0, 0.0)
    # 绿通道：正面的线。红通道：近端面靠正面那一段（near_edge = [h0, h1]，h0 开始、h1 全深），只在 x≈0 的面上。蓝通道：沿盒长的权重（x_ramp）
    line = CM._math(nt, 'MULTIPLY', tex.outputs['Color'], front)
    h0, h1 = spec.get('near_edge', (200.0, 201.0))
    ramp = nt.nodes.new('ShaderNodeMapRange')
    ramp.interpolation_type = 'SMOOTHSTEP'
    ramp.inputs['From Min'].default_value = (75.0 - h0) * PC
    ramp.inputs['From Max'].default_value = (75.0 - h1) * PC
    ramp.inputs['To Min'].default_value = 0.0
    ramp.inputs['To Max'].default_value = 1.0
    nt.links.new(sep.outputs['Y'], ramp.inputs['Value'])
    near_face = CM._map(nt, sep.outputs['X'], -2.499, -2.49, 1.0, 0.0)
    near = CM._math(nt, 'MULTIPLY', ramp.outputs[0], near_face)
    col = nt.nodes.new('ShaderNodeCombineColor')
    nt.links.new(near, col.inputs[0])
    nt.links.new(line, col.inputs[1])
    rx0, rx1, rlow = spec['x_ramp']
    nt.links.new(CM._map(nt, sep.outputs['X'], (rx0 - 1500.0) * PC, (rx1 - 1500.0) * PC, rlow, 1.0), col.inputs[2])
    nt.links.new(col.outputs[0], em.inputs['Color'])
    em.inputs['Strength'].default_value = 1.0
    nt.links.new(em.outputs[0], out.inputs['Surface'])
    black = bpy.data.materials.new('R7_Black')
    black.use_nodes = True
    black.node_tree.nodes.clear()
    bo = black.node_tree.nodes.new('ShaderNodeOutputMaterial')
    bd = black.node_tree.nodes.new('ShaderNodeEmission')
    bd.inputs['Strength'].default_value = 0.0
    black.node_tree.links.new(bd.outputs[0], bo.inputs['Surface'])
    for ob in bpy.data.objects:
        if ob.type == 'MESH':
            if ob.name.startswith(('Reel', 'Tape', 'Fin', 'ThinLine', 'Lettering', 'Slider', 'GoldCore', 'GoldLine')):
                ob.hide_render = True
                continue
            is_cover = ob.name == 'Cover' or ob.name.endswith('_Cover')
            ob.data.materials.clear()
            ob.data.materials.append(mat if is_cover else black)
        elif ob.type == 'LIGHT':
            ob.hide_render = True
    world = bpy.data.worlds.new('R7_LineWorld')
    world.use_nodes = True
    world.node_tree.nodes.clear()
    world.node_tree.nodes.new('ShaderNodeOutputWorld')
    scene.world = world
    scene.cycles.use_denoising = False
    scene.cycles.use_adaptive_sampling = False
    scene.cycles.max_bounces = 0
    scene.camera.data.dof.use_dof = False


def add_unit_internals():
    # 阵列单元里加卷盘、薄膜（现在 UNIT_PARTS 只有外壳）。查低频的斜向明暗是不是身后盒子的内部件透过来的
    unit = bpy.data.collections['Shot_ArrayUnit']
    source = bpy.data.collections['CST_Internals']
    for src in source.objects:
        dup = bpy.data.objects.new('U_Shot_ArrayUnit_' + src.name, src.data)
        dup.pass_index = 1
        dup.color = src.color
        unit.objects.link(dup)


def add_unit_labels():
    # 阵列单元里加标签（不透光的纸）。原片 24.0s 盒子之间那串暗色细条就是每块盒子标签的标题字和黑条，现在 UNIT_PARTS 没有标签
    unit = bpy.data.collections['Shot_ArrayUnit']
    src = bpy.data.objects['Label']
    dup = bpy.data.objects.new('U_Shot_ArrayUnit_Label', src.data)
    dup.pass_index = 1
    unit.objects.link(dup)


def apply(scene, cfg):
    # 配置项：
    #   rebuild：{文件名: [[原文, 新文], ...]} 按文本替换常量后重建模型（比如 GW, GB, GD）
    #   line_recipe、resin：cassette_materials.LINE、RESIN 的覆盖
    #   soft_line：add_soft_line 的 spec（lines：[[路径名, σ, 权重], ...]，shift_y，vertical，tint）
    #   unit_internals：阵列单元里加卷盘、薄膜
    #   unit_labels：阵列单元里加标签
    #   lights_no_volume：这些灯不照体积散射；light_power：{灯名: 功率}
    #   inner_lines：add_inner_lines 的 spec（盒内吸光的带子）
    #   closure_test：zero / removed，见 closure_test()
    #   no_old_gold：去掉原来的发光条和细线（GoldCore*、GoldLine*）
    #   glow：[add_glow 的 spec, ...]
    if 'rebuild' in cfg:
        rebuild(cfg['rebuild'])
    if 'line_recipe' in cfg or 'resin' in cfg:
        rebuild_materials(cfg)
    disable_screen_fade()
    if 'soft_line' in cfg:
        add_soft_line(cfg['soft_line'])
    if cfg.get('unit_internals'):
        add_unit_internals()
    if cfg.get('unit_labels'):
        add_unit_labels()
    for name in cfg.get('lights_no_volume', []):
        # 这盏灯不照体积散射：查中上方的暗谷是不是灯把盒子里的散射照亮了
        bpy.data.objects[name].visible_volume_scatter = False
    for name, power in cfg.get('light_power', {}).items():
        bpy.data.objects[name].data.energy = power
    if 'inner_lines' in cfg:
        add_inner_lines(scene, cfg['inner_lines'])
    if 'closure_test' in cfg:
        closure_test(cfg['closure_test'])
    if cfg.get('no_old_gold'):
        for ob in bpy.data.objects:
            if ob.name.startswith(('GoldCore', 'GoldLine')):
                ob.hide_render = True
    for i, spec in enumerate(cfg.get('glow', [])):
        add_glow(scene, spec, i)


def render(scene, out, samples, crop, holdout):
    scene.render.engine = 'CYCLES'
    # 只改这个进程里的偏好，不会存回用户的 Blender
    prefs = bpy.context.preferences.addons['cycles'].preferences
    prefs.compute_device_type = 'OPTIX'
    prefs.get_devices()
    for d in prefs.devices:
        d.use = d.type == 'OPTIX'
    scene.cycles.device = 'GPU'
    scene.cycles.samples = samples
    if holdout:
        sys.path.insert(0, TOOLS)
        import shot_common as SC
        h = json.load(open(os.path.join(TOOLS, 'shots', 'holdout.json'), encoding='utf-8'))[holdout]
        SC.set_camera(scene.camera, h['rvec'], h['tvec'], h['f_px'])
        scene.camera.data.dof.use_dof = False
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = 'PNG'
    scene.render.image_settings.color_mode = 'RGB'
    scene.render.filepath = out
    if crop:
        x0, y0, x1, y1 = [float(v) for v in crop]
        rx, ry = scene.render.resolution_x, scene.render.resolution_y
        scene.render.use_border = True
        scene.render.use_crop_to_border = True
        scene.render.border_min_x = x0 / rx
        scene.render.border_max_x = x1 / rx
        scene.render.border_min_y = 1.0 - y1 / ry
        scene.render.border_max_y = 1.0 - y0 / ry
    bpy.ops.render.render(write_still=True, scene=scene.name)
    print('RENDERED', out, flush=True)
