# 打光方向实验：只改世界、树脂和雾，几何不动
import bpy, sys, json, math
from mathutils import Vector
argv = sys.argv[sys.argv.index('--') + 1:]
P = json.loads(argv[0])
out = argv[1]
scale = int(argv[2]) if len(argv) > 2 else 50
spp = int(argv[3]) if len(argv) > 3 else 48
scene = bpy.context.scene


def L(name, d):
    return P.get(name, d)


# ---- 清掉拟合项 ----
for o in list(bpy.data.objects):
    if o.name.startswith('GapSheet') or o.name in ('L_Top', 'L_PullKey', 'L_GoldPoint', 'Light'):
        bpy.data.objects.remove(o)

# ---- 世界：白背景 + 后上方大柔光 + 前方暗区 ----
bg = L('bg', (0.838, 0.800, 0.757))
az, el = math.radians(L('az', 0.0)), math.radians(L('el', 40.0))
K = Vector((math.sin(az) * math.cos(el), math.cos(az) * math.cos(el), math.sin(el)))
w = bpy.data.worlds.new('W_Test')
w.use_nodes = True
nt = w.node_tree
nt.nodes.clear()
out_w = nt.nodes.new('ShaderNodeOutputWorld')
bgn = nt.nodes.new('ShaderNodeBackground')
tc = nt.nodes.new('ShaderNodeTexCoord')
norm = nt.nodes.new('ShaderNodeVectorMath')
norm.operation = 'NORMALIZE'
nt.links.new(tc.outputs['Generated'], norm.inputs[0])
d1 = nt.nodes.new('ShaderNodeVectorMath')
d1.operation = 'DOT_PRODUCT'
d1.inputs[1].default_value = K
nt.links.new(norm.outputs[0], d1.inputs[0])
m1 = nt.nodes.new('ShaderNodeMapRange')
m1.interpolation_type = 'SMOOTHSTEP'
m1.inputs['From Min'].default_value = math.cos(math.radians(L('w_out', 45.0)))
m1.inputs['From Max'].default_value = math.cos(math.radians(L('w_in', 15.0)))
nt.links.new(d1.outputs['Value'], m1.inputs['Value'])
# 前方暗区
d2 = nt.nodes.new('ShaderNodeVectorMath')
d2.operation = 'DOT_PRODUCT'
d2.inputs[1].default_value = (0, -1, 0)
nt.links.new(norm.outputs[0], d2.inputs[0])
m2 = nt.nodes.new('ShaderNodeMapRange')
m2.interpolation_type = 'SMOOTHSTEP'
m2.inputs['From Min'].default_value = math.cos(math.radians(L('front_out', 70.0)))
m2.inputs['From Max'].default_value = math.cos(math.radians(L('front_in', 35.0)))
nt.links.new(d2.outputs['Value'], m2.inputs['Value'])
sub = nt.nodes.new('ShaderNodeMath')
sub.operation = 'MULTIPLY'
sub.inputs[1].default_value = L('front_dim', 0.85)
nt.links.new(m2.outputs[0], sub.inputs[0])
# 前上方黑旗（对所有光线）
fe = math.radians(L('flag_el', 55.0))
d3 = nt.nodes.new('ShaderNodeVectorMath')
d3.operation = 'DOT_PRODUCT'
d3.inputs[1].default_value = (0.0, -math.cos(fe), math.sin(fe))
nt.links.new(norm.outputs[0], d3.inputs[0])
m3 = nt.nodes.new('ShaderNodeMapRange')
m3.interpolation_type = 'SMOOTHSTEP'
m3.inputs['From Min'].default_value = math.cos(math.radians(L('flag_out', 50.0)))
m3.inputs['From Max'].default_value = math.cos(math.radians(L('flag_in', 25.0)))
nt.links.new(d3.outputs['Value'], m3.inputs['Value'])
fl_ = nt.nodes.new('ShaderNodeMath')
fl_.operation = 'MULTIPLY'
fl_.inputs[1].default_value = L('flag_dim', 0.0)
nt.links.new(m3.outputs[0], fl_.inputs[0])
lpw = nt.nodes.new('ShaderNodeLightPath')
gl_ = nt.nodes.new('ShaderNodeMath')
gl_.operation = 'MULTIPLY'
nt.links.new(sub.outputs[0], gl_.inputs[0])
nt.links.new(lpw.outputs['Is Glossy Ray'], gl_.inputs[1])
mx_ = nt.nodes.new('ShaderNodeMath')
mx_.operation = 'MAXIMUM'
nt.links.new(fl_.outputs[0], mx_.inputs[0])
nt.links.new(gl_.outputs[0], mx_.inputs[1])
inv = nt.nodes.new('ShaderNodeMath')
inv.operation = 'SUBTRACT'
inv.inputs[0].default_value = 1.0
nt.links.new(mx_.outputs[0], inv.inputs[1])
sc1 = nt.nodes.new('ShaderNodeVectorMath')
sc1.operation = 'SCALE'
sc1.inputs[0].default_value = bg
nt.links.new(inv.outputs[0], sc1.inputs['Scale'])
# 主光
ks = nt.nodes.new('ShaderNodeMath')
ks.operation = 'MULTIPLY'
ks.inputs[1].default_value = L('key', 2.5)
nt.links.new(m1.outputs[0], ks.inputs[0])
sc2 = nt.nodes.new('ShaderNodeVectorMath')
sc2.operation = 'SCALE'
sc2.inputs[0].default_value = L('key_col', (1.0, 0.985, 0.96))
nt.links.new(ks.outputs[0], sc2.inputs['Scale'])
add = nt.nodes.new('ShaderNodeVectorMath')
add.operation = 'ADD'
nt.links.new(sc1.outputs[0], add.inputs[0])
nt.links.new(sc2.outputs[0], add.inputs[1])
nt.links.new(add.outputs[0], bgn.inputs['Color'])
nt.links.new(bgn.outputs[0], out_w.inputs['Surface'])
scene.world = w


def fog2():
    g = bpy.data.node_groups.get('FX_Fog2') or bpy.data.node_groups.new('FX_Fog2', 'ShaderNodeTree')
    if not g.interface.items_tree:
        g.interface.new_socket('Fac', in_out='OUTPUT', socket_type='NodeSocketFloat')
    g.nodes.clear()
    lk = g.links
    o_ = g.nodes.new('NodeGroupOutput')
    cam = g.nodes.new('ShaderNodeCameraData')
    lp = g.nodes.new('ShaderNodeLightPath')
    n = g.nodes.new('ShaderNodeMapRange')
    n.interpolation_type = 'SMOOTHSTEP'
    n.inputs['From Min'].default_value = L('near0', 34.0)
    n.inputs['From Max'].default_value = L('near1', 37.5)
    n.inputs['To Min'].default_value = 0.0
    n.inputs['To Max'].default_value = 1.0
    f = g.nodes.new('ShaderNodeMapRange')
    f.interpolation_type = 'SMOOTHSTEP'
    f.inputs['From Min'].default_value = L('far0', 41.0)
    f.inputs['From Max'].default_value = L('far1', 49.0)
    f.inputs['To Min'].default_value = 1.0
    f.inputs['To Max'].default_value = 0.0
    lk.new(cam.outputs['View Z Depth'], n.inputs['Value'])
    lk.new(cam.outputs['View Z Depth'], f.inputs['Value'])
    k = g.nodes.new('ShaderNodeMath')
    k.operation = 'MULTIPLY'
    lk.new(n.outputs[0], k.inputs[0])
    lk.new(f.outputs[0], k.inputs[1])
    i = g.nodes.new('ShaderNodeMath')
    i.operation = 'SUBTRACT'
    i.inputs[0].default_value = 1.0
    lk.new(k.outputs[0], i.inputs[1])
    m = g.nodes.new('ShaderNodeMath')
    m.operation = 'MULTIPLY'
    lk.new(i.outputs[0], m.inputs[0])
    lk.new(lp.outputs['Is Camera Ray'], m.inputs[1])
    e = g.nodes.new('ShaderNodeMath')
    e.name = 'fog_enable'
    e.operation = 'MULTIPLY'
    e.inputs[1].default_value = 0.0 if L('holdout', None) else float(L('fog_on', 1.0))
    lk.new(m.outputs[0], e.inputs[0])
    lk.new(e.outputs[0], o_.inputs[0])


fog2()


# ---- 树脂 ----
def resin(m, emis=0.0):
    nt = m.node_tree
    nt.nodes.clear()
    o = nt.nodes.new('ShaderNodeOutputMaterial')
    b = nt.nodes.new('ShaderNodeBsdfPrincipled')
    b.inputs['Base Color'].default_value = (*L('surf', (1.0, 0.995, 0.985)), 1)
    b.inputs['Transmission Weight'].default_value = L('trans', 1.0)
    if L('sss', 0.0) > 0:
        b.inputs['Subsurface Weight'].default_value = L('sss', 0.0)
        b.inputs['Subsurface Radius'].default_value = L('sss_rad', (1.0, 0.8, 0.55))
        b.inputs['Subsurface Scale'].default_value = L('sss_scale', 0.15)
        b.subsurface_method = L('sss_method', 'RANDOM_WALK')
    b.inputs['Roughness'].default_value = L('rough', 0.5)
    b.inputs['IOR'].default_value = 1.46
    if emis > 0:
        b.inputs['Emission Color'].default_value = (1.0, 0.86, 0.66, 1)
        b.inputs['Emission Strength'].default_value = emis
    surf_out = b.outputs[0]
    frost = L('frost', 0.0)
    if frost > 0:
        dif = nt.nodes.new('ShaderNodeBsdfDiffuse')
        dif.inputs[0].default_value = (*L('frost_col', (1.0, 0.995, 0.985)), 1)
        tl = nt.nodes.new('ShaderNodeBsdfTranslucent')
        tl.inputs[0].default_value = (*L('frost_col', (1.0, 0.995, 0.985)), 1)
        mf = nt.nodes.new('ShaderNodeMixShader')
        mf.inputs[0].default_value = L('trans_frac', 0.5)
        nt.links.new(dif.outputs[0], mf.inputs[1])
        nt.links.new(tl.outputs[0], mf.inputs[2])
        ms = nt.nodes.new('ShaderNodeMixShader')
        ms.inputs[0].default_value = frost
        nt.links.new(b.outputs[0], ms.inputs[1])
        nt.links.new(mf.outputs[0], ms.inputs[2])
        surf_out = ms.outputs[0]
    fg = nt.nodes.new('ShaderNodeGroup')
    fg.node_tree = bpy.data.node_groups['FX_Fog2']
    em = nt.nodes.new('ShaderNodeEmission')
    em.inputs[0].default_value = (*bg, 1)
    em.inputs[1].default_value = 1.0
    mx = nt.nodes.new('ShaderNodeMixShader')
    nt.links.new(fg.outputs[0], mx.inputs[0])
    nt.links.new(surf_out, mx.inputs[1])
    nt.links.new(em.outputs[0], mx.inputs[2])
    nt.links.new(mx.outputs[0], o.inputs['Surface'])
    sc = nt.nodes.new('ShaderNodeVolumeScatter')
    sc.inputs['Color'].default_value = (1, 1, 1, 1)
    sc.inputs['Density'].default_value = L('scat', 6.0)
    if L('scat', 6.0) <= 0:
        sc.inputs['Color'].default_value = (0, 0, 0, 1)
    ab = nt.nodes.new('ShaderNodeVolumeAbsorption')
    ab.inputs['Color'].default_value = (*L('abs_col', (0.97, 0.90, 0.75)), 1)
    ab.inputs['Density'].default_value = L('abs', 1.0)
    ad = nt.nodes.new('ShaderNodeAddShader')
    nt.links.new(sc.outputs[0], ad.inputs[0])
    nt.links.new(ab.outputs[0], ad.inputs[1])
    nt.links.new(ad.outputs[0], o.inputs['Volume'])
    try:
        m.cycles.homogeneous_volume = True
    except Exception as e:
        print('homog', e)


for n in ('M_BackShell', 'M_Cover', 'M_GrooveLine'):
    resin(bpy.data.materials[n])
for n, e in (('M_BackShellGold', L('gold', 0.3)), ('M_BackShellGoldFar', L('gold', 0.3) * 0.3)):
    if n in bpy.data.materials:
        resin(bpy.data.materials[n], e)
# 其他材质的雾换成新组
for m in bpy.data.materials:
    if m.node_tree:
        for n in m.node_tree.nodes:
            if n.type == 'GROUP' and n.node_tree and n.node_tree.name == 'FX_CameraFog':
                n.node_tree = bpy.data.node_groups['FX_Fog2']
            if n.type == 'EMISSION' and n.name == 'fog_color':
                n.inputs[0].default_value = (*bg, 1)
# 方块：不发光，纯漫反射
bm = bpy.data.materials['M_Block']
bb = next(n for n in bm.node_tree.nodes if n.type == 'BSDF_PRINCIPLED')
bb.inputs['Base Color'].default_value = (*L('block', (0.62, 0.52, 0.42)), 1)
bb.inputs['Emission Strength'].default_value = 0.0
# 阵列底：相机看不见的暖灰地面
fl = bpy.data.meshes.new('ArrayFloor')
S = 60.0
zf = L('floor_z', -5.0)
fl.from_pydata([(-S, -S, zf), (S, -S, zf), (S, S, zf), (-S, S, zf)], [], [(0, 1, 2, 3)])
fm = bpy.data.materials.new('M_Floor')
fm.use_nodes = True
fb = next(n for n in fm.node_tree.nodes if n.type == 'BSDF_PRINCIPLED')
fb.inputs['Base Color'].default_value = (*L('floor_col', (0.35, 0.30, 0.25)), 1)
fl.materials.append(fm)
fo = bpy.data.objects.new('ArrayFloor', fl)
fo.visible_camera = False
scene.collection.objects.link(fo)

# ---- 阵列暖雾：按每盒位置生成的一块高度场体积 ----
if L('haze', 0.0) > 0:
    import bmesh
    arr = bpy.data.collections['Shot_0026_Array']
    cols = {}
    for o in arr.objects:
        r_k = o.name.split('_')
        r = int(r_k[1][1:])
        k = int(r_k[2][1:])
        cols[(r, k)] = o.location.copy()
    # 抽出盒的空位：用相邻两盒
    if (1, 0) not in cols:
        a, b = cols[(1, 1)], cols[(1, -1)]
        cols[(1, 0)] = (a + b) * 0.5
    up = L('haze_up', 0.15)
    pitch_y = 0.428
    aisle = 0.497
    bmh = bmesh.new()
    for (r, k), loc in cols.items():
        x0, x1 = loc.x - 2.5 - aisle, loc.x + 2.5
        y0, y1 = loc.y - pitch_y * 0.5, loc.y + pitch_y * 0.5
        z0, z1 = L('floor_z', -5.0) - 0.1, loc.z + 10.0 / 3.0 + up
        v = [bmh.verts.new(c) for c in ((x0, y0, z0), (x1, y0, z0), (x1, y1, z0), (x0, y1, z0), (x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1))]
        bmh.faces.new((v[3], v[2], v[1], v[0]))
        bmh.faces.new((v[4], v[5], v[6], v[7]))
        for i in range(4):
            j = (i + 1) % 4
            bmh.faces.new((v[i], v[j], v[j + 4], v[i + 4]))
    meh = bpy.data.meshes.new('ArrayHaze')
    bmh.to_mesh(meh)
    bmh.free()
    hm = bpy.data.materials.new('M_Haze')
    hm.use_nodes = True
    hn = hm.node_tree
    hn.nodes.clear()
    ho = hn.nodes.new('ShaderNodeOutputMaterial')
    ha = hn.nodes.new('ShaderNodeVolumeAbsorption')
    ha.inputs['Color'].default_value = (*L('haze_col', (1.0, 0.76, 0.14)), 1)
    hlp = hn.nodes.new('ShaderNodeLightPath')
    hinv = hn.nodes.new('ShaderNodeMath')
    hinv.operation = 'SUBTRACT'
    hinv.inputs[0].default_value = 1.0
    hn.links.new(hlp.outputs['Is Camera Ray'], hinv.inputs[1])
    hmul = hn.nodes.new('ShaderNodeMath')
    hmul.operation = 'MULTIPLY'
    hmul.inputs[1].default_value = L('haze', 0.5)
    hn.links.new(hinv.outputs[0], hmul.inputs[0])
    hn.links.new(hmul.outputs[0], ha.inputs['Density'])
    hn.links.new(ha.outputs[0], ho.inputs['Volume'])
    meh.materials.append(hm)
    ob_h = bpy.data.objects.new('ArrayHaze', meh)
    scene.collection.objects.link(ob_h)

# ---- DoF ----
cam = scene.camera
cam.data.dof.use_dof = bool(L('dof', 0))
cam.data.dof.aperture_fstop = L('fstop', 0.6)
cam.data.dof.focus_distance = L('focus', 40.0)

# ---- 渲染 ----
scene.view_settings.view_transform = 'Standard'
scene.view_settings.look = 'None'
print('VIEW', scene.view_settings.view_transform, scene.view_settings.look, scene.view_settings.exposure, scene.view_settings.gamma, scene.display_settings.display_device)
scene.render.engine = 'CYCLES'
prefs = bpy.context.preferences.addons['cycles'].preferences
prefs.compute_device_type = 'OPTIX'
prefs.get_devices()
for d in prefs.devices:
    d.use = d.type == 'OPTIX'
c = scene.cycles
c.device = 'GPU'
c.samples = spp
c.use_adaptive_sampling = True
c.adaptive_threshold = 0.03
c.use_denoising = True
c.denoiser = 'OPTIX'
c.max_bounces = L('bounces', 32)
c.diffuse_bounces = L('db', 8)
c.glossy_bounces = 8
c.transmission_bounces = L('tb', 32)
c.transparent_max_bounces = 16
c.volume_bounces = L('vb', 12)
c.caustics_reflective = False
c.caustics_refractive = True
c.blur_glossy = 0.5
scene.render.resolution_percentage = scale
scene.render.image_settings.file_format = 'PNG'
scene.render.image_settings.color_mode = 'RGB'
scene.render.filepath = out
# 机位：可选 holdout
hold = L('holdout', None)
if hold:
    pj = './tools/blender/'
    sys.path.insert(0, pj)
    import shot_common as SC
    h = json.load(open(pj + 'shots/holdout.json', encoding='utf-8'))[str(hold)]
    SC.set_camera(cam, h['rvec'], h['tvec'], h['f_px'])
    cam.data.dof.use_dof = False

    def excl(lc):
        for c_ in lc.children:
            if c_.name == 'Shot_0026_Array':
                c_.exclude = True
            excl(c_)
    excl(scene.view_layers[0].layer_collection)
    fo.hide_render = True
    if bpy.data.objects.get('ArrayHaze'):
        bpy.data.objects['ArrayHaze'].hide_render = True
bpy.ops.render.render(write_still=True)
print('RENDERED', out)
