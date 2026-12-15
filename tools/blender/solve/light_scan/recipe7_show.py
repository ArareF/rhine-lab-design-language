# 配方第七轮：把烘好的图集贴回盒子显示，不用过 Godot（只为看烘完的样子，几何、UV 和 Godot 导出同一个规则）。
# 列出的盒子换成"自发光 = 图集"，其余照常走 Cycles（只当背景）。输出无淡出，淡出用 recipe7_fade.py 套。
#   blender -b assets/local/cassette/cassette.blend -P tools/blender/solve/light_scan/recipe7_show.py -- --cfg 配置.json --atlas 图集.png --plates "1,3 1,4" --out x.png [--crop x0 y0 x1 y1]
import bpy, json, os, sys
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.dont_write_bytecode = True
sys.path.insert(0, HERE)
import recipe7_lib as R7
sys.path.insert(0, R7.TOOLS)
import bake_layout as BL

argv = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []


def arg(name, default=None, n=1):
    if name not in argv:
        return default
    i = argv.index(name)
    return argv[i + 1] if n == 1 else argv[i + 1:i + 1 + n]


SAMPLES = 32
cfg = json.load(open(arg('--cfg'), encoding='utf-8')) if arg('--cfg') else {}
scene = bpy.data.scenes['Shot_0026']
bpy.context.window.scene = scene
R7.apply(scene, cfg)

# 图集读成显示线性值
atlas_path = arg('--atlas')
meta = json.load(open(os.path.splitext(atlas_path)[0] + '.json', encoding='utf-8'))
shot = json.load(open(R7.SHOT_FILE, encoding='utf-8'))
img = bpy.data.images.load(atlas_path)
img.colorspace_settings.name = 'Non-Color'
w, h = img.size
pix = np.empty(w * h * 4, np.float32)
img.pixels.foreach_get(pix)
pix = pix.reshape(h, w, 4)[::-1]
rgb = pix[..., :3]
rgb = np.where(rgb <= 0.04045, rgb / 12.92, ((rgb + 0.055) / 1.055) ** 2.4)
cols, rows = meta['grid']
tw, th = meta['tile']

# 合并网格，和 bake_shot.build_merged_mesh 一样
depsgraph = bpy.context.evaluated_depsgraph_get()
parts = []
for part in BL.PARTS:
    src = bpy.data.objects[part]
    mesh = bpy.data.meshes.new_from_object(src.evaluated_get(depsgraph))
    BL.write_bake_uv(mesh, part)
    ob = bpy.data.objects.new('ShowTmp_' + part, mesh)
    scene.collection.objects.link(ob)
    parts.append(ob)
with bpy.context.temp_override(active_object=parts[0], object=parts[0], selected_objects=parts, selected_editable_objects=parts):
    bpy.ops.object.join()
merged = parts[0]
scene.collection.objects.unlink(merged)
unit_mesh = merged.data
bpy.data.objects.remove(merged)

# 列出的盒子：原来的实例藏起来，换成贴图集的真物体
coll = bpy.data.collections.new('Show')
scene.collection.children.link(coll)
index_of = {(p['r'], p['k']): i for i, p in enumerate(shot['plates'])}
for item in arg('--plates').split():
    r, k = [int(v) for v in item.split(',')]
    tile = meta['tile_of_plate'][index_of[(r, k)]]
    if tile < 0:
        raise RuntimeError('%s 没烘' % item)
    row, col = tile // cols, tile % cols
    sub = rgb[row * th:(row + 1) * th, col * tw:(col + 1) * tw]
    im = bpy.data.images.new('Show_%s' % item, tw, th, alpha=True, float_buffer=True)
    im.colorspace_settings.name = 'Non-Color'
    data = np.concatenate((sub[::-1], np.ones((th, tw, 1), np.float32)), axis=2)
    im.pixels.foreach_set(data.ravel())
    mat = bpy.data.materials.new('Show_%s' % item)
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    out = nt.nodes.new('ShaderNodeOutputMaterial')
    em = nt.nodes.new('ShaderNodeEmission')
    tex = nt.nodes.new('ShaderNodeTexImage')
    tex.image = im
    tex.extension = 'EXTEND'
    uv = nt.nodes.new('ShaderNodeUVMap')
    uv.uv_map = BL.UV_NAME
    nt.links.new(uv.outputs[0], tex.inputs['Vector'])
    nt.links.new(tex.outputs['Color'], em.inputs['Color'])
    nt.links.new(em.outputs[0], out.inputs['Surface'])
    mesh_copy = unit_mesh.copy()
    mesh_copy.materials.clear()
    mesh_copy.materials.append(mat)
    for poly in mesh_copy.polygons:
        poly.material_index = 0
    ob = bpy.data.objects.new('Show_%s' % item, mesh_copy)
    ob.location = R7.plate_location(item)
    ob.pass_index = 1
    coll.objects.link(ob)
    inst = bpy.data.objects.get('P_r%d_k%d' % (r, k))
    if inst:
        inst.hide_render = True

R7.render(scene, os.path.abspath(arg('--out', 'show.png')), SAMPLES, arg('--crop', None, 4), None)
