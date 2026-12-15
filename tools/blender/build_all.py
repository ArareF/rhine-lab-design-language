# 一次重建整个文件：场景 Box（默认）和 Shot_0026，两个场景共用 Cassette 集合、材质和世界。幂等。
# 在 Blender 里运行：exec(compile(open(path, encoding='utf-8').read(), path, 'exec'), {'__file__': path, '__name__': '__main__'})
# 运行前先生成标签贴图：python tools/blender/label_texture.py
import bpy, os, sys, importlib, math
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)


def run(fname):
    path = os.path.join(HERE, fname)
    exec(compile(open(path, encoding='utf-8').read(), path, 'exec'), {'__file__': path, '__name__': '__main__'})


# ---------- 场景 Box：把启动场景改名，清掉默认的相机、灯 ----------
box = bpy.data.scenes.get('Box')
if box is None:
    box = bpy.context.scene if bpy.context.scene.name != 'Shot_0026' else bpy.data.scenes.new('Box')
    box.name = 'Box'
for name in ('Light', 'Camera', 'Cube'):
    o = bpy.data.objects.get(name)
    if o is not None:
        bpy.data.objects.remove(o)
old = bpy.data.collections.get('Collection')
if old is not None and len(old.objects) == 0:
    bpy.data.collections.remove(old)

run('build_cassette.py')
run('build_shot_0026.py')

import look
importlib.reload(look)
look.setup_scene(box, look.build_world('W_Box', look.BOX, look.BOX_CLEAR), fog=0)
look.setup_scene(bpy.data.scenes['Shot_0026'], look.build_world('W_Shot', look.SHOT), fog=1)
look.build_shot_lights(bpy.data.scenes['Shot_0026'])

# ---------- Box 的相机 ----------
rig = bpy.data.collections.get('Box_Rig') or bpy.data.collections.new('Box_Rig')
if rig.name not in box.collection.children:
    box.collection.children.link(rig)
for o in list(rig.objects):
    bpy.data.objects.remove(o)
cd = bpy.data.cameras.get('Cam_Box') or bpy.data.cameras.new('Cam_Box')
cd.lens = 85.0
cd.clip_end = 400.0
cam = bpy.data.objects.new('Cam_Box', cd)
rig.objects.link(cam)
# 视线方向沿用 28s 的大方向；距离按八个角都落在画内、留边距来定
target = Vector((0.0, 0.0, 5.0 / 3.0))
view_dir = Vector((-5.2, -12.5, 1.93)).normalized()
rot = (-view_dir).to_track_quat('-Z', 'Y')
cam.rotation_euler = rot.to_euler()
BOX_NDC_MAX = 0.85
half_w, half_d, half_h = 2.5, 0.125, 5.0 / 3.0
corners = [target + Vector((sx * half_w, sy * half_d, sz * half_h)) for sx in (-1, 1) for sy in (-1, 1) for sz in (-1, 1)]
tan_x = cd.sensor_width * 0.5 / cd.lens
tan_y = tan_x * 1080.0 / 1920.0
dist = 8.0
for _ in range(200):
    eye = target + view_dir * dist
    q = [rot.inverted() @ (c - eye) for c in corners]
    ndc = max(max(abs(v.x / -v.z) / tan_x, abs(v.y / -v.z) / tan_y) for v in q)
    if ndc <= BOX_NDC_MAX:
        break
    dist *= 1.01
cam.location = eye
box.camera = cam

# Box 只留盒子和相机；清掉没人用的旧数据块
for child in list(box.collection.children):
    if child.name not in ('Cassette', 'Box_Rig'):
        box.collection.children.unlink(child)
for w in bpy.context.window_manager.windows:
    w.scene = box
bpy.data.orphans_purge(do_recursive=True)
print('build_all ok', [s.name for s in bpy.data.scenes])
