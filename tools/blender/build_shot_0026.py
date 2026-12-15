# 复建 00:26 镜头，只用于验证模型：场景 Shot_0026 = Cassette 集合（抽出盒，在原点）+ 阵列实例 + 机位 + 看不见的阵列底。
# 数据来自 shots/0026.json（PnP 反解）。要先建好 Cassette。
import bpy, json, os, sys, importlib
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import shot_common as SC
import cassette_layout as L
importlib.reload(SC)
S = SC.S

shot = json.load(open(os.path.join(HERE, 'shots', '0026.json'), encoding='utf-8'))
dP = shot['pulled']

# 阵列底：相机看不见，背景还是世界
FLOOR = dict(z=-3.2, half=60.0)
# 导光盒：k=0 这一列每排的那块盒子亮了，这是原片动画的高亮，不是环境光。抽出盒就是 r=1 这一块，单独一片（只亮下部，见 cassette_materials.GOLD）
GOLD_K = 0
GOLD_ROWS = (-1, 0, 2, 3)
# 发光面的范围（盒面 PC，h 距盒背）：整块盒子大小，贴着盒背
GOLD_SHEET = dict(x0=6.0, x1=2994.0, y0=4.0, y1=1996.0, h=2.0)
# 焦点放在抽出盒的标签到阵列中段那条带上。f/4 基本没有虚化：分格 DoG 比在阵列中段 1.0–1.4，f/0.6 时近排只有 0.2–0.3
FOCUS = dict(point=(1.2, 0.8, 1.4), fstop=4.0)
UNIT_PARTS = ('Cover', 'Block', 'Screw_TR', 'Screw_BL')

# ---------- 场景 ----------
scene = bpy.data.scenes.get('Shot_0026') or bpy.data.scenes.new('Shot_0026')
root = bpy.data.collections['Cassette']
if root.name not in scene.collection.children:
    scene.collection.children.link(root)
col = bpy.data.collections.get('Shot_0026') or bpy.data.collections.new('Shot_0026')
if col.name not in scene.collection.children:
    scene.collection.children.link(col)
for ch in list(col.children):
    for o in list(ch.objects):
        bpy.data.objects.remove(o)
    bpy.data.collections.remove(ch)
for o in list(col.objects):
    bpy.data.objects.remove(o)


# ---------- 阵列单元 ----------
def make_unit(cname):
    u = bpy.data.collections.get(cname) or bpy.data.collections.new(cname)
    for o in list(u.objects):
        bpy.data.objects.remove(o)
    for name in UNIT_PARTS:
        src = bpy.data.objects[name]
        dup = bpy.data.objects.new('U_%s_%s' % (cname, name), src.data)
        dup.pass_index = 1   # 只有阵列淡出，见 cassette_materials.FOG
        for m in src.modifiers:
            if m.type == 'BEVEL':
                nm = dup.modifiers.new(m.name, 'BEVEL')
                nm.width = m.width
                nm.segments = m.segments
                nm.limit_method = m.limit_method
                nm.angle_limit = m.angle_limit
                nm.use_clamp_overlap = m.use_clamp_overlap
        u.objects.link(dup)
    return u


unit = make_unit('Shot_ArrayUnit')


def gold_sheet_mesh(name, material):
    # 法线朝盒面（-Y），发光的是这一面
    c = GOLD_SHEET
    x0, x1 = (c['x0'] - L.W * 0.5) * S, (c['x1'] - L.W * 0.5) * S
    z0, z1 = (L.H - c['y1']) * S, (L.H - c['y0']) * S
    y = (L.T * 0.5 - c['h']) * S
    me_ = bpy.data.meshes.new(name)
    me_.from_pydata([(x0, y, z0), (x1, y, z0), (x1, y, z1), (x0, y, z1)], [], [(0, 1, 2, 3)])
    me_.materials.append(bpy.data.materials[material])
    return me_


arr = bpy.data.collections.new('Shot_0026_Array')
col.children.link(arr)
gold_mesh = gold_sheet_mesh('GoldSheet', 'M_GoldSheet')
for p in shot['plates']:
    inst = bpy.data.objects.new('P_r%d_k%d' % (p['r'], p['k']), None)
    inst.instance_type = 'COLLECTION'
    inst.instance_collection = unit
    # 世界偏移（PC）→ Blender：dx→x，dz→y，dy→-z，都相对抽出盒
    inst.location = ((p['dx'] - dP['dx']) * S, (p['dz'] - dP['dz']) * S, -(p['dy'] - dP['dy']) * S)
    arr.objects.link(inst)
    if p['k'] == GOLD_K and p['r'] in GOLD_ROWS:
        sheet = bpy.data.objects.new('GoldSheet_r%d' % p['r'], gold_mesh)
        sheet.location = inst.location
        arr.objects.link(sheet)
arr.objects.link(bpy.data.objects.new('GoldSheet_pulled', gold_sheet_mesh('GoldSheetPulled', 'M_GoldSheetPulled')))

# ---------- 阵列底 ----------
me = bpy.data.meshes.new('ArrayFloor')
h, z = FLOOR['half'], FLOOR['z']
me.from_pydata([(-h, -h, z), (h, -h, z), (h, h, z), (-h, h, z)], [], [(0, 1, 2, 3)])
me.materials.append(bpy.data.materials['M_FloorLight'])
fo = bpy.data.objects.new('ArrayFloor', me)
fo.visible_camera = False
col.objects.link(fo)
fo.hide_viewport = True

# ---------- 机位：世界原点平移到抽出盒 ----------
R = SC.rodrigues(shot['rvec'])
t = Vector(shot['tvec']) + R @ Vector((dP['dx'], dP['dy'], dP['dz']))
cam_data = bpy.data.cameras.get('Cam_0026') or bpy.data.cameras.new('Cam_0026')
cam = bpy.data.objects.new('Cam_0026', cam_data)
col.objects.link(cam)
SC.set_camera(cam, shot['rvec'], list(t), shot['f_px'])
scene.camera = cam
cam_data.dof.use_dof = True
cam_data.dof.aperture_fstop = FOCUS['fstop']
cam_data.dof.focus_distance = (cam.matrix_world.translation - Vector(FOCUS['point'])).length

print('shot built: plates', len(shot['plates']), 'lens', round(cam_data.lens, 1), 'cam loc', tuple(round(v, 2) for v in cam.location))
