# 在当前 Blender 场景里按 cassette_layout.py 建专辑盒。幂等：只清理 Cassette 集合后重建。
# 运行：exec(compile(open(path, encoding='utf-8').read(), path, 'exec'), {'__file__': path, '__name__': '__main__'})
# 坐标约定：盒宽 5 个 Blender 单位，x 居中，z 从盒底向上，正面朝 -Y，厚度沿 y 居中。
import bpy, bmesh, json, math, os, sys, importlib
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import cassette_layout as L
import cassette_materials as CM
importlib.reload(L)
importlib.reload(CM)

S = 5.0 / L.W          # PC → Blender 单位
T = L.T
yt = L.yt


def yr(y_true):        # 真实 y → 校正读数
    return y_true * 1995.0 / 2000.0 + 5.0


def P3(x, y_rect, h):
    return Vector(((x - L.W * 0.5) * S, (T * 0.5 - h) * S, (L.H - yt(y_rect)) * S))


def arc_pts(c, r, a0, a1, n=32):
    return [(c[0] + r * math.cos(math.radians(a0 + (a1 - a0) * i / n)),
             c[1] - r * math.sin(math.radians(a0 + (a1 - a0) * i / n))) for i in range(n + 1)]


def expand(path):
    out = []
    for p in path:
        if p[0] == 'arc':
            _, cx, cy, r, a0, a1 = p
            out += arc_pts((cx, cy), r, a0, a1, 12)
        else:
            out.append((float(p[0]), float(p[1])))
    return out


def smooth_path(pts, sub=8, closed=False):
    # Catmull-Rom 插值
    out = []
    n = len(pts)
    rng = range(n) if closed else range(n - 1)
    for i in rng:
        p0 = pts[(i - 1) % n] if (closed or i > 0) else pts[i]
        p1 = pts[i]
        p2 = pts[(i + 1) % n]
        p3 = pts[(i + 2) % n] if (closed or i + 2 < n) else pts[(i + 1) % n]
        for k in range(sub):
            t = k / sub
            def f(a, b, c, d):
                return 0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3)
            out.append((f(p0[0], p1[0], p2[0], p3[0]), f(p0[1], p1[1], p2[1], p3[1])))
    if not closed:
        out.append(tuple(pts[-1]))
    return out


# ---------- 集合 ----------
ROOT_NAME = 'Cassette'
SUBS = ['CST_Body', 'CST_Details', 'CST_Internals', 'CST_IP', 'CST_Cutters', 'CST_CuttersLine', 'CST_CuttersDark']


def wipe_collection(c):
    for ch in list(c.children):
        wipe_collection(ch)
        bpy.data.collections.remove(ch)
    for o in list(c.objects):
        m = o.data
        bpy.data.objects.remove(o)
        if isinstance(m, bpy.types.Mesh) and m.users == 0:
            bpy.data.meshes.remove(m)


def get_root():
    root = bpy.data.collections.get(ROOT_NAME)
    if root is None:
        root = bpy.data.collections.new(ROOT_NAME)
    box = bpy.data.scenes['Box']
    if root.name not in box.collection.children:
        box.collection.children.link(root)
    wipe_collection(root)
    return root


root = get_root()
COL = {}
for n in SUBS:
    c = bpy.data.collections.new(n)
    root.children.link(c)
    COL[n] = c


# ---------- 材质 ----------
MAT = CM.build_all()
# 布尔时给刻线面打记号用的临时材质，切完就转成面属性 cst_line
TMP_LINE = bpy.data.materials.get('CST_TmpLine') or bpy.data.materials.new('CST_TmpLine')
TMP_DARK = bpy.data.materials.get('CST_TmpDark') or bpy.data.materials.new('CST_TmpDark')


# ---------- 网格工具 ----------
def mesh_object(name, bm, coll, mat=None, smooth=False):
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    if mat is not None:
        me.materials.append(mat)
    if smooth:
        me.shade_smooth()
    o = bpy.data.objects.new(name, me)
    coll.objects.link(o)
    return o


def add_prism(bm, pts, h0, h1, true_y=False):
    conv = (lambda x, y: (x, y)) if not true_y else (lambda x, y: (x, yr(y)))
    n = len(pts)
    a = [bm.verts.new(P3(*conv(*p), h0)) for p in pts]
    b = [bm.verts.new(P3(*conv(*p), h1)) for p in pts]
    bm.faces.new(a[::-1])
    bm.faces.new(b)
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((a[i], a[j], b[j], b[i]))


def prism(name, pts, h0, h1, coll, mat=None, true_y=False):
    bm = bmesh.new()
    add_prism(bm, pts, h0, h1, true_y)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return mesh_object(name, bm, coll, mat)


def rounded_rect(x0, y0, x1, y1, r, n=8):
    # 屏幕顺时针：右上 → 右下 → 左下 → 左上
    pts = []
    corners = [((x1 - r, y0 + r), 90, 0), ((x1 - r, y1 - r), 0, -90), ((x0 + r, y1 - r), -90, -180), ((x0 + r, y0 + r), 180, 90)]
    for c, a0, a1 in corners:
        pts += arc_pts(c, r, a0, a1, n)
    return pts


def add_ribbon(bm, path, w_top, w_bot, depth, closed=False, h_surface=None, lift=3.0):
    # 沿折线的 V 形槽切割体：上段竖直露出盒面，下段收窄到 w_bot。偏移在真实坐标里算，转角用斜接
    h_surface = T if h_surface is None else h_surface
    pts = [Vector((p[0], yt(p[1]))) for p in path]
    cleaned = [pts[0]]
    for p in pts[1:]:
        if (p - cleaned[-1]).length > 0.01:
            cleaned.append(p)
    pts = cleaned
    if closed and (pts[0] - pts[-1]).length < 0.01:
        pts = pts[:-1]
    n = len(pts)

    def off(i, w):
        p = pts[i]
        if closed:
            d0 = (p - pts[(i - 1) % n]).normalized()
            d1 = (pts[(i + 1) % n] - p).normalized()
        else:
            d0 = (p - pts[i - 1]).normalized() if i > 0 else (pts[1] - p).normalized()
            d1 = (pts[i + 1] - p).normalized() if i < n - 1 else (p - pts[i - 1]).normalized()
        n0 = Vector((-d0.y, d0.x))
        n1 = Vector((-d1.y, d1.x))
        m = n0 + n1
        if m.length < 1e-4:
            m = n1
        m.normalize()
        k = 1.0 / max(m.dot(n1), 0.45)
        return p + m * k * w * 0.5, p - m * k * w * 0.5

    def to3(v, h):
        return Vector(((v.x - L.W * 0.5) * S, (T * 0.5 - h) * S, (L.H - v.y) * S))

    rows = []
    for i in range(n):
        lt, rt = off(i, w_top)
        lb, rb = off(i, w_bot)
        rows.append((bm.verts.new(to3(lt, h_surface + lift)), bm.verts.new(to3(rt, h_surface + lift)),
                     bm.verts.new(to3(lt, h_surface)), bm.verts.new(to3(rt, h_surface)),
                     bm.verts.new(to3(lb, h_surface - depth)), bm.verts.new(to3(rb, h_surface - depth))))
    seg = range(n) if closed else range(n - 1)
    for i in seg:
        a = rows[i]
        b = rows[(i + 1) % n]
        bm.faces.new((a[0], a[1], b[1], b[0]))     # 顶
        bm.faces.new((a[4], b[4], b[5], a[5]))     # 底
        bm.faces.new((a[0], b[0], b[2], a[2]))     # 左上
        bm.faces.new((a[2], b[2], b[4], a[4]))     # 左下
        bm.faces.new((a[1], a[3], b[3], b[1]))     # 右上
        bm.faces.new((a[3], a[5], b[5], b[3]))     # 右下
    if not closed:
        for r, flip in ((rows[0], False), (rows[-1], True)):
            ring = [r[0], r[2], r[4], r[5], r[3], r[1]]
            bm.faces.new(ring[::-1] if flip else ring)


CUT = COL['CST_Cutters']
CUT_LINE = COL['CST_CuttersLine']
CUT_DARK = COL['CST_CuttersDark']


def cutter_ribbon(name, path, w_top, w_bot, depth, closed=False):
    bm = bmesh.new()
    add_ribbon(bm, path, w_top, w_bot, depth, closed)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return mesh_object('CUT_' + name, bm, CUT_LINE, TMP_LINE)


def cutter_prism(name, pts, h0, h1):
    return prism('CUT_' + name, pts, h0, h1, CUT)


def loft(name, rings, coll, mat, n=256, closed=True, smooth=True):
    bm = bmesh.new()
    rows = []
    for cx, cy, r, h in rings:
        rows.append([bm.verts.new(P3(cx + r * math.cos(2 * math.pi * i / n), cy - r * math.sin(2 * math.pi * i / n), h)) for i in range(n)])
    cnt = len(rows)
    for k in range(cnt if closed else cnt - 1):
        a = rows[k]
        b = rows[(k + 1) % cnt]
        for i in range(n):
            j = (i + 1) % n
            bm.faces.new((a[i], a[j], b[j], b[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return mesh_object(name, bm, coll, mat, smooth=smooth)


def sector(name, c, r0, r1, a0, a1, h0, h1, coll, mat, n=96):
    outer = arc_pts(c, r1, a0, a1, n)
    inner = arc_pts(c, r0, a1, a0, n)
    return prism(name, outer + inner, h0, h1, coll, mat)


def annulus(name, c, r0, r1, h0, h1, coll, mat, n=192):
    return loft(name, [(c[0], c[1], r1, h0), (c[0], c[1], r1, h1), (c[0], c[1], r0, h1), (c[0], c[1], r0, h0)], coll, mat, n=n)


def strip(name, path, w, h, coll, mat, thickness=0.6, closed=False):
    # 贴在 h 高度的细线：矩形截面的带
    bm = bmesh.new()
    add_ribbon(bm, path, w, w, thickness, closed, h_surface=h, lift=thickness)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return mesh_object(name, bm, coll, mat)


# ---------- 盒体 ----------
outline = rounded_rect(0, 0, L.W, L.H, 12.0)
# 背壳和盖板在原片里是两层，但光学上是贴合的：次表面的光要能穿过接缝，否则背壳那半层独自发亮，盒子显厚。
# 所以合成一个网格，接缝做成一圈浅槽
cover = prism('Cover', outline, 0.0, T, COL['CST_Body'], MAT['resin'], true_y=True)

# 切割体：盖板内腔（内面板范围，盖板前片厚 22）
FRONT_PLATE = 22.0
CAVITY_H1 = T - FRONT_PLATE
cutter_prism('cavity', L.CAVITY_OUTLINE, L.CAVITY_FLOOR, CAVITY_H1)
# 接缝槽
SEAM_W, SEAM_D = 1.5, 8.0
bm = bmesh.new()
ring_out = rounded_rect(-3.0, -3.0, L.W + 3.0, L.H + 3.0, 15.0)
ring_in = rounded_rect(SEAM_D, SEAM_D, L.W - SEAM_D, L.H - SEAM_D, 4.0)
rows = []
for pts_, h_ in ((ring_out, L.SEAM_H - SEAM_W * 0.5), (ring_in, L.SEAM_H - SEAM_W * 0.5), (ring_in, L.SEAM_H + SEAM_W * 0.5), (ring_out, L.SEAM_H + SEAM_W * 0.5)):
    rows.append([bm.verts.new(P3(x_, yr(y_), h_)) for x_, y_ in pts_])
for a_, b_ in zip(rows, rows[1:] + rows[:1]):
    n_ = len(a_)
    for i in range(n_):
        j = (i + 1) % n_
        bm.faces.new((a_[i], a_[j], b_[j], b_[i]))
bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
mesh_object('CUT_seam', bm, CUT)

# 主折线、内面板两圈
GW, GB, GD = 9.0, 1.0, 1.4
cutter_ribbon('path_a', L.PATH_A, GW, GB, GD)
cutter_ribbon('panel_outer', L.PANEL_OUTER, GW, GB, GD, closed=True)
cutter_ribbon('panel_inner', L.PANEL_INNER, 2.0, 0.6, 0.5, closed=True)
cutter_ribbon('pill_slot', expand(L.PILL_SLOT), GW, GB, GD)
k = L.BLOCK_KEY
cutter_ribbon('block_key', [(k['x0'] - 6, k['cy'] - k['r'])] + arc_pts((k['cx'], k['cy']), k['r'], 90, -90, 16) + [(k['x0'] - 6, k['cy'] + k['r'])], GW, GB, GD)

# 外沿带：距边 8–23，经过螺丝座时断开，右下被滑块打断
ri = (L.RIM_INSET_OUTER + L.RIM_INSET_INNER) * 0.5
RW, RB, RD = L.RIM_INSET_INNER - L.RIM_INSET_OUTER, 5.0, 2.5
tr = L.SCREWS[0]
bl = L.SCREWS[1]
top = yr(ri)
bottom = yr(L.H - ri)
left = ri
right = L.W - ri
cutter_ribbon('rim_a', [(2893, top), (left, top), (left, yr(1878))], RW, RB, RD)
cutter_ribbon('rim_b', [(right, yr(128)), (right, bottom), (2626, bottom)], RW, RB, RD)
cutter_ribbon('rim_c', [(2306, bottom), (150, bottom)], RW, RB, RD)
# 螺丝座弧线
cutter_ribbon('collar_tr', arc_pts(tr['collar'], tr['collar_r'], 106.8, 324, 48), GW, GB, GD)
cutter_ribbon('collar_bl', arc_pts(bl['collar'], bl['collar_r'], 156, -66, 48), GW, GB, GD)
# 螺丝沉孔
for s in L.SCREWS:
    cutter_prism('pocket_' + s['name'], arc_pts(s['screw'], s['screw_r'] + 2.0, 0, 360, 64)[:-1], T - 12, T + 5)

# 右下同心圆凸台
B = L.BOSS
for i, (r, a0, a1) in enumerate(B['arcs']):
    cutter_ribbon('boss_arc%d' % i, arc_pts(B['c'], r, a0, a1, 64), 8.0, 2.0, 2.0)
for i, r in enumerate(B['rings']):
    cutter_ribbon('boss_ring%d' % i, arc_pts(B['c'], r, 0, 360, 64)[:-1], 7.0 if r > 20 else 5.0, 2.0, 2.0, closed=True)
cutter_prism('boss_dot', arc_pts(B['c'], B['dot'], 0, 360, 24)[:-1], T - 3, T + 5)

# 斜线阴影条：11 道带深色壁的窄槽。正面看是细线（只看到槽底），斜着看能看到槽壁，读成粗斜条（31s）
HATCH_W, HATCH_D = 6.0, 17.0
h = L.HATCH
bm = bmesh.new()
for i in range(h['n']):
    tx = h['top_x0'] + i * h['pitch']
    bx = h['bot_x0'] + i * h['pitch']
    add_ribbon(bm, [(bx, h['bot_y']), (tx, h['top_y']), (tx + h['bar_len'], h['top_y'])], HATCH_W, HATCH_W, HATCH_D)
    add_prism(bm, arc_pts((bx + 22.0, h['dot_y']), 3.0, 0, 360, 10)[:-1], T - 6, T + 5)
bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
mesh_object('CUT_hatch', bm, CUT_DARK, TMP_DARK)

# 底沿滑块：浅凹
cutter_prism('slider', L.SLIDER, T - 5, T + 5)

# 方块、小竖标的安装孔
b = L.BLOCK
m = 0.4
cutter_prism('block_pocket', [(b['x0'] - m, -20), (b['x1'] + m, -20), (b['x1'] + m, b['y1'] + m), (b['x0'] - m, b['y1'] + m)], L.BLOCK_BASE_H - m, T + 5)
for i, t in enumerate(L.TICKS):
    mesh_prism = prism('CUT_tick%d' % i, [(t['x0'], t['y0']), (t['x1'], t['y0']), (t['x1'], t['y1']), (t['x0'], t['y1'])], T - 8, T + 5, CUT_DARK, TMP_DARK)

# 布尔：先切内腔和各种孔，再切刻线（槽面带 M_GrooveLine），得到静态网格
def apply_boolean(obj, coll, transfer):
    mod = obj.modifiers.new('cut', 'BOOLEAN')
    mod.operation = 'DIFFERENCE'
    mod.operand_type = 'COLLECTION'
    mod.collection = coll
    mod.solver = 'EXACT'
    mod.material_mode = 'TRANSFER' if transfer else 'INDEX'
    dg = bpy.context.evaluated_depsgraph_get()
    dg.update()
    new_me = bpy.data.meshes.new_from_object(obj.evaluated_get(dg))
    old = obj.data
    obj.data = new_me
    obj.modifiers.remove(mod)
    bpy.data.meshes.remove(old)
    new_me.name = obj.name


apply_boolean(cover, CUT, False)
apply_boolean(cover, CUT_LINE, True)
apply_boolean(cover, CUT_DARK, True)
# 把记号转成面属性，盖板只留一个材质：一个网格两个带体积的材质时，光线穿出后体积栈对不上
cm_ = cover.data
idx_line = [i for i, m_ in enumerate(cm_.materials) if m_ is not None and m_.name == 'CST_TmpLine']
idx_dark = [i for i, m_ in enumerate(cm_.materials) if m_ is not None and m_.name == 'CST_TmpDark']
line_flags = [1.0 if poly.material_index in idx_line else 0.0 for poly in cm_.polygons]
dark_flags = [1.0 if poly.material_index in idx_dark else 0.0 for poly in cm_.polygons]
for nm_, fl_vals in (('cst_line', line_flags), ('cst_dark', dark_flags)):
    attr = cm_.attributes.get(nm_) or cm_.attributes.new(nm_, 'FLOAT', 'FACE')
    attr.data.foreach_set('value', fl_vals)
cm_.materials.clear()
cm_.materials.append(MAT['resin'])
for poly in cm_.polygons:
    poly.material_index = 0
# 内腔的壁：磨砂态法线回到盒面，否则折射把内面板的轮廓画出来（原片磨砂时看不到）
hc0, hc1 = L.CAVITY_FLOOR + 0.5, CAVITY_H1 - 0.5
flat_flags = []
for poly in cm_.polygons:
    c_ = poly.center
    h_c = T * 0.5 - c_.y / S
    x_c = c_.x / S + L.W * 0.5
    y_c = L.H - c_.z / S
    inside = 20.0 < x_c < L.W - 20.0 and 20.0 < y_c < L.H - 20.0
    flat_flags.append(1.0 if inside and abs(poly.normal.y) < 0.3 and hc0 < h_c < hc1 else 0.0)
attr = cm_.attributes.get('cst_flat') or cm_.attributes.new('cst_flat', 'FLOAT', 'FACE')
attr.data.foreach_set('value', flat_flags)
# 内腔的底和顶：只给 Material Preview 用，磨砂态这些面在预览里透明
ceil_flags = []
for poly in cm_.polygons:
    h_c = T * 0.5 - poly.center.y / S
    ceil_flags.append(1.0 if abs(poly.normal.y) > 0.7 and (abs(h_c - L.CAVITY_FLOOR) < 0.5 or abs(h_c - CAVITY_H1) < 0.5) else 0.0)
attr = cm_.attributes.get('cst_ceil') or cm_.attributes.new('cst_ceil', 'FLOAT', 'FACE')
attr.data.foreach_set('value', ceil_flags)
# 左右端面：磨砂态多一层散射，见 cassette_materials.RESIN。顶面、底面不算，原片阵列里顶面和板面一样暖暗（26s L170–190），端面亮得多（L230）
edge_flags = []
for poly in cm_.polygons:
    c_ = poly.center
    x_c = c_.x / S + L.W * 0.5
    y_c = L.H - c_.z / S
    edge_flags.append(1.0 if (x_c < 12.0 or x_c > L.W - 12.0) and abs(poly.normal.x) > 0.7 else 0.0)
attr = cm_.attributes.get('cst_edge') or cm_.attributes.new('cst_edge', 'FLOAT', 'FACE')
attr.data.foreach_set('value', edge_flags)
# 倒角只给外轮廓和内腔边：刻线唇边不倒，否则磨砂态留下一圈亮线
bm_ = bmesh.new()
bm_.from_mesh(cm_)
bw = bm_.edges.layers.float.get('bevel_weight_edge') or bm_.edges.layers.float.new('bevel_weight_edge')
fl_ = bm_.faces.layers.float.get('cst_line')
fd_ = bm_.faces.layers.float.get('cst_dark')
for e_ in bm_.edges:
    fs = e_.link_faces
    if len(fs) == 2 and all(f_[fl_] == 0.0 and f_[fd_] == 0.0 for f_ in fs) and e_.calc_face_angle(0.0) > math.radians(25):
        e_[bw] = 1.0
bm_.to_mesh(cm_)
bm_.free()
# 可调倒角
bev = cover.modifiers.new('Bevel', 'BEVEL')
bev.width = 1.5 * S
bev.segments = 2
bev.limit_method = 'WEIGHT'
bev.use_clamp_overlap = True

# ---------- 细节件 ----------
DET = COL['CST_Details']
prism('Slider', L.SLIDER, T - 4.8, T - 0.6, DET, MAT['resin'])
prism('Block', [(b['x0'], yr(0.0)), (b['x1'], yr(0.0)), (b['x1'], b['y1']), (b['x0'], b['y1'])], L.BLOCK_BASE_H, L.BLOCK_FRONT_H, DET, MAT['block'])

def build_screw(s):
    c = s['screw']
    r = s['screw_r']
    # 球冠头：高 12、半径 40，曲率决定反光暗斑的位置（正面看暗斑在中央，斜看偏向观察方向一侧）
    cap = 12.0
    Rs = (r * r + cap * cap) / (2.0 * cap)
    base_h = T - 10.0
    rings = [(c[0], c[1], r, T - 11.5), (c[0], c[1], r, base_h)]
    steps = 14
    for i in range(1, steps + 1):
        rr = r * (1.0 - i / steps)
        rr = max(rr, 0.4)
        z = math.sqrt(max(Rs * Rs - rr * rr, 0.0)) - (Rs - cap)
        rings.append((c[0], c[1], rr, base_h + z))
    o = loft('Screw_' + s['name'], rings, DET, MAT['screw'], n=64, closed=False, smooth=True)
    # 封口，保证布尔输入是封闭网格
    bm3 = bmesh.new()
    bm3.from_mesh(o.data)
    bmesh.ops.holes_fill(bm3, edges=[e for e in bm3.edges if e.is_boundary], sides=0)
    bmesh.ops.recalc_face_normals(bm3, faces=bm3.faces)
    bm3.to_mesh(o.data)
    bm3.free()
    # 十字槽：V 形截面（上宽下窄）。竖直槽壁正视时没有投影面积，十字显不出来，斜壁才能反光
    top_w, bot_w, arm, depth = 9.0, 2.0, 18.0, 4.0
    ang = math.radians(32)
    ca, sa = math.cos(ang), math.sin(ang)

    def plus(a_, b_):
        pts = [(a_, -b_), (a_, b_), (b_, b_), (b_, a_), (-b_, a_), (-b_, b_), (-a_, b_), (-a_, -b_), (-b_, -b_), (-b_, -a_), (b_, -a_), (b_, -b_)]
        return [(c[0] + dx * ca - dy * sa, c[1] + dx * sa + dy * ca) for dx, dy in pts]

    top_h = base_h + cap + 2.0
    bot_h = base_h + cap - depth
    me_bm = bmesh.new()
    upper = [me_bm.verts.new(P3(x, y, top_h)) for x, y in plus(arm + 2.0, top_w * 0.5 + 1.0)]
    lower = [me_bm.verts.new(P3(x, y, bot_h)) for x, y in plus(arm - 2.0, bot_w * 0.5)]
    me_bm.faces.new(upper)
    me_bm.faces.new(lower[::-1])
    for i in range(12):
        j = (i + 1) % 12
        me_bm.faces.new((upper[i], lower[i], lower[j], upper[j]))
    bmesh.ops.recalc_face_normals(me_bm, faces=me_bm.faces)
    cc = mesh_object('tmp_cross', me_bm, CUT, MAT['screw_slot'])
    mo = o.modifiers.new('cross', 'BOOLEAN')
    mo.operation = 'DIFFERENCE'
    mo.object = cc
    mo.solver = 'EXACT'
    mo.material_mode = 'TRANSFER'
    dg2 = bpy.context.evaluated_depsgraph_get()
    dg2.update()
    me2 = bpy.data.meshes.new_from_object(o.evaluated_get(dg2))
    if len(me2.vertices) == 0:
        print('警告：螺丝十字槽布尔失败，保留无槽版本')
        bpy.data.meshes.remove(me2)
        o.modifiers.remove(mo)
    else:
        old2 = o.data
        o.data = me2
        o.modifiers.remove(mo)
        bpy.data.meshes.remove(old2)
    me3 = o.data
    me3.shade_smooth()
    me3.set_sharp_from_angle(angle=math.radians(35))
    tmp = cc.data
    bpy.data.objects.remove(cc)
    bpy.data.meshes.remove(tmp)
    return o


for s in L.SCREWS:
    build_screw(s)

# ---------- 盒内 ----------
INT = COL['CST_Internals']
INT_SPAN = 48.0   # 内部件这一层的总高，以卷盘中面为中心


def lvl(a):  # a ∈[0,1]：0.5 是卷盘中面
    return L.REEL_H + (a - 0.5) * INT_SPAN


def film(ob, T):
    # 闭合薄环光线穿过两个面，每个面给开方后的透射比
    ob.color = (math.sqrt(T[0]), math.sqrt(T[1]), math.sqrt(T[2]), 1.0)
    return ob


def film_sector(name, c, r0, r1, a0, a1, h0, h1, T):
    n = max(8, int((a1 - a0) * 1.2))
    return film(sector(name, c, r0, r1, a0, a1, h0, h1, INT, MAT['film'], n=n), T)


def film_annulus(name, c, r0, r1, h0, h1, T):
    return film(annulus(name, c, r0, r1, h0, h1, INT, MAT['film']), T)


# 卷盘：扁平的闭合环，顶点色是实测透射比（开方后每个面乘一次），像 X 光片
REELS_T = json.load(open(os.path.join(HERE, '..', '..', 'assets', 'local', 'cassette', 'reels_T.json'), encoding='utf-8'))


def reel_ring(name, d, h0, h1):
    nr, na = d['nr'], d['na']
    c = d['c']
    rs = [d['r0'] + (d['r1'] - d['r0']) * i / (nr - 1) for i in range(nr)]
    bm = bmesh.new()
    rows = []
    for h in (h0, h1):
        rows.append([[bm.verts.new(P3(c[0] + r * math.cos(math.radians(j * 360.0 / na)), c[1] - r * math.sin(math.radians(j * 360.0 / na)), h)) for j in range(na)] for r in rs])
    bm.verts.index_update()
    for lay in rows:
        for i in range(nr - 1):
            for j in range(na):
                jn = (j + 1) % na
                bm.faces.new((lay[i][j], lay[i][jn], lay[i + 1][jn], lay[i + 1][j]))
    # 内外壁
    for i in (0, nr - 1):
        for j in range(na):
            jn = (j + 1) % na
            bm.faces.new((rows[0][i][j], rows[0][i][jn], rows[1][i][jn], rows[1][i][j]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    ca = bm.loops.layers.float_color.new('cst_T')
    Tm = d['T']
    for f in bm.faces:
        for lp in f.loops:
            pass
    # 顶点索引和网格排列一一对应：先下层后上层，按 r、a
    idx = {}
    for li, lay in enumerate(rows):
        for i in range(nr):
            for j in range(na):
                idx[lay[i][j]] = (i, j)
    for f in bm.faces:
        for lp in f.loops:
            i, j = idx[lp.vert]
            t = Tm[i][j]
            lp[ca] = (math.sqrt(t[0]), math.sqrt(t[1]), math.sqrt(t[2]), 1.0)
    ob = mesh_object(name, bm, INT, MAT['reel_film'])
    ob.data.shade_smooth()
    return ob


REEL_H0, REEL_H1 = L.REEL_H - L.REEL_THICK * 0.5, L.REEL_H + L.REEL_THICK * 0.5
reel_ring('Reel_Big', REELS_T['big'], REEL_H0, REEL_H1)
reel_ring('Reel_Small', REELS_T['small'], REEL_H0, REEL_H1)
# 细圆线（原片的白线）
R = L.REEL_BIG
for key in ('thin_inner', 'thin_outer'):
    c_ = R[key]
    strip('Reel_Big_Line_' + key, arc_pts(c_[:2], c_[2], 0, 360, 192)[:-1], 2.2, lvl(0.62), INT, MAT['reel_white'], thickness=0.3, closed=True)
Q = L.REEL_SMALL
for key in ('thin_inner', 'thin_outer'):
    c_ = Q[key]
    strip('Reel_Small_Line_' + key, arc_pts(c_[:2], c_[2], 0, 360, 192)[:-1], 2.2, lvl(0.62), INT, MAT['reel_white'], thickness=0.3, closed=True)

# 薄膜
TP = L.TAPE
film(strip('Tape_TopTangent', TP['top_tangent'], 2.4, lvl(0.70), INT, MAT['film'], thickness=0.3), L.THIN_LINE_T)
film(strip('Tape_BotTangent', smooth_path(TP['bot_tangent']), 2.4, lvl(0.70), INT, MAT['film'], thickness=0.3), L.THIN_LINE_T)
left_edge = smooth_path(TP['band_left'])
right_edge = smooth_path(TP['band_right'])
film(prism('Tape_Band', left_edge + right_edge[::-1], lvl(0.66), lvl(0.68), INT, MAT['film']), L.TAPE_T)
outer2 = smooth_path(TP['band2_outer'])
inner2 = smooth_path(TP['band_right'][2:])
film(prism('Tape_Band2', outer2 + inner2[::-1], lvl(0.62), lvl(0.64), INT, MAT['film']), L.TAPE_T)

# 折纸小件
for i, f in enumerate(L.FINS):
    film(prism('Fin%d_Wing' % i, f['wing'], lvl(0.40), lvl(0.62), INT, MAT['film']), L.FIN_T['wing'])
    film(prism('Fin%d_Plate' % i, f['plate'], lvl(0.20), lvl(0.40), INT, MAT['film']), L.FIN_T['plate'])

# 细矩形折线
film(strip('ThinLine', L.THIN_LINE, 2.6, L.CAVITY_FLOOR + 0.5, INT, MAT['film'], thickness=0.5), L.THIN_LINE_T)

# 内部件的版面坐标是投到盒面的读数，按 35s 相机的视线反投到各自的高度，35s 里的位置才不变
for o_ in INT.objects:
    for v_ in o_.data.vertices:
        x2_, y2_ = L.unproject_35(v_.co.x / S + L.W * 0.5, L.H - v_.co.z / S, T * 0.5 - v_.co.y / S)
        v_.co.x = (x2_ - L.W * 0.5) * S
        v_.co.z = (L.H - y2_) * S

# ---------- IP：标签、浮雕字 ----------
IP = COL['CST_IP']
a = L.LABEL
bm = bmesh.new()
add_prism(bm, [(a['x0'], a['y0']), (a['x1'], a['y0']), (a['x1'], a['y1']), (a['x0'], a['y1'])], T + 0.2, T + 2.0)
bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
uv = bm.loops.layers.uv.new('UVMap')
for f in bm.faces:
    for lp in f.loops:
        v = lp.vert.co
        # 按顶点位置算 UV（正面全图，侧面夹到边缘）
        x = v.x / S + L.W * 0.5
        y = L.H - v.z / S
        lp[uv].uv = ((x - a['x0']) / (a['x1'] - a['x0']), 1.0 - (y - yt(a['y0'])) / (yt(a['y1']) - yt(a['y0'])))
mesh_object('Label', bm, IP, MAT['label'])

# 浮雕字：逐字放到实测的框里。每个字两圈线（外轮廓 + 内轮廓），线是贴在盒面上的细管
mt = L.LETTERING
FONT_MAIN = 'C:/Windows/Fonts/bahnschrift.ttf'
FONT_I = 'C:/Windows/Fonts/verdanab.ttf'   # I 带衬线，和原片一致
OUTER_OFFSET, INNER_OFFSET, TUBE = 7.0, -0.5, 1.5
letter_bm = bmesh.new()
for ch, y0_, y1_, x0_, x1_ in mt['glyphs']:
    bounds = None
    for offset in (OUTER_OFFSET, INNER_OFFSET):
        tc = bpy.data.curves.new('Lettering_txt', 'FONT')
        tc.body = ch
        tc.font = bpy.data.fonts.load(FONT_I if ch == 'I' else FONT_MAIN, check_existing=True)
        tc.size = 100.0
        tc.fill_mode = 'NONE'
        tc.bevel_depth = TUBE
        tc.bevel_resolution = 1
        tc.offset = offset
        tx = bpy.data.objects.new('Lettering_tmp', tc)
        IP.objects.link(tx)
        dg3 = bpy.context.evaluated_depsgraph_get()
        dg3.update()
        lm_ = bpy.data.meshes.new_from_object(tx.evaluated_get(dg3))
        bpy.data.objects.remove(tx)
        bpy.data.curves.remove(tc)
        if bounds is None:
            xs = [v.co.x for v in lm_.vertices]
            ys = [v.co.y for v in lm_.vertices]
            bounds = (min(xs), max(xs), min(ys), max(ys))
        minx, maxx, miny, maxy = bounds
        zs = [v.co.z for v in lm_.vertices]
        minz, maxz = min(zs), max(zs)
        vmap = {}
        for v in lm_.vertices:
            u = (v.co.x - minx) / (maxx - minx)      # 沿文字方向 → 盒面 y 向下
            w = (v.co.y - miny) / (maxy - miny)      # 字高方向 → 盒面 x 向右（字顶朝右）
            d = (v.co.z - minz) / (maxz - minz)
            vmap[v.index] = letter_bm.verts.new(P3(x0_ + (x1_ - x0_) * w, y0_ + (y1_ - y0_) * u, T + 0.05 + mt['relief'] * d))
        for poly in lm_.polygons:
            letter_bm.faces.new([vmap[i_] for i_ in poly.vertices])
        bpy.data.meshes.remove(lm_)
bmesh.ops.recalc_face_normals(letter_bm, faces=letter_bm.faces)
lo = mesh_object('Lettering', letter_bm, IP, MAT['letter'])
lo.data.shade_smooth()

# 切割体用完就删，场景保持干净
for cc_ in (CUT, CUT_LINE, CUT_DARK):
    for o in list(cc_.objects):
        me = o.data
        bpy.data.objects.remove(o)
        bpy.data.meshes.remove(me)
    bpy.data.collections.remove(cc_)
bpy.data.materials.remove(TMP_LINE)
bpy.data.materials.remove(TMP_DARK)

print('built', {c.name: len(c.objects) for c in root.children})
