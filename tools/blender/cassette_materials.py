# 专辑盒材质配方的单一来源。可重复运行：每次重建节点树，材质块本身不换。
#
# 光和树脂的结论见 docs/lab-notes/cassette-model.md §5：
# - 树脂在磨砂态的大面是粗糙透射加真的体积散射，卷盘是透过盖板看到的深处物体。
# - 暖色来自吸收，光走过的层数越多越暖。单层的暖色靠世界的颜色抵消，见 look.py。
# - 同一配方同时用于单独放置（Box）和阵列（Shot_0026）。差别在世界，和材质里按场景属性 fog 分开的几项：端面散射层、腔壁减光、不透明件底色、方块侧面、屏幕淡出；吸收按物体索引分开（阵列 1）。
#
# 场景属性（Attribute 节点 VIEW_LAYER 类型，从场景的自定义属性读）：
#   clarity  0 = 00:26 的磨砂态，1 = 35s 的清晰态。一个属性同时驱动盖板、刻线、浮雕字、滑块。
#   fog      0 = Box，1 = Shot_0026。
#
# 每个材质两个输出：Cycles 走物理配方；EEVEE 走简化预览，只为 Material Preview 能看清。
import bpy
import os

HERE = os.path.dirname(os.path.abspath(__file__))
LABEL_PATH = os.path.normpath(os.path.join(HERE, '..', '..', 'assets', 'local', 'cassette', 'label.png'))
# Material Preview 磨砂态显示的贴图，由 render_shot.py --front --clarity 0 烘出，命令见笔记。缺失时退回单色，不影响 Cycles
FROST_PREVIEW_PATH = os.path.normpath(os.path.join(HERE, '..', '..', 'assets', 'local', 'cassette', 'frost_preview.png'))


def srgb_to_linear(c):
    c = c / 255.0
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


# 背景：t26 背景区实测 sRGB (235,230,224)，DESIGN.md 记的 0:24 / 0:31 是 (235,230,227)，取中间值
BG_SRGB = (235, 230, 226)
BG = tuple(srgb_to_linear(v) for v in BG_SRGB)
FOG_COLOR = BG

RESIN = dict(
    base=(1.0, 0.99, 0.97),           # 透射色：每过一个界面乘一次
    clear_tint=(1.0, 0.97, 0.94),     # 清晰态的透射色
    ior=1.46,
    spec_clear=0.12,
    rough_frost=0.6,                  # 磨砂态粗糙度
    rough_clear=0.04,                 # 清晰态粗糙度
    trans_frost=1.0,                  # 磨砂态大面里粗糙透射的比例，其余走散射层
    edge_scatter=0.3,                 # Shot_0026 左右端面里散射层的比例：局部灯只照漫反射，端面的亮靠它接住。Box 不需要（去掉后端面 L 只差 2）
    scatter_base=(1.0, 0.86, 0.76),   # 散射层的反照率，原片端面 R−G 23、G−B 18。下部的走道灯偏冷，所以 k 小、灯强的地方更白
    # Shot_0026 里光线穿过腔顶、腔底那两面壁时的透过率。腔壁没有界面，穿过它的光线比穿内腔底、顶的少一次折射，也比走实心部分的光程短，
    # 主光很强时 y≈190 有一道亮线（26s L247，上下 L222、L236，原片没有）。这里补上界面的损失。Box 没有主光，不需要；左右两面靠近外沿，不算
    wall_through=0.85,
    # 端面的亮条：原片每个 k 的端面都是同一个沿 h 的剖面，h 42–72 比其余高约 10 级，到接缝一步降回去，接缝两侧没有暗线
    edge_band=dict(h0=42.0, h1=72.0, soft=3.0, gain=0.3),
    edge_ramp_y=(90.0, 300.0),        # 端面散射层沿 y 的渐变：顶带（实心）不要，往下才有。顶带不加散射层时 y<100 直接和原片一致，原片端面上暗下亮
    scatter_through=0.2,              # 散射层里穿到另一侧的比例（其余反射回来）
    absorb=0.8,                       # 体积吸收密度。实心边框光程长，所以比内区暗
    absorb_color=(0.72, 0.56, 0.33),
    absorb_shot=1.6,                  # 阵列（物体索引 1）的吸收密度。多层叠起来的局部对比度靠它：0.8 时缝隙不够暗。单独一块（Box、抽出盒）用 0.8 才不发黄，这是补偿
    scatter=1.5,                      # 磨砂态体积散射密度（1/单位）。清晰态为 0
    scatter_shot=0.75,                # 阵列（物体索引 1）的散射密度。1.5 时光进不到盒子深处，正面沿 y 的落差 −16（原片 −5）；0.75 时 −6（cassette-recipe7.md 主会话验收阶段 4）。抽出盒、Box 用 1.5 才不变
    scatter_g=0.0,                    # 散射的各向异性
    scatter_color=(1.0, 1.0, 1.0),
    absorb_clear=1.1,                 # 清晰态的吸收密度。清晰态光走直线，实心边框要靠吸收才和内区一样暖
)

# 刻线（面属性 cst_line=1）的清晰态：只有朝下的槽壁变深，其余仍是树脂，读成"深线 + 一侧淡高光"。
# 原片水平线是深线、竖直线几乎只剩高光，说明光来自上方
LINE = dict(dark=(0.34, 0.27, 0.20), pit_frost=(0.62, 0.59, 0.55), pit_frost_amount=0.05, pit_through=(0.86, 0.83, 0.80), pit_gaps=((1703.0, 1721.0), (1768.0, 1797.0)), frost_true=0.6, pit_clear=(0.58, 0.54, 0.49), down_full=-0.18, down_none=-0.02, wall_min=0.5, strength=0.85, highlight=0.45, rough=0.45)

# 00:26 的淡出：原片是屏幕空间的白色暗角（`solve/light_scan/fit_full.py` 全图拟合的超椭圆），不是按深度的雾，左上和右下也淡。只对相机光线生效，
# 只作用于阵列（物体索引 1），抽出盒不淡：它的标签、方块在原片里是清楚的。
# 中心和半轴是画面坐标（0–1），r0、r1 是开始淡出和完全融进背景的半径，p 是超椭圆指数
# al 是中心左边的半轴：左下角原片的层次比右下多，同一个半轴时那里淡得太重
FOG = dict(cu=0.525, cv=0.37, au=0.63, al=0.72, av=0.416, r0=0.279, r1=1.103, p=2.72)

# 磨砂态把卷盘的透射比压向 1（T^k）。透射比是清晰态实测的，粗糙透射下直接用会比原片深一倍；清晰态 k=1
FROST_T_GAMMA = 0.6
FROST_FILM_GAMMA = 0.3   # 折纸件、薄膜、细线在磨砂态只留很淡的影，比卷盘压得更狠

LETTER = dict(dark=(0.42, 0.36, 0.30), light=(0.97, 0.95, 0.92), frost=0.012, light_dir=(-0.3, 0.0, 0.95))

# 导光盒：原片里 k=0 这一列每排的那块盒子整块亮了（动画高亮，24.5s 起停在 k=0，见 docs/lab-notes/array-0024.md），不是一根灯条。
# 发光件是贴着盒背的一片（build_shot_0026.py 的 GOLD_SHEET），只朝盒面发光：身后的盒子不亮，原片也不亮；前面的盒子跟着暖。它本身透明，不挡光。
# 颜色、强度和世界一起解的权重（cassette-recipe7.md 主会话验收阶段 4）。顶面靠盒背那半最亮、往前变暗变暖，是光走过前半层被吸收的结果，不用再贴线。
# pulled_ramp_z：抽出盒升出阵列的部分不亮，世界 z 从 z0（全亮）到 z1（不亮）平滑过渡
GOLD = dict(color=(1.0, 0.724, 0.386), strength=0.327, pulled_ramp_z=(2.2, 2.7))

# 槽里的片光（array_motion 第三张图集，盒子升走以后，docs/lab-notes/array-motion.md M3）：固定在世界里，不跟盒子走，贴在 k=0 盒背后面（behind_pc），
# 只覆盖 r=1 这一排（width_pc，盒面宽），只有背面发光，所以盒子一升走，后面那块盒子就被直接照亮。上沿沿用 GOLD 的 pulled_ramp_z。透明，不挡光。
# 亮度、颜色是试验定的（金色烘出来太白），不能证明原片就是这样打的，只是试过的里面最接近的。bottom_z 是片光的下沿（世界 z），在盒底以下
SLOT_SHEET = dict(color=(1.0, 0.35, 0.03), strength=0.95, behind_pc=1.0, width_pc=3000.0, bottom_z=-3.2)
# 动画里抽出盒的材质（只在 motion_h*.json 的 gold.pulled_motion 为真时进内存，静帧和 .blend 不变），对着原片校正后的盒面量（array-motion.md M3）
# frost_t_gamma：卷盘透射比的指数（默认 0.6，圆环太淡）。absorb：抽出盒的吸收（默认 0.8，升走以后盒面暗、偏暖；盒子还在槽里的高度排布里盖回 0.8，那时发光片透进来，吸收低了整块太亮）。
# pit_hide：磨砂态窄深槽有多少比例直接透过去（默认 1，看到的是盒内，所以黑）。small_reel_gamma：小卷盘单独一个指数，原片小环更深。
# 小环内圈的橙是 cst_T 实测透射比里本来就有的（r≈160 处 0.50,0.25,0.13，外圈中性），不要再整圈染色：那样露出外圈的时候读成橙斑。
# 磨砂把这一圈糊淡了，所以内圈单独加深、加橙：small_reel_inner_gamma、small_reel_inner_tint，半径（PC）在 small_reel_inner_r 这一段从内圈过渡到外圈。外圈不染
PULLED_MOTION = dict(frost_t_gamma=1.1, absorb=0.3, pit_hide=0.3, small_reel_gamma=1.3, small_reel_inner_gamma=2.0, small_reel_inner_tint=(1.0, 0.7, 0.4), small_reel_inner_r=(205.0, 240.0))
# 贴图里纸的值（显示线性值，label_texture.py 的 PAPER）。烘标签纸的颜色时当反照率的一部分，和 M_Label 同一个算法（乘 LABEL_SHOT_TINT）
LABEL_PAPER = (0.76, 0.687, 0.597)

# 不透明件的底色分三组，各自抵消那个时刻的世界颜色（Box 磨砂偏冷、Shot_0026 偏暖、清晰态中性）。原片方块在这几个时刻
# ln(R/B) 都是 0.42–0.46，所以它们的颜色本来就不该随时刻变，变的是模型里为树脂定下的世界。
# side_shot：Shot_0026 里方块朝 ±X 的侧面乘的系数。走道灯穿过端面照到方块侧面，隔着正面看就是方块左边一片亮斑，原片那里和板面一样平。0.15 时又变成灰蓝的暗痕
BLOCK = dict(color=(0.451, 0.350, 0.2515), color_shot=(0.475, 0.41, 0.365), color_clear=(0.48, 0.362, 0.297), side_shot=0.5, rough=0.6, spec=0.25)
LABEL_SHOT_TINT = (1.166, 1.32, 1.66)     # 标签贴图在 Shot_0026 乘的颜色
LABEL_CLEAR_TINT = (0.842, 0.887, 0.987)  # 标签贴图在清晰态乘的颜色
FLOOR_LIGHT = dict(color=(1.0, 0.92, 0.80), strength=0.0)   # 阵列下方的地面。灯箱地面的假设试过，拟合权重是 0，现在只挡光


# ---------- 节点小工具 ----------
def _reset(name):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    m.use_nodes = True
    m.node_tree.nodes.clear()
    return m, m.node_tree


def _outputs(nt):
    oc = nt.nodes.new('ShaderNodeOutputMaterial')
    oc.target = 'CYCLES'
    oe = nt.nodes.new('ShaderNodeOutputMaterial')
    oe.target = 'EEVEE'
    return oc, oe


def _scene_attr(nt, name):
    a = nt.nodes.new('ShaderNodeAttribute')
    a.attribute_type = 'VIEW_LAYER'
    a.attribute_name = name
    return a.outputs['Fac']


def _map(nt, src, a, b, c, d):
    n = nt.nodes.new('ShaderNodeMapRange')
    n.inputs['From Min'].default_value = a
    n.inputs['From Max'].default_value = b
    n.inputs['To Min'].default_value = c
    n.inputs['To Max'].default_value = d
    nt.links.new(src, n.inputs['Value'])
    return n.outputs[0]


def _map_linear(nt, src, a, b, c, d):
    # 不夹取的线性映射
    n = nt.nodes.new('ShaderNodeMapRange')
    n.clamp = False
    n.inputs['From Min'].default_value = a
    n.inputs['From Max'].default_value = b
    n.inputs['To Min'].default_value = c
    n.inputs['To Max'].default_value = d
    nt.links.new(src, n.inputs['Value'])
    return n.outputs[0]


def _math(nt, op, a, b=None):
    n = nt.nodes.new('ShaderNodeMath')
    n.operation = op
    for i, v in enumerate((a, b)):
        if v is None:
            continue
        if isinstance(v, (int, float)):
            n.inputs[i].default_value = v
        else:
            nt.links.new(v, n.inputs[i])
    return n.outputs[0]


def _fog_group():
    g = bpy.data.node_groups.get('FX_CameraFog')
    if g is None:
        g = bpy.data.node_groups.new('FX_CameraFog', 'ShaderNodeTree')
        g.interface.new_socket('Fac', in_out='OUTPUT', socket_type='NodeSocketFloat')
    g.nodes.clear()
    out = g.nodes.new('NodeGroupOutput')
    tc = g.nodes.new('ShaderNodeTexCoord')
    lp = g.nodes.new('ShaderNodeLightPath')
    sep = g.nodes.new('ShaderNodeSeparateXYZ')
    g.links.new(tc.outputs['Window'], sep.inputs[0])
    du0 = _math(g, 'SUBTRACT', sep.outputs['X'], FOG['cu'])
    du_a = g.nodes.new('ShaderNodeMix')
    du_a.data_type = 'FLOAT'
    nt_lt = _math(g, 'LESS_THAN', du0, 0.0)
    g.links.new(nt_lt, du_a.inputs['Factor'])
    du_a.inputs['A'].default_value = FOG['au']
    du_a.inputs['B'].default_value = FOG.get('al', FOG['au'])
    du = _math(g, 'DIVIDE', du0, du_a.outputs['Result'])
    dv = _math(g, 'DIVIDE', _math(g, 'SUBTRACT', sep.outputs['Y'], FOG['cv']), FOG['av'])
    # 超椭圆：p>2 时四角淡得比椭圆少，原片右下直到画面边缘都还有层次
    pw = FOG.get('p', 2.0)
    r = _math(g, 'POWER', _math(g, 'ADD', _math(g, 'POWER', _math(g, 'ABSOLUTE', du), pw), _math(g, 'POWER', _math(g, 'ABSOLUTE', dv), pw)), 1.0 / pw)
    fade = g.nodes.new('ShaderNodeMapRange')
    fade.interpolation_type = 'SMOOTHSTEP'
    fade.inputs['From Min'].default_value = FOG['r0']
    fade.inputs['From Max'].default_value = FOG['r1']
    fade.inputs['To Min'].default_value = 0.0
    fade.inputs['To Max'].default_value = 1.0
    g.links.new(r, fade.inputs['Value'])
    info = g.nodes.new('ShaderNodeObjectInfo')
    fac = _math(g, 'MULTIPLY', _math(g, 'MULTIPLY', fade.outputs[0], lp.outputs['Is Camera Ray']), info.outputs['Object Index'])
    fac = _math(g, 'MULTIPLY', fac, _scene_attr(g, 'fog'))
    g.links.new(fac, out.inputs[0])
    return g


def _fogged(nt, shader_out, out_node):
    # 屏幕淡出只包在 Cycles 输出上
    fog = nt.nodes.new('ShaderNodeGroup')
    fog.node_tree = bpy.data.node_groups['FX_CameraFog']
    em = nt.nodes.new('ShaderNodeEmission')
    em.inputs['Color'].default_value = (*FOG_COLOR, 1)
    em.inputs['Strength'].default_value = 1.0
    mix = nt.nodes.new('ShaderNodeMixShader')
    nt.links.new(fog.outputs[0], mix.inputs[0])
    nt.links.new(shader_out, mix.inputs[1])
    nt.links.new(em.outputs[0], mix.inputs[2])
    nt.links.new(mix.outputs[0], out_node.inputs['Surface'])


def _preview_opaque(nt, out_eevee, color_socket=None, color=None, rough=0.5, metal=0.0):
    b = nt.nodes.new('ShaderNodeBsdfPrincipled')
    if color_socket is not None:
        nt.links.new(color_socket, b.inputs['Base Color'])
    elif color is not None:
        b.inputs['Base Color'].default_value = (*color, 1)
    b.inputs['Roughness'].default_value = rough
    b.inputs['Metallic'].default_value = metal
    nt.links.new(b.outputs[0], out_eevee.inputs['Surface'])
    return b


# ---------- 树脂 ----------
def _resin(name, emission=None, strength=0.0, base=None):
    m, nt = _reset(name)
    oc, oe = _outputs(nt)
    clarity = _scene_attr(nt, 'clarity')
    mask_node = nt.nodes.new('ShaderNodeAttribute')
    mask_node.attribute_type = 'GEOMETRY'
    mask_node.attribute_name = 'cst_line'
    mask = mask_node.outputs['Fac']

    b = nt.nodes.new('ShaderNodeBsdfPrincipled')
    b.inputs['IOR'].default_value = RESIN['ior']
    rough_body = _map(nt, clarity, 0.0, 1.0, RESIN['rough_frost'], RESIN['rough_clear'])

    # 只有清晰态的刻线才显形：line = mask × clarity。深色坑壁（斜线条、竖标）任何状态都显形
    dark_node = nt.nodes.new('ShaderNodeAttribute')
    dark_node.attribute_type = 'GEOMETRY'
    dark_node.attribute_name = 'cst_dark'
    dark = dark_node.outputs['Fac']
    dark_amt = _math(nt, 'MULTIPLY', dark, _map(nt, clarity, 0.0, 1.0, LINE['pit_frost_amount'], 1.0))
    geo0 = nt.nodes.new('ShaderNodeNewGeometry')
    nz = nt.nodes.new('ShaderNodeSeparateXYZ')
    nt.links.new(geo0.outputs['True Normal'], nz.inputs[0])
    wall = _math(nt, 'MAXIMUM', _map(nt, nz.outputs['Z'], LINE['down_full'], LINE['down_none'], 1.0, 0.0), LINE['wall_min'])
    line = _math(nt, 'MAXIMUM', _math(nt, 'MULTIPLY', _math(nt, 'MULTIPLY', _math(nt, 'MULTIPLY', mask, clarity), wall), LINE['strength']), dark_amt)

    # 磨砂态刻线面的法线回到盒面法线（-Y），槽就看不出来了。线面的朝向都在盒面内，所以可以这样
    geo = nt.nodes.new('ShaderNodeNewGeometry')
    flat_sign = _map(nt, geo.outputs['Backfacing'], 0.0, 1.0, -1.0, 1.0)
    flat = nt.nodes.new('ShaderNodeCombineXYZ')
    nt.links.new(flat_sign, flat.inputs['Y'])
    keep_true = _math(nt, 'MULTIPLY', clarity, _math(nt, 'MAXIMUM', wall, LINE['highlight']))
    # 磨砂态也留一点真法线：原片 31s 能隐约看到内面板轮廓
    keep_true = _math(nt, 'MAXIMUM', keep_true, LINE['frost_true'])
    use_flat = _math(nt, 'MULTIPLY', mask, _math(nt, 'SUBTRACT', 1.0, keep_true))
    use_flat = _math(nt, 'MAXIMUM', use_flat, _math(nt, 'MULTIPLY', dark, _math(nt, 'SUBTRACT', 1.0, clarity)))
    nmix = nt.nodes.new('ShaderNodeMix')
    nmix.data_type = 'VECTOR'
    nt.links.new(use_flat, nmix.inputs['Factor'])
    nt.links.new(geo.outputs['Normal'], nmix.inputs[4])
    nt.links.new(flat.outputs[0], nmix.inputs[5])
    norm = nt.nodes.new('ShaderNodeVectorMath')
    norm.operation = 'NORMALIZE'
    nt.links.new(nmix.outputs[1], norm.inputs[0])
    nt.links.new(norm.outputs[0], b.inputs['Normal'])

    # 深线和坑壁的颜色
    pit = nt.nodes.new('ShaderNodeMix')
    pit.data_type = 'RGBA'
    nt.links.new(clarity, pit.inputs['Factor'])
    pit.inputs['A'].default_value = (*LINE['pit_frost'], 1)
    pit.inputs['B'].default_value = (*LINE['pit_clear'], 1)
    dcol = nt.nodes.new('ShaderNodeMix')
    dcol.data_type = 'RGBA'
    nt.links.new(dark, dcol.inputs['Factor'])
    dcol.inputs['A'].default_value = (*LINE['dark'], 1)
    nt.links.new(pit.outputs['Result'], dcol.inputs['B'])
    # 本体颜色：磨砂态是次表面反照率，清晰态换成很淡的透射色（透射色每过一个界面乘一次）
    bcol = nt.nodes.new('ShaderNodeMix')
    bcol.data_type = 'RGBA'
    nt.links.new(clarity, bcol.inputs['Factor'])
    bcol.inputs['A'].default_value = (*(base or RESIN['base']), 1)
    bcol.inputs['B'].default_value = (*RESIN['clear_tint'], 1)
    col = nt.nodes.new('ShaderNodeMix')
    col.data_type = 'RGBA'
    nt.links.new(line, col.inputs['Factor'])
    nt.links.new(bcol.outputs['Result'], col.inputs['A'])
    nt.links.new(dcol.outputs['Result'], col.inputs['B'])
    nt.links.new(col.outputs['Result'], b.inputs['Base Color'])
    nt.links.new(_math(nt, 'SUBTRACT', 1.0, line), b.inputs['Transmission Weight'])
    # 清晰态减弱界面反射：盒面和背景的亮度差主要来自这一项
    nt.links.new(_map(nt, clarity, 0.0, 1.0, 0.5, RESIN['spec_clear']), b.inputs['Specular IOR Level'])
    rmix = nt.nodes.new('ShaderNodeMix')
    rmix.data_type = 'FLOAT'
    nt.links.new(line, rmix.inputs['Factor'])
    nt.links.new(rough_body, rmix.inputs['A'])
    rmix.inputs['B'].default_value = LINE['rough']
    nt.links.new(rmix.outputs['Result'], b.inputs['Roughness'])

    if emission is not None:
        b.inputs['Emission Color'].default_value = (*emission, 1)
        b.inputs['Emission Strength'].default_value = strength

    tc = nt.nodes.new('ShaderNodeTexCoord')
    sep = nt.nodes.new('ShaderNodeSeparateXYZ')
    nt.links.new(tc.outputs['Object'], sep.inputs[0])
    # 散射层：只在磨砂态出现。透射层和它分开，透射层保持近中性，暖色放在散射的反照率上
    scol = nt.nodes.new('ShaderNodeMix')
    scol.data_type = 'RGBA'
    nt.links.new(line, scol.inputs['Factor'])
    scol.inputs['A'].default_value = (*RESIN['scatter_base'], 1)
    nt.links.new(dcol.outputs['Result'], scol.inputs['B'])
    sd = nt.nodes.new('ShaderNodeBsdfDiffuse')
    st = nt.nodes.new('ShaderNodeBsdfTranslucent')
    nt.links.new(scol.outputs['Result'], sd.inputs['Color'])
    nt.links.new(scol.outputs['Result'], st.inputs['Color'])
    nt.links.new(norm.outputs[0], sd.inputs['Normal'])
    nt.links.new(norm.outputs[0], st.inputs['Normal'])
    sc = nt.nodes.new('ShaderNodeMixShader')
    sc.inputs[0].default_value = RESIN['scatter_through']
    nt.links.new(sd.outputs[0], sc.inputs[1])
    nt.links.new(st.outputs[0], sc.inputs[2])
    layer = nt.nodes.new('ShaderNodeMixShader')
    edge_node = nt.nodes.new('ShaderNodeAttribute')
    edge_node.attribute_type = 'GEOMETRY'
    edge_node.attribute_name = 'cst_edge'
    # 端面亮条，见 RESIN['edge_band']。物体坐标 y = (75 − h) / 600，同一个配方用于所有盒子
    eb = RESIN['edge_band']
    def _y(h):
        return (75.0 - h) / 600.0
    def _step(y0, y1, a, b):
        n = nt.nodes.new('ShaderNodeMapRange')
        n.interpolation_type = 'SMOOTHSTEP'
        n.inputs['From Min'].default_value = y0
        n.inputs['From Max'].default_value = y1
        n.inputs['To Min'].default_value = a
        n.inputs['To Max'].default_value = b
        nt.links.new(sep.outputs['Y'], n.inputs['Value'])
        return n.outputs[0]
    edge_band = _math(nt, 'MULTIPLY', _step(_y(eb['h1'] + eb['soft']), _y(eb['h1'] - eb['soft']), 0.0, 1.0), _step(_y(eb['h0'] + eb['soft']), _y(eb['h0'] - eb['soft']), 1.0, 0.0))
    edge_amt = _math(nt, 'MULTIPLY', RESIN['edge_scatter'], _math(nt, 'ADD', 1.0, _math(nt, 'MULTIPLY', eb['gain'], edge_band)))
    # y = 2000 − z·600
    er = nt.nodes.new('ShaderNodeMapRange')
    er.interpolation_type = 'SMOOTHSTEP'
    er.inputs['From Min'].default_value = (2000.0 - RESIN['edge_ramp_y'][1]) / 600.0
    er.inputs['From Max'].default_value = (2000.0 - RESIN['edge_ramp_y'][0]) / 600.0
    er.inputs['To Min'].default_value = 1.0
    er.inputs['To Max'].default_value = 0.0
    nt.links.new(sep.outputs['Z'], er.inputs['Value'])
    edge_amt = _math(nt, 'MULTIPLY', edge_amt, er.outputs[0])
    edge_amt = _math(nt, 'MULTIPLY', edge_amt, _scene_attr(nt, 'fog'))
    edge_mix = nt.nodes.new('ShaderNodeMix')
    edge_mix.data_type = 'FLOAT'
    edge_mix.clamp_factor = True
    nt.links.new(edge_node.outputs['Fac'], edge_mix.inputs['Factor'])
    edge_mix.inputs['A'].default_value = 1.0 - RESIN['trans_frost']
    nt.links.new(edge_amt, edge_mix.inputs['B'])
    scatter_frost = edge_mix.outputs['Result']
    nt.links.new(_math(nt, 'MULTIPLY', scatter_frost, _math(nt, 'SUBTRACT', 1.0, clarity)), layer.inputs[0])
    nt.links.new(b.outputs[0], layer.inputs[1])
    nt.links.new(sc.outputs[0], layer.inputs[2])
    # 内腔的壁直接透过去，否则折射和全反射把腔壁画出来。原片看不到腔壁，内面板的线是盒面上的刻线
    flat_node = nt.nodes.new('ShaderNodeAttribute')
    flat_node.attribute_type = 'GEOMETRY'
    flat_node.attribute_name = 'cst_flat'
    wall_clear = nt.nodes.new('ShaderNodeBsdfTransparent')
    wall_t = _map(nt, _scene_attr(nt, 'fog'), 0.0, 1.0, 1.0, RESIN['wall_through'])
    wall_tc = nt.nodes.new('ShaderNodeCombineColor')
    nt.links.new(wall_t, wall_tc.inputs[0])
    nt.links.new(wall_t, wall_tc.inputs[1])
    nt.links.new(wall_t, wall_tc.inputs[2])
    wall_col = nt.nodes.new('ShaderNodeMix')
    wall_col.data_type = 'RGBA'
    nt.links.new(wall_tc.outputs[0], wall_col.inputs['A'])
    wall_col.inputs['B'].default_value = (*LINE['pit_through'], 1)
    nt.links.new(wall_col.outputs['Result'], wall_clear.inputs['Color'])
    walls = nt.nodes.new('ShaderNodeMixShader')
    ceil_node = nt.nodes.new('ShaderNodeAttribute')
    ceil_node.attribute_type = 'GEOMETRY'
    ceil_node.attribute_name = 'cst_ceil'
    # 磨砂态深线和坑壁直接透过去再染色：线的形状就是槽口的形状，斜看时读成粗条，不被磨砂糊掉，也没有多余界面带来的暗晕。
    # 斜线条的顶边短横和下半段在磨砂态看不到（pit_gaps，原片 28、31s 只有上半截粗条和底部一排小点）
    hide = _math(nt, 'MULTIPLY', dark, _math(nt, 'SUBTRACT', 1.0, clarity))
    if LINE.get('pit_hide', 1.0) != 1.0:
        hide = _math(nt, 'MULTIPLY', hide, LINE['pit_hide'])
    y_pc = _math(nt, 'SUBTRACT', 2000.0, _math(nt, 'MULTIPLY', sep.outputs['Z'], 600.0))
    pit_show = 1.0
    for g0, g1 in LINE['pit_gaps']:
        inside = _math(nt, 'MULTIPLY', _map(nt, y_pc, g0, g0 + 3.0, 0.0, 1.0), _map(nt, y_pc, g1 - 3.0, g1, 1.0, 0.0))
        pit_show = _math(nt, 'MULTIPLY', pit_show, _math(nt, 'SUBTRACT', 1.0, inside))
    pit_amt = _math(nt, 'MULTIPLY', hide, pit_show)
    nt.links.new(_math(nt, 'MAXIMUM', flat_node.outputs['Fac'], hide), walls.inputs[0])
    nt.links.new(pit_amt, wall_col.inputs['Factor'])
    nt.links.new(layer.outputs[0], walls.inputs[1])
    nt.links.new(wall_clear.outputs[0], walls.inputs[2])

    _fogged(nt, walls.outputs[0], oc)

    # 体积只给吸收。同一网格只能有一个体积着色器，否则光线穿出时体积栈对不上，这也是不用第二个材质画刻线的原因
    ab = nt.nodes.new('ShaderNodeVolumeAbsorption')
    ab.inputs['Color'].default_value = (*RESIN['absorb_color'], 1)
    ab_info = nt.nodes.new('ShaderNodeObjectInfo')
    absorb_frost = _map(nt, ab_info.outputs['Object Index'], 0.0, 1.0, RESIN['absorb'], RESIN['absorb_shot'])
    ab_mix = nt.nodes.new('ShaderNodeMix')
    ab_mix.data_type = 'FLOAT'
    nt.links.new(clarity, ab_mix.inputs['Factor'])
    nt.links.new(absorb_frost, ab_mix.inputs['A'])
    ab_mix.inputs['B'].default_value = RESIN['absorb_clear']
    nt.links.new(ab_mix.outputs['Result'], ab.inputs['Density'])
    vsc = nt.nodes.new('ShaderNodeVolumeScatter')
    vsc.inputs['Color'].default_value = (*RESIN['scatter_color'], 1)
    vsc.inputs['Anisotropy'].default_value = RESIN['scatter_g']
    scatter_frost = _map(nt, ab_info.outputs['Object Index'], 0.0, 1.0, RESIN['scatter'], RESIN['scatter_shot'])
    sc_mix = nt.nodes.new('ShaderNodeMix')
    sc_mix.data_type = 'FLOAT'
    nt.links.new(clarity, sc_mix.inputs['Factor'])
    nt.links.new(scatter_frost, sc_mix.inputs['A'])
    sc_mix.inputs['B'].default_value = 0.0
    nt.links.new(sc_mix.outputs['Result'], vsc.inputs['Density'])
    vadd = nt.nodes.new('ShaderNodeAddShader')
    nt.links.new(ab.outputs[0], vadd.inputs[0])
    nt.links.new(vsc.outputs[0], vadd.inputs[1])
    nt.links.new(vadd.outputs[0], oc.inputs['Volume'])

    # 预览：半透明奶白；清晰态更透；刻线加深
    pv = nt.nodes.new('ShaderNodeBsdfPrincipled')
    pc = nt.nodes.new('ShaderNodeMix')
    pc.data_type = 'RGBA'
    nt.links.new(mask, pc.inputs['Factor'])
    pc.inputs['A'].default_value = (0.95, 0.93, 0.90, 1)
    pc.inputs['B'].default_value = (0.42, 0.36, 0.30, 1)
    nt.links.new(pc.outputs['Result'], pv.inputs['Base Color'])
    pv.inputs['Roughness'].default_value = 0.35
    alpha_body = _map(nt, clarity, 0.0, 1.0, 0.28, 0.10)
    amix = nt.nodes.new('ShaderNodeMix')
    amix.data_type = 'FLOAT'
    nt.links.new(mask, amix.inputs['Factor'])
    nt.links.new(alpha_body, amix.inputs['A'])
    amix.inputs['B'].default_value = 0.85
    nt.links.new(amix.outputs['Result'], pv.inputs['Alpha'])
    # 磨砂态直接显示烘好的正面图：EEVEE 的半透明做不出粗糙折射。按物体坐标贴，clarity 增大时淡回半透明
    uv = nt.nodes.new('ShaderNodeCombineXYZ')
    nt.links.new(_map_linear(nt, sep.outputs['X'], -2.5, 2.5, 0.0, 1.0), uv.inputs['X'])
    nt.links.new(_map_linear(nt, sep.outputs['Z'], 0.0, 10.0 / 3.0, 0.0, 1.0), uv.inputs['Y'])
    fem = nt.nodes.new('ShaderNodeEmission')
    fem.inputs['Color'].default_value = (0.86, 0.83, 0.80, 1)
    if os.path.exists(FROST_PREVIEW_PATH):
        img = bpy.data.images.load(FROST_PREVIEW_PATH, check_existing=True)
        img.reload()
        ftex = nt.nodes.new('ShaderNodeTexImage')
        ftex.image = img
        ftex.extension = 'EXTEND'
        nt.links.new(uv.outputs[0], ftex.inputs['Vector'])
        nt.links.new(ftex.outputs['Color'], fem.inputs['Color'])
    pmix = nt.nodes.new('ShaderNodeMixShader')
    nt.links.new(clarity, pmix.inputs[0])
    nt.links.new(fem.outputs[0], pmix.inputs[1])
    nt.links.new(pv.outputs[0], pmix.inputs[2])
    # 磨砂态内腔的面在预览里透明、背面剔除，否则这些面按物体坐标贴的图会盖在正面上
    ptr = nt.nodes.new('ShaderNodeBsdfTransparent')
    pmix2 = nt.nodes.new('ShaderNodeMixShader')
    nt.links.new(_math(nt, 'MULTIPLY', _math(nt, 'MAXIMUM', flat_node.outputs['Fac'], ceil_node.outputs['Fac']), _math(nt, 'SUBTRACT', 1.0, clarity)), pmix2.inputs[0])
    nt.links.new(pmix.outputs[0], pmix2.inputs[1])
    nt.links.new(ptr.outputs[0], pmix2.inputs[2])
    nt.links.new(pmix2.outputs[0], oe.inputs['Surface'])
    m.surface_render_method = 'BLENDED'
    m.use_transparency_overlap = True
    m.use_backface_culling = True
    m.diffuse_color = (0.93, 0.90, 0.86, 0.30)
    return m


def _by_world(nt, frost, shot, clear):
    # 按当前世界选颜色：Box 磨砂 frost，清晰态 clear，Shot_0026（fog=1）shot
    a = nt.nodes.new('ShaderNodeMix')
    a.data_type = 'RGBA'
    a.inputs['A'].default_value = (*frost, 1)
    a.inputs['B'].default_value = (*clear, 1)
    nt.links.new(_scene_attr(nt, 'clarity'), a.inputs['Factor'])
    b = nt.nodes.new('ShaderNodeMix')
    b.data_type = 'RGBA'
    nt.links.new(a.outputs['Result'], b.inputs['A'])
    b.inputs['B'].default_value = (*shot, 1)
    nt.links.new(_scene_attr(nt, 'fog'), b.inputs['Factor'])
    return b.outputs['Result']


def _opaque(name, color, rough=0.5, spec=0.5, viewport=None, color_shot=None, color_clear=None, side_shot=None):
    m, nt = _reset(name)
    oc, oe = _outputs(nt)
    b = nt.nodes.new('ShaderNodeBsdfPrincipled')
    b.inputs['Base Color'].default_value = (*color, 1)
    if color_shot:
        col = _by_world(nt, color, color_shot, color_clear)
        if side_shot is not None:
            # Shot_0026 里左右两个侧面压暗，见 BLOCK['side_shot']
            geo = nt.nodes.new('ShaderNodeNewGeometry')
            sn = nt.nodes.new('ShaderNodeSeparateXYZ')
            nt.links.new(geo.outputs['True Normal'], sn.inputs[0])
            side = _math(nt, 'MULTIPLY', _math(nt, 'GREATER_THAN', _math(nt, 'ABSOLUTE', sn.outputs['X']), 0.5), _scene_attr(nt, 'fog'))
            mc = nt.nodes.new('ShaderNodeMix')
            mc.data_type = 'RGBA'
            mc.blend_type = 'MULTIPLY'
            mc.clamp_result = True
            nt.links.new(side, mc.inputs['Factor'])
            nt.links.new(col, mc.inputs['A'])
            mc.inputs['B'].default_value = (side_shot, side_shot, side_shot, 1)
            col = mc.outputs['Result']
        nt.links.new(col, b.inputs['Base Color'])
    b.inputs['Roughness'].default_value = rough
    b.inputs['Specular IOR Level'].default_value = spec
    _fogged(nt, b.outputs[0], oc)
    _preview_opaque(nt, oe, color=color, rough=rough)
    m.surface_render_method = 'DITHERED'
    m.diffuse_color = (*(viewport or color), 1)
    return m


def _label():
    # 纯反照率的纸：不发光、不透光。逆光下它比透光的盖板暗，这是原片最明显的特征
    m, nt = _reset('M_Label')
    oc, oe = _outputs(nt)
    tex = nt.nodes.new('ShaderNodeTexImage')
    tex.image = bpy.data.images.load(LABEL_PATH, check_existing=True)
    df = nt.nodes.new('ShaderNodeBsdfDiffuse')
    mul = nt.nodes.new('ShaderNodeVectorMath')
    mul.operation = 'MULTIPLY'
    nt.links.new(tex.outputs['Color'], mul.inputs[0])
    nt.links.new(_by_world(nt, (1, 1, 1), LABEL_SHOT_TINT, LABEL_CLEAR_TINT), mul.inputs[1])
    nt.links.new(mul.outputs[0], df.inputs['Color'])
    _fogged(nt, df.outputs[0], oc)
    _preview_opaque(nt, oe, color_socket=tex.outputs['Color'], rough=0.55)
    m.surface_render_method = 'DITHERED'
    m.diffuse_color = (0.92, 0.91, 0.88, 1)
    return m


def _metal(name, color, rough):
    m, nt = _reset(name)
    oc, oe = _outputs(nt)
    b = nt.nodes.new('ShaderNodeBsdfPrincipled')
    b.inputs['Base Color'].default_value = (*color, 1)
    b.inputs['Metallic'].default_value = 1.0
    b.inputs['Roughness'].default_value = rough
    _fogged(nt, b.outputs[0], oc)
    _preview_opaque(nt, oe, color=color, rough=rough, metal=1.0)
    m.surface_render_method = 'DITHERED'
    m.diffuse_color = (*color, 1)
    return m


def _frost_gamma(nt, color_socket, gamma=None):
    g = nt.nodes.new('ShaderNodeGamma')
    nt.links.new(color_socket, g.inputs['Color'])
    nt.links.new(_map(nt, _scene_attr(nt, 'clarity'), 0.0, 1.0, FROST_T_GAMMA if gamma is None else gamma, 1.0), g.inputs['Gamma'])
    return g.outputs[0]


def _preview_film_color(nt, color_socket):
    # 预览里磨砂态看不到内部件（烘好的贴图里已经有了），清晰态是实测透射比
    mx = nt.nodes.new('ShaderNodeMix')
    mx.data_type = 'RGBA'
    nt.links.new(_scene_attr(nt, 'clarity'), mx.inputs['Factor'])
    mx.inputs['A'].default_value = (1, 1, 1, 1)
    nt.links.new(color_socket, mx.inputs['B'])
    return mx.outputs['Result']


def _film():
    # 卷盘、薄膜、细线：只衰减、不散射、不折射，像 X 光片。透射色放在物体颜色上，一个材质够用
    m, nt = _reset('M_Film')
    oc, oe = _outputs(nt)
    info = nt.nodes.new('ShaderNodeObjectInfo')
    tr = nt.nodes.new('ShaderNodeBsdfTransparent')
    nt.links.new(_frost_gamma(nt, info.outputs['Color'], FROST_FILM_GAMMA), tr.inputs['Color'])
    _fogged(nt, tr.outputs[0], oc)
    tre = nt.nodes.new('ShaderNodeBsdfTransparent')
    nt.links.new(_preview_film_color(nt, info.outputs['Color']), tre.inputs['Color'])
    nt.links.new(tre.outputs[0], oe.inputs['Surface'])
    m.surface_render_method = 'BLENDED'
    m.use_transparency_overlap = True
    m.diffuse_color = (0.6, 0.6, 0.6, 0.45)
    return m


def _reel_film(name='M_ReelFilm', gamma=None):
    # 卷盘：透射比在顶点色 cst_T 上（实测），只衰减，不散射。gamma（数或输出口）只有动画里的小卷盘用（reel_film_small）
    m, nt = _reset(name)
    oc, oe = _outputs(nt)
    attr = nt.nodes.new('ShaderNodeVertexColor')
    attr.layer_name = 'cst_T'
    tr = nt.nodes.new('ShaderNodeBsdfTransparent')
    nt.links.new(_frost_gamma(nt, attr.outputs['Color'], gamma), tr.inputs['Color'])
    _fogged(nt, tr.outputs[0], oc)
    tre = nt.nodes.new('ShaderNodeBsdfTransparent')
    nt.links.new(_preview_film_color(nt, attr.outputs['Color']), tre.inputs['Color'])
    nt.links.new(tre.outputs[0], oe.inputs['Surface'])
    m.surface_render_method = 'BLENDED'
    m.use_transparency_overlap = True
    m.diffuse_color = (0.6, 0.6, 0.6, 0.45)
    return m


def _letter():
    # 浮雕字：清晰态是朝光亮、背光暗的细线；磨砂态几乎透明，只留一点点
    m, nt = _reset('M_Letter')
    oc, oe = _outputs(nt)
    clarity = _scene_attr(nt, 'clarity')
    geo = nt.nodes.new('ShaderNodeNewGeometry')
    d = nt.nodes.new('ShaderNodeVectorMath')
    d.operation = 'DOT_PRODUCT'
    d.inputs[1].default_value = LETTER['light_dir']
    nt.links.new(geo.outputs['True Normal'], d.inputs[0])
    relief = _map(nt, d.outputs['Value'], -0.5, 0.5, 0.0, 1.0)
    lcol = nt.nodes.new('ShaderNodeMix')
    lcol.data_type = 'RGBA'
    nt.links.new(relief, lcol.inputs['Factor'])
    lcol.inputs['A'].default_value = (*LETTER['dark'], 1)
    lcol.inputs['B'].default_value = (*LETTER['light'], 1)
    df = nt.nodes.new('ShaderNodeBsdfDiffuse')
    nt.links.new(lcol.outputs['Result'], df.inputs['Color'])
    tr = nt.nodes.new('ShaderNodeBsdfTransparent')
    mix = nt.nodes.new('ShaderNodeMixShader')
    nt.links.new(_map(nt, clarity, 0.0, 1.0, LETTER['frost'], 1.0), mix.inputs[0])
    nt.links.new(tr.outputs[0], mix.inputs[1])
    nt.links.new(df.outputs[0], mix.inputs[2])
    _fogged(nt, mix.outputs[0], oc)
    pl = nt.nodes.new('ShaderNodeBsdfPrincipled')
    pl.inputs['Base Color'].default_value = (0.45, 0.40, 0.34, 1)
    pl.inputs['Roughness'].default_value = 0.5
    ptr = nt.nodes.new('ShaderNodeBsdfTransparent')
    pmx = nt.nodes.new('ShaderNodeMixShader')
    nt.links.new(clarity, pmx.inputs[0])
    nt.links.new(ptr.outputs[0], pmx.inputs[1])
    nt.links.new(pl.outputs[0], pmx.inputs[2])
    nt.links.new(pmx.outputs[0], oe.inputs['Surface'])
    m.surface_render_method = 'BLENDED'
    m.diffuse_color = (0.55, 0.50, 0.44, 1)
    return m


def _gold_sheet(name, ramp_z=None):
    # 发光面：透明 + 只朝法线一侧发光。光线穿过它不受影响；相机光线第一下先打到盒子，所以看不到它本身
    m, nt = _reset(name)
    oc, oe = _outputs(nt)
    geo = nt.nodes.new('ShaderNodeNewGeometry')
    level = _math(nt, 'MULTIPLY', GOLD['strength'], _math(nt, 'SUBTRACT', 1.0, geo.outputs['Backfacing']))
    if ramp_z:
        sep = nt.nodes.new('ShaderNodeSeparateXYZ')
        nt.links.new(geo.outputs['Position'], sep.inputs[0])
        ramp = nt.nodes.new('ShaderNodeMapRange')
        ramp.interpolation_type = 'SMOOTHSTEP'
        ramp.inputs['From Min'].default_value = ramp_z[0]
        ramp.inputs['From Max'].default_value = ramp_z[1]
        ramp.inputs['To Min'].default_value = 1.0
        ramp.inputs['To Max'].default_value = 0.0
        nt.links.new(sep.outputs['Z'], ramp.inputs['Value'])
        level = _math(nt, 'MULTIPLY', level, ramp.outputs[0])
    em = nt.nodes.new('ShaderNodeEmission')
    em.inputs['Color'].default_value = (*GOLD['color'], 1)
    nt.links.new(level, em.inputs['Strength'])
    tr = nt.nodes.new('ShaderNodeBsdfTransparent')
    add = nt.nodes.new('ShaderNodeAddShader')
    nt.links.new(em.outputs[0], add.inputs[0])
    nt.links.new(tr.outputs[0], add.inputs[1])
    nt.links.new(add.outputs[0], oc.inputs['Surface'])
    # 预览里不画：盒子在 Material Preview 里半透明，会看到一片亮面
    tre = nt.nodes.new('ShaderNodeBsdfTransparent')
    nt.links.new(tre.outputs[0], oe.inputs['Surface'])
    m.surface_render_method = 'BLENDED'
    return m


def slot_sheet_material(slot):
    # 槽里的片光：透明 + 只有背面发光（亮度 × 上沿渐变 × Backfacing）。build_all 不建它，只有排布要的时候才进内存
    m, nt = _reset('M_SlotSheet')
    oc, oe = _outputs(nt)
    geo = nt.nodes.new('ShaderNodeNewGeometry')
    sep = nt.nodes.new('ShaderNodeSeparateXYZ')
    nt.links.new(geo.outputs['Position'], sep.inputs[0])
    ramp = nt.nodes.new('ShaderNodeMapRange')
    ramp.interpolation_type = 'SMOOTHSTEP'
    ramp.inputs['From Min'].default_value = GOLD['pulled_ramp_z'][0]
    ramp.inputs['From Max'].default_value = GOLD['pulled_ramp_z'][1]
    ramp.inputs['To Min'].default_value = 1.0
    ramp.inputs['To Max'].default_value = 0.0
    nt.links.new(sep.outputs['Z'], ramp.inputs['Value'])
    level = _math(nt, 'MULTIPLY', _math(nt, 'MULTIPLY', slot['strength'], geo.outputs['Backfacing']), ramp.outputs[0])
    em = nt.nodes.new('ShaderNodeEmission')
    em.inputs['Color'].default_value = (*slot['color'], 1)
    nt.links.new(level, em.inputs['Strength'])
    tr = nt.nodes.new('ShaderNodeBsdfTransparent')
    add = nt.nodes.new('ShaderNodeAddShader')
    nt.links.new(em.outputs[0], add.inputs[0])
    nt.links.new(tr.outputs[0], add.inputs[1])
    nt.links.new(add.outputs[0], oc.inputs['Surface'])
    tre = nt.nodes.new('ShaderNodeBsdfTransparent')
    nt.links.new(tre.outputs[0], oe.inputs['Surface'])
    m.surface_render_method = 'BLENDED'
    return m


def apply_pulled_motion(overrides):
    # 动画的抽出盒：改这几个数再 build_all。只在这个进程的内存里。absorb 只作用于物体索引 0（抽出盒），阵列用 absorb_shot
    global FROST_T_GAMMA
    values = dict(PULLED_MOTION, **overrides)
    FROST_T_GAMMA = values['frost_t_gamma']
    RESIN['absorb'] = values['absorb']
    LINE['pit_hide'] = values['pit_hide']
    print('抽出盒材质（动画）：', values, flush=True)
    return values


def reel_film_small(values, center, units_per_pc):
    # 动画里的小卷盘：指数随半径变。center 是卷盘中心（物体坐标），半径按物体坐标算，不跟高度走
    m = _reel_film('M_ReelFilmSmall', values['small_reel_gamma'])
    nt = m.node_tree
    tc = nt.nodes.new('ShaderNodeTexCoord')
    sub = nt.nodes.new('ShaderNodeVectorMath')
    sub.operation = 'SUBTRACT'
    nt.links.new(tc.outputs['Object'], sub.inputs[0])
    sub.inputs[1].default_value = center
    length = nt.nodes.new('ShaderNodeVectorMath')
    length.operation = 'LENGTH'
    nt.links.new(sub.outputs[0], length.inputs[0])
    r0, r1 = values['small_reel_inner_r']
    ramp = nt.nodes.new('ShaderNodeMapRange')
    ramp.interpolation_type = 'SMOOTHSTEP'
    ramp.inputs['From Min'].default_value = r0 * units_per_pc
    ramp.inputs['From Max'].default_value = r1 * units_per_pc
    ramp.inputs['To Min'].default_value = values['small_reel_inner_gamma']
    ramp.inputs['To Max'].default_value = values['small_reel_gamma']
    nt.links.new(length.outputs['Value'], ramp.inputs['Value'])
    gamma = next(n for n in nt.nodes if n.type == 'GAMMA')
    nt.links.new(ramp.outputs[0], gamma.inputs['Gamma'])
    # 内圈的染色：比例随半径从 1 到 0，乘在透射比上
    amount = nt.nodes.new('ShaderNodeMapRange')
    amount.interpolation_type = 'SMOOTHSTEP'
    amount.inputs['From Min'].default_value = r0 * units_per_pc
    amount.inputs['From Max'].default_value = r1 * units_per_pc
    amount.inputs['To Min'].default_value = 1.0
    amount.inputs['To Max'].default_value = 0.0
    nt.links.new(length.outputs['Value'], amount.inputs['Value'])
    tinted = nt.nodes.new('ShaderNodeMix')
    tinted.data_type = 'RGBA'
    tinted.blend_type = 'MULTIPLY'
    nt.links.new(amount.outputs[0], tinted.inputs['Factor'])
    transmit = next(n for n in nt.nodes if n.type == 'VERTEX_COLOR')
    nt.links.new(transmit.outputs['Color'], tinted.inputs['A'])
    tinted.inputs['B'].default_value = (*values['small_reel_inner_tint'], 1)
    nt.links.new(tinted.outputs['Result'], gamma.inputs['Color'])
    return m


def paper_material():
    # 不透光的纸，反照率和 M_Label 的纸一样（Shot_0026 的世界）。只用来烘这张纸被照成什么颜色（bake_shot.py --paper）
    m, nt = _reset('M_SlotPaper')
    oc, oe = _outputs(nt)
    df = nt.nodes.new('ShaderNodeBsdfDiffuse')
    df.inputs['Color'].default_value = (*[min(p * t, 1.0) for p, t in zip(LABEL_PAPER, LABEL_SHOT_TINT)], 1)
    nt.links.new(df.outputs[0], oc.inputs['Surface'])
    tex = nt.nodes.new('ShaderNodeTexImage')
    nt.nodes.active = tex
    return m, tex


def _floor_light():
    # 阵列下方的地面：相机看不见，强度 0 时只挡光
    m, nt = _reset('M_FloorLight')
    oc = nt.nodes.new('ShaderNodeOutputMaterial')
    em = nt.nodes.new('ShaderNodeEmission')
    em.inputs['Color'].default_value = (*FLOOR_LIGHT['color'], 1)
    em.inputs['Strength'].default_value = FLOOR_LIGHT['strength']
    nt.links.new(em.outputs[0], oc.inputs['Surface'])
    return m


# ---------- 总入口 ----------
def build_all():
    _fog_group()
    M = {}
    M['resin'] = _resin('M_Resin')
    M['gold_sheet'] = _gold_sheet('M_GoldSheet')
    M['gold_sheet_pulled'] = _gold_sheet('M_GoldSheetPulled', GOLD['pulled_ramp_z'])
    M['block'] = _opaque('M_Block', BLOCK['color'], BLOCK['rough'], BLOCK['spec'], color_shot=BLOCK['color_shot'], color_clear=BLOCK['color_clear'], side_shot=BLOCK['side_shot'])
    M['label'] = _label()
    M['screw'] = _metal('M_Screw', (0.93, 0.93, 0.95), 0.22)
    M['screw_slot'] = _metal('M_ScrewSlot', (0.42, 0.42, 0.45), 0.4)
    M['film'] = _film()
    M['reel_film'] = _reel_film()
    M['letter'] = _letter()
    M['reel_white'] = _opaque('M_ReelWhite', (0.86, 0.85, 0.83), 0.4)
    M['floor_light'] = _floor_light()
    return M
