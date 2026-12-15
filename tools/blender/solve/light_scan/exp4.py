# 实验：在 exp3 的基础上给树脂加真正的体积散射，不存盘。EXP JSON 新增：vol={"s":密度(1/单位),"g":各向异性,"color":[r,g,b],"bounces":n,"absorb":x}
import bpy, sys, os, json
PROJ = './tools/blender'
sys.path.insert(0, PROJ)
import cassette_materials as CM, look
import cassette_layout as L
E = json.loads(os.environ.get('EXP', '{}'))
CM.RESIN.update(E.get('resin', {}))
CM.LINE.update(E.get('line', {}))
for k, v in E.get('cm', {}).items():
    if isinstance(getattr(CM, k, None), dict):
        getattr(CM, k).update(v)
    else:
        setattr(CM, k, tuple(v) if isinstance(v, list) else v)
look.LIGHT.update(E.get('light', {}))
look.BOX.update(E.get('box', {}))
look.BOX_CLEAR.update(E.get('box_clear', {}))
look.SHOT.update(E.get('shot', {}))
if 'floor' in E:
    CM.FLOOR_LIGHT['strength'] = E['floor']
CM.build_all()
bpy.data.scenes['Box'].world = look.build_world('W_Box', look.BOX, look.BOX_CLEAR)
bpy.data.scenes['Shot_0026'].world = look.build_world('W_Shot', look.SHOT)
if 'shot_lights' in E:
    for d in look.SHOT_LIGHTS:
        d['power'] = 0.0
    names = [d['name'] for d in look.SHOT_LIGHTS]
    for d in E['shot_lights']:
        if d['name'] in names:
            look.SHOT_LIGHTS[names.index(d['name'])].update(d)
        else:
            look.SHOT_LIGHTS.append(d)
look.build_shot_lights(bpy.data.scenes['Shot_0026'])
for n in E.get('hide', []):
    o = bpy.data.objects.get(n)
    if o:
        o.hide_render = True
V = E.get('vol')
if V:
    m = bpy.data.materials['M_Resin']
    nt = m.node_tree
    ab = next(n for n in nt.nodes if n.type == 'VOLUME_ABSORPTION')
    out = ab.outputs[0].links[0].to_node
    sc = nt.nodes.new('ShaderNodeVolumeScatter')
    sc.inputs['Color'].default_value = (*V.get('color', (1, 1, 1)), 1)
    sc.inputs['Anisotropy'].default_value = V.get('g', 0.0)
    cl = nt.nodes.new('ShaderNodeAttribute')
    cl.attribute_type = 'VIEW_LAYER'
    cl.attribute_name = 'clarity'
    mp = nt.nodes.new('ShaderNodeMapRange')
    mp.inputs['From Min'].default_value = 0.0
    mp.inputs['From Max'].default_value = 1.0
    mp.inputs['To Min'].default_value = V['s']
    mp.inputs['To Max'].default_value = 0.0
    nt.links.new(cl.outputs['Fac'], mp.inputs['Value'])
    nt.links.new(mp.outputs[0], sc.inputs['Density'])
    add = nt.nodes.new('ShaderNodeAddShader')
    nt.links.new(ab.outputs[0], add.inputs[0])
    nt.links.new(sc.outputs[0], add.inputs[1])
    nt.links.new(add.outputs[0], out.inputs['Volume'])
    for s in bpy.data.scenes:
        s.cycles.volume_bounces = V.get('bounces', 24)
exec(compile(open(PROJ + '/render_shot.py', encoding='utf-8').read(), PROJ + '/render_shot.py', 'exec'), {'__file__': PROJ + '/render_shot.py', '__name__': '__main__'})
