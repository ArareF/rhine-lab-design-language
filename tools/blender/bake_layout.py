# 烘焙贴图的 UV 规则：烘焙（bake_shot.py）和导出（export_glb.py）调同一个函数，保证 Godot 查到的和烘的是同一个位置。
# 方案和记录见 docs/lab-notes/cassette-bake.md。
#
# 必须在应用 Bevel 之后的网格上算（Bevel 新面的 UV 插值会跨块）。每个面只属于一块，块里是沿这块法线的平面投影：
# 盖板的面归到离它最近的外平面，所以槽壁、接缝这些朝向"不对"的小面留在它们所在的那一面上，不会投到别的块里盖住真正的面。
# 这个机位看不到的（背面、底面、远端面、内腔）都指到 tile 里没用的一个点，退化成零面积，不占空间，也不烘。
# Bevel 只有 1.5 PC 宽（屏幕上不到半个像素），比 texel 还窄，直接烘的话 texel 中心时而落在倒角上、时而落在平面上，边缘是一串虚线。
# 所以块的范围从平面算起，倒角的点夹到块边上，退化成线，显示紧挨着的平面的颜色。
#
# 坐标：Blender 局部 (x, y, z)；PC 坐标 X = (x + 2.5)·600、Y = 2000 − z·600、H = 75 − y·600（H 是距盒背的高度）。
# UV 是 tile 里的比例，图集按序号再偏移。贴图的上下约定：texel 坐标左上为原点，Blender 的 v = 1 − ty / TILE_H。
# glTF 的 v 正好翻回来，所以 Godot 里 UV2 就是 (tx, ty) / TILE。同一套 UV 可以烘到任意分辨率的 tile（抽出盒就是放大的）。
import bmesh

UV_NAME = 'BakeUV'
# 没有其他 UV 的物件导出时要先占一层，这样 BakeUV 才是 glTF 的 TEXCOORD_1（Godot 的 UV2）
UV_PLACEHOLDER = 'UVMap'
PARTS = ('Cover', 'Block', 'Screw_TR', 'Screw_BL')

PC_PER_UNIT = 600.0
BOX_X = 3000.0
BOX_Y = 2000.0
BOX_H = 150.0
# Cover 的 Bevel 修改器的宽度（0.0025 单位）
BEVEL_PC = 1.5
# 外轮廓四个角的圆角半径（cassette_layout 的外形，实测 Cover 的近端面平面从 y=12 开始）
CORNER_PC = 12.0

# 基准 tile 的大小（texel）。块之间留 PAD_TEXELS，拼图集时从块边往外扩（bake_shot.py），防止双线性和 mip 串色
TILE_W = 256
TILE_H = 256
PAD_TEXELS = 3


class Chart:
    # (x0, y0, w, h)：块在 tile 里的位置和大小（texel）。u_range、v_range：对应的 PC 范围，块的边界和 texel 边界对齐
    def __init__(self, x0, y0, w, h, u_range, v_range):
        self.x0, self.y0, self.w, self.h = x0, y0, w, h
        self.u_range, self.v_range = u_range, v_range

    def uv(self, a, b):
        # 夹到块的范围内：倒角上的点落在块边上
        a = min(max(a, self.u_range[0]), self.u_range[1])
        b = min(max(b, self.v_range[0]), self.v_range[1])
        tx = self.x0 + self.w * (a - self.u_range[0]) / (self.u_range[1] - self.u_range[0])
        ty = self.y0 + self.h * (b - self.v_range[0]) / (self.v_range[1] - self.v_range[0])
        return tx / TILE_W, 1.0 - ty / TILE_H


def _flat(size):
    # 去掉两头的倒角后的平面范围
    return BEVEL_PC, size - BEVEL_PC


# 密度（PC/texel，基准 tile）：正面 12；顶面 x 12、h 6；近端面 y 8、h 6；方块约 6；螺丝约 4
CHARTS = {
    'front': Chart(3, 3, 250, 167, _flat(BOX_X), _flat(BOX_Y)),
    'top': Chart(3, 173, 250, 25, _flat(BOX_X), _flat(BOX_H)),
    'near': Chart(3, 201, 250, 25, _flat(BOX_Y), _flat(BOX_H)),
    'block_front': Chart(3, 229, 25, 20, (127.0, 277.5), (0.0, 117.5)),
    'block_top': Chart(31, 229, 25, 9, (127.0, 277.5), (93.0, 145.0)),
    'screw_tr': Chart(82, 229, 20, 20, (2887.0, 2969.0), (51.0, 133.0)),
    'screw_bl': Chart(105, 229, 20, 20, (39.0, 121.0), (1887.0, 1969.0)),
}
# 没用的角：tile 右下
UNUSED_UV = (1.0 - 1.5 / TILE_W, 1.5 / TILE_H)
# 螺丝朝背面的面（头下面、螺杆）投到正面会盖住头顶，法线和正面的点积低于它就不要
SCREW_FRONT_MIN = -0.2


def pc_of(co):
    return (co[0] + 2.5) * PC_PER_UNIT, BOX_Y - co[2] * PC_PER_UNIT, 75.0 - co[1] * PC_PER_UNIT


def _cover_chart(center, normal):
    # 离哪个外平面最近就算哪一面。面法线只用来分平手（倒角上的面到两个平面距离差不多）
    x, y, h = pc_of(center)
    planes = (
        (BOX_H - h, -normal[1], 'front'),
        (y, normal[2], 'top'),
        (x, -normal[0], 'near'),
        (BOX_X - x, normal[0], None),
        (h, normal[1], None),
        (BOX_Y - y, -normal[2], None),
    )
    return min(planes, key=lambda p: (round(p[0], 3), -p[1]))[2]


def _cover_uv(chart, co):
    x, y, h = pc_of(co)
    if chart == 'front':
        return CHARTS['front'].uv(x, y)
    if chart == 'top':
        return CHARTS['top'].uv(x, h)
    return CHARTS['near'].uv(y, h)


def _block_chart(normal):
    # 方块是六个平面。侧面朝 +X、背面、底面这个机位看不到。
    # 朝 −X 的侧面藏在盖板里，只有安装槽倒角的缝里露一点。离线渲染里盖板是透的，看不出来；实时盖板不透，它又暗，读成一串暗点。
    # 所以它也归到顶面（投影后退化成顶面块的边），不单独烘
    if normal[1] < -0.5:
        return 'block_front'
    if normal[2] > 0.5 or normal[0] < -0.5:
        return 'block_top'
    return None


def _block_uv(chart, co):
    x, y, h = pc_of(co)
    if chart == 'block_front':
        return CHARTS[chart].uv(x, y)
    return CHARTS[chart].uv(x, h)


def _cavity_faces(mesh):
    # 内腔是独立的壳（带 cst_ceil）。导出时已经删掉，这里就是空集
    ceil = mesh.attributes.get('cst_ceil')
    if ceil is None:
        return set()
    bm = bmesh.new()
    bm.from_mesh(mesh)
    bm.faces.ensure_lookup_table()
    values = [d.value for d in ceil.data]
    seen, cavity = set(), set()
    for start in bm.faces:
        if start.index in seen:
            continue
        stack, shell = [start], []
        seen.add(start.index)
        while stack:
            face = stack.pop()
            shell.append(face.index)
            for edge in face.edges:
                for other in edge.link_faces:
                    if other.index not in seen:
                        seen.add(other.index)
                        stack.append(other)
        if any(values[i] > 0.5 for i in shell):
            cavity.update(shell)
    bm.free()
    return cavity


def write_bake_uv(mesh, part):
    # mesh 是应用过修改器的网格。写 UV 层 BakeUV 并设为活动，返回每块的面数（检查用）
    if part not in PARTS:
        raise ValueError('不是阵列单元的部件：%s' % part)
    layer = mesh.uv_layers.get(UV_NAME) or mesh.uv_layers.new(name=UV_NAME)
    mesh.uv_layers.active = layer
    # 取 data 之后再读别的属性可能失效，先把坐标存下来
    positions = [v.co.copy() for v in mesh.vertices]
    cavity = _cavity_faces(mesh) if part == 'Cover' else set()
    counts = {}
    for poly in mesh.polygons:
        if poly.index in cavity:
            chart = None
        elif part == 'Cover':
            chart = _cover_chart(poly.center, poly.normal)
        elif part == 'Block':
            chart = _block_chart(poly.normal)
        else:
            chart = ('screw_tr' if part == 'Screw_TR' else 'screw_bl') if -poly.normal[1] > SCREW_FRONT_MIN else None
        counts[chart] = counts.get(chart, 0) + 1
        for li in poly.loop_indices:
            co = positions[mesh.loops[li].vertex_index]
            if chart is None:
                layer.uv[li].vector = UNUSED_UV
            elif part == 'Cover':
                layer.uv[li].vector = _cover_uv(chart, co)
            elif part == 'Block':
                layer.uv[li].vector = _block_uv(chart, co)
            else:
                x, y, _ = pc_of(co)
                layer.uv[li].vector = CHARTS[chart].uv(x, y)
    return counts
