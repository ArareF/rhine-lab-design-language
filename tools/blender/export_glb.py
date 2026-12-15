# 把 cassette.blend 里的专辑盒导出成 Godot 用的 GLB，不存 .blend。从项目根目录运行：
#   "C:/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b assets/local/cassette/cassette.blend -P tools/blender/export_glb.py
# 输出 assets/local/cassette/cassette.glb（原片衍生，不进仓库）。Godot 怎么读它见 lab/archive_cassette.gd。
#
# 导出前在内存里改三件事（配方和文件都不动）：
# 1. 盖板应用 Bevel，删掉内腔那个独立的壳：Godot 里盖板只画外表面（docs/GLASS.md §3）。方块安装槽连在外壳上，会留下。
# 2. 面属性、透射比烘到顶点色 COLOR_0（FLOAT_COLOR，线性）：
#    Cover：R=cst_line、G=cst_dark、B=cst_edge。
#    卷盘和薄膜：透射比本身。Blender 里每个面存开方（光线穿过闭合薄环的两个面），Godot 只画一层，这里平方回来。
# 3. 材质换成同名的简单 Principled：Cycles 节点 glTF 读不懂，Godot 按材质名替换配方。M_Label 带 label.png。
# 4. 阵列单元的部件（盖板、方块、螺丝）写烘焙 UV，导出成 TEXCOORD_1（Godot 的 UV2）。规则和烘焙共用 bake_layout.py。
#
# 坐标：glTF 是 y 朝上，Blender (x, y, z) → Godot (x, z, −y)。盒宽 5、高 10/3、厚 0.25，正面朝 +Z。
import bpy, bmesh, json, os, struct, sys, traceback

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from cassette_layout import TICKS
import bake_layout

ROOT =os.path.normpath(os.path.join(HERE, '..', '..'))
OUT = os.path.join(ROOT, 'assets', 'local', 'cassette', 'cassette.glb')
LABEL = os.path.join(ROOT, 'assets', 'local', 'cassette', 'label.png')

EXPORT_COLLECTIONS = ('CST_Body', 'CST_Details', 'CST_Internals', 'CST_IP')
# 盒面左下两个小刻痕（cassette_layout.TICKS）：原片几乎看不出来，比同样标 cst_dark 的斜线条淡得多。烘顶点色时压低权重
TICK_DARK_WEIGHT = 0.12
# Blender 坐标 → PC 坐标
PC_PER_UNIT = 600.0
BOX_HALF_WIDTH_UNITS = 2.5
BOX_HEIGHT_PC = 2000.0
SIMPLE_MATERIALS = ('M_Resin', 'M_Block', 'M_Label', 'M_Screw', 'M_ScrewSlot', 'M_Film', 'M_ReelFilm', 'M_ReelWhite', 'M_Letter')
# 这些材质的物件要带透射比顶点色
FILM_MATERIALS = ('M_Film', 'M_ReelFilm')
COLOR_ATTR = 'cst_color0'

# 盒子外形（Godot 坐标）的检查值和容差
BOX_MIN = (-2.5, 0.0, -0.125)
BOX_MAX = (2.5, 10.0 / 3.0, 0.125)
BOX_TOLERANCE = 1e-3
# 每个物件导出后的面数下限（三角形数），低于它说明布尔或删面出了错。盖板的外壳约 8100，内腔的壳只有 67 个面
MIN_TRIANGLES = {'Cover': 7500, 'Block': 12, 'Screw_TR': 1000, 'Screw_BL': 1000, 'Reel_Big': 40000, 'Reel_Small': 40000, 'Label': 12, 'Lettering': 8000, 'Slider': 8}
# 盒内要有的件数（卷盘两个 + 细圆线四个 + 薄膜、折纸、细线十一个）
EXPECTED_INTERNALS = 17


def fail(message):
    print('导出失败：' + message)
    sys.exit(1)


def faces_of_shell(start, seen):
    stack = [start]
    seen.add(start.index)
    shell = []
    while stack:
        face = stack.pop()
        shell.append(face)
        for edge in face.edges:
            for other in edge.link_faces:
                if other.index not in seen:
                    seen.add(other.index)
                    stack.append(other)
    return shell


def outer_cover_mesh(cover):
    # 应用修改器，再删掉带 cst_ceil 的壳（内腔）
    depsgraph = bpy.context.evaluated_depsgraph_get()
    mesh = bpy.data.meshes.new_from_object(cover.evaluated_get(depsgraph))
    bm = bmesh.new()
    bm.from_mesh(mesh)
    bm.faces.ensure_lookup_table()
    ceil_layer = bm.faces.layers.float.get('cst_ceil')
    if ceil_layer is None:
        fail('盖板没有面属性 cst_ceil')
    seen = set()
    shells = [faces_of_shell(face, seen) for face in bm.faces if face.index not in seen]
    cavity = [shell for shell in shells if any(face[ceil_layer] > 0.5 for face in shell)]
    if len(shells) != 2 or len(cavity) != 1:
        fail('盖板应该正好是外壳和内腔两个壳，实际 %d 个，其中带 cst_ceil 的 %d 个' % (len(shells), len(cavity)))
    bmesh.ops.delete(bm, geom=cavity[0], context='FACES')
    print('盖板删掉内腔 %d 个面，外壳留下 %d 个面' % (len(cavity[0]), len(bm.faces)))
    bm.to_mesh(mesh)
    bm.free()
    return mesh


def new_color_attr(mesh):
    attr = mesh.attributes.new(COLOR_ATTR, 'FLOAT_COLOR', 'CORNER')
    mesh.color_attributes.active_color = attr
    mesh.color_attributes.render_color_index = list(mesh.color_attributes).index(attr)
    return attr


def in_tick(center):
    x_pc = (center.x + BOX_HALF_WIDTH_UNITS) * PC_PER_UNIT
    y_pc = BOX_HEIGHT_PC - center.z * PC_PER_UNIT
    return any(t['x0'] <= x_pc <= t['x1'] and t['y0'] <= y_pc <= t['y1'] for t in TICKS)


def bake_cover(mesh):
    names = ('cst_line', 'cst_dark', 'cst_edge')
    layers = []
    for name in names:
        layer = mesh.attributes.get(name)
        if layer is None:
            fail('盖板没有面属性 %s' % name)
        layers.append([d.value for d in layer.data])
    attr = new_color_attr(mesh)
    ticks_marked = 0
    for poly in mesh.polygons:
        dark = layers[1][poly.index]
        if dark > 0.5 and in_tick(poly.center):
            dark = TICK_DARK_WEIGHT
            ticks_marked += 1
        rgb = (layers[0][poly.index], dark, layers[2][poly.index], 1.0)
        for li in poly.loop_indices:
            attr.data[li].color = rgb
    for name, index in zip(names, range(3)):
        print('  COLOR_0.%s = %s：%d 个面' % ('rgb'[index], name, sum(1 for v in layers[index] if v > 0.5)))
    if ticks_marked == 0:
        fail('盖板上没找到小刻痕（cassette_layout.TICKS）')
    print('  小刻痕压低权重：%d 个面' % ticks_marked)


def bake_unmarked(mesh):
    # 盖板以外用树脂的件（滑块）：三个标记都是 0。没有顶点色时 Godot 的 COLOR 是白的，会被当成端面
    attr = new_color_attr(mesh)
    for d in attr.data:
        d.color = (0.0, 0.0, 0.0, 1.0)


def bake_reel(mesh):
    source = mesh.attributes.get('cst_T')
    if source is None:
        fail('卷盘 %s 没有 cst_T' % mesh.name)
    values = [tuple(d.color) for d in source.data]
    attr = new_color_attr(mesh)
    for i, c in enumerate(values):
        attr.data[i].color = (c[0] * c[0], c[1] * c[1], c[2] * c[2], 1.0)


def bake_film(obj):
    # Object.color 存的是每个面的透射比（开方），build_cassette.py 的 film()
    c = obj.color
    attr = new_color_attr(obj.data)
    t = (c[0] * c[0], c[1] * c[1], c[2] * c[2], 1.0)
    for d in attr.data:
        d.color = t


def simplify_materials():
    for name in SIMPLE_MATERIALS:
        mat = bpy.data.materials.get(name)
        if mat is None:
            fail('找不到材质 %s' % name)
        mat.use_nodes = True
        nt = mat.node_tree
        nt.nodes.clear()
        out = nt.nodes.new('ShaderNodeOutputMaterial')
        principled = nt.nodes.new('ShaderNodeBsdfPrincipled')
        nt.links.new(principled.outputs[0], out.inputs['Surface'])
        if name == 'M_Label':
            if not os.path.exists(LABEL):
                fail('找不到标签贴图 %s' % LABEL)
            tex = nt.nodes.new('ShaderNodeTexImage')
            tex.image = bpy.data.images.load(LABEL, check_existing=True)
            nt.links.new(tex.outputs['Color'], principled.inputs['Base Color'])


def collect_objects():
    root = bpy.data.collections.get('Cassette')
    if root is None:
        fail('找不到集合 Cassette')
    objects = []
    for name in EXPORT_COLLECTIONS:
        coll = root.children.get(name)
        if coll is None:
            fail('找不到集合 %s' % name)
        objects.extend(coll.objects)
    return objects


def write_bake_uv(obj):
    # 这些部件原来没有 UV。先占一层全 0 的当 TEXCOORD_0，BakeUV 才是 TEXCOORD_1
    mesh = obj.data
    if len(mesh.uv_layers) == 0:
        mesh.uv_layers.new(name=bake_layout.UV_PLACEHOLDER, do_init=False)
    print('  %s 烘焙 UV：%s' % (obj.name, bake_layout.write_bake_uv(mesh, obj.name)))


def prepare(objects):
    for obj in objects:
        if obj.type != 'MESH':
            fail('%s 不是网格' % obj.name)
        material = obj.data.materials[0].name if obj.data.materials else ''
        if obj.name == 'Cover':
            obj.data = outer_cover_mesh(obj)
            obj.modifiers.clear()
            bake_cover(obj.data)
        elif material == 'M_Resin':
            bake_unmarked(obj.data)
        elif material == 'M_ReelFilm':
            bake_reel(obj.data)
        elif material == 'M_Film':
            bake_film(obj)
        elif obj.modifiers:
            fail('%s 带修改器，导出流程没有处理' % obj.name)
        if obj.name in bake_layout.PARTS:
            write_bake_uv(obj)


def export(objects):
    bpy.ops.object.select_all(action='DESELECT')
    for obj in objects:
        obj.hide_set(False)
        obj.select_set(True)
    bpy.context.view_layer.objects.active = objects[0]
    bpy.ops.export_scene.gltf(
        filepath=OUT,
        export_format='GLB',
        use_selection=True,
        export_yup=True,
        export_apply=False,
        export_normals=True,
        export_texcoords=True,
        export_tangents=False,
        export_materials='EXPORT',
        export_image_format='AUTO',
        export_vertex_color='ACTIVE',
        export_all_vertex_colors=False,
        export_attributes=False,
        export_animations=False,
        export_skins=False,
        export_morph=False,
        export_cameras=False,
        export_lights=False,
    )


def read_glb_json(path):
    with open(path, 'rb') as f:
        magic, _, _ = struct.unpack('<III', f.read(12))
        if magic != 0x46546C67:
            fail('%s 不是 GLB' % path)
        length, kind = struct.unpack('<II', f.read(8))
        return json.loads(f.read(length).decode('utf-8'))


def verify(objects):
    gltf = read_glb_json(OUT)
    accessors = gltf['accessors']
    materials = [m['name'] for m in gltf.get('materials', [])]
    for name in SIMPLE_MATERIALS:
        if name not in materials:
            fail('GLB 里没有材质 %s' % name)
    if not gltf.get('images'):
        fail('GLB 里没有嵌入标签贴图')
    meshes = {n['name']: gltf['meshes'][n['mesh']] for n in gltf['nodes'] if 'mesh' in n}
    wanted = {obj.name for obj in objects}
    if set(meshes) != wanted:
        fail('GLB 的物件和集合对不上：多 %s，少 %s' % (set(meshes) - wanted, wanted - set(meshes)))
    if sum(1 for obj in objects if obj.users_collection[0].name == 'CST_Internals') != EXPECTED_INTERNALS:
        fail('盒内件数不是 %d' % EXPECTED_INTERNALS)
    total = 0
    box_min = [1e9] * 3
    box_max = [-1e9] * 3
    for name, mesh in sorted(meshes.items()):
        triangles = 0
        colored = True
        for prim in mesh['primitives']:
            triangles += accessors[prim['indices']]['count'] // 3
            colored = colored and 'COLOR_0' in prim['attributes']
            position = accessors[prim['attributes']['POSITION']]
            if name == 'Cover':
                for i in range(3):
                    box_min[i] = min(box_min[i], position['min'][i])
                    box_max[i] = max(box_max[i], position['max'][i])
        total += triangles
        if triangles < MIN_TRIANGLES.get(name, 1):
            fail('%s 只有 %d 个三角形，下限 %d' % (name, triangles, MIN_TRIANGLES[name]))
        obj_material = bpy.data.objects[name].data.materials[0].name
        if (obj_material == 'M_Resin' or obj_material in FILM_MATERIALS) and not colored:
            fail('%s 没有导出 COLOR_0' % name)
        has_bake_uv = all('TEXCOORD_1' in prim['attributes'] for prim in mesh['primitives'])
        if name in bake_layout.PARTS and not has_bake_uv:
            fail('%s 没有导出 TEXCOORD_1（烘焙 UV）' % name)
        print('  %-28s %6d 三角形  %s %s' % (name, triangles, 'COLOR_0' if colored else '', 'TEXCOORD_1' if has_bake_uv else ''))
    for i in range(3):
        if abs(box_min[i] - BOX_MIN[i]) > BOX_TOLERANCE or abs(box_max[i] - BOX_MAX[i]) > BOX_TOLERANCE:
            fail('盖板包围盒不对：%s → %s，应为 %s → %s' % (box_min, box_max, BOX_MIN, BOX_MAX))
    print('合计 %d 三角形，盖板包围盒 %s → %s' % (total, [round(v, 4) for v in box_min], [round(v, 4) for v in box_max]))
    print('已导出：' + OUT)


try:
    objects = collect_objects()
    prepare(objects)
    simplify_materials()
    export(objects)
    verify(objects)
except SystemExit:
    raise
except Exception:
    traceback.print_exc()
    sys.exit(1)
