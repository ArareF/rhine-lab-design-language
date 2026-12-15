// 磨砂树脂·透光版（P0-A2）：逆光下光从内部透出、档案盒之间真的互相透光的奶白暖色树脂。见 docs/GLASS.md §4.1。
// 要点：
//   1. 自定义 light()：带色的宽包裹漫反射 + 快速次表面透射（前向散射瓣 + 漫透射），透射量受缝隙遮蔽控制；
//      GGX 高光自己算（写了 light() 以后内置高光不再计算）。
//   2. 缝隙遮蔽：档案盒成排竖立时，越往缝隙深处照进来的光越少，按局部高度解析估算。
//   3. 真透光：逐帧变化的抖动透明（不是 alpha hash），视口必须开 TAA 把它积分成平滑的半透明；
//      阴影也跟着抖动，所以档案盒投下的是半透明的影子。face_alpha = 1 时完全不透明，不需要 TAA。
// 光照里的 ALBEDO 由引擎在 light() 之后再乘，DIFFUSE_LIGHT 不含反照率；LIGHT_COLOR 已乘 PI，Lambert 要除以 PI。
// AreaLight3D 在 light() 里照常可用：同一公式的 Lambert 和内置结果相差 1%–3%（lab/tests/area_light_probe）。
//
// 下面几组（端面、端面导光、发光条、屏幕淡出）默认全关，是 00:26 阵列用的（docs/lab-notes/cassette-godot.md 第 5 步）：
// 通透感来自光从端面进到板里，Godot 没有真透射，用按局部位置算的发光表达。
// 用到的数据：顶点色 COLOR.b 标记左右端面（tools/blender/export_glb.py 烘的；没有顶点色的网格 COLOR 是白的，要把 end_strength 留 0）；
// MultiMesh 的 INSTANCE_CUSTOM = (k, 排号, 发光条强度, 0)，ArchiveArray 写的。
shader_type spatial;
render_mode specular_schlick_ggx;

#include "res://addons/vitrine/shaders/include/vt_tone.gdshaderinc"

group_uniforms gradient;
// 顶部（受光处）和底部（深处）的反照率，按局部 y 渐变
uniform vec4 top_color : source_color = vec4(0.8, 0.74, 0.69, 1.0);
uniform vec4 bottom_color : source_color = vec4(0.6, 0.5, 0.42, 1.0);
uniform float gradient_bottom = 0.0;
uniform float gradient_top = 1.0;
// 渐变曲线：>1 时亮部集中在顶端
uniform float gradient_curve : hint_range(0.2, 6.0) = 1.0;

group_uniforms surface;
uniform float roughness : hint_range(0.0, 1.0) = 0.55;
// 只影响环境反射（天空里的柔光箱）；灯光高光在 light() 里按非金属 F0 = 0.04 算
uniform float specular : hint_range(0.0, 1.0) = 0.4;

group_uniforms translucency;
// 屏幕空间次表面强度（柔化明暗）
uniform float sss_strength : hint_range(0.0, 1.0) = 0.85;
// 包裹：明暗交界往背光侧推，推过去的部分染成 wrap_color（树脂里散射后偏暖）
uniform float wrap : hint_range(0.0, 2.0) = 0.6;
uniform vec4 wrap_color : source_color = vec4(0.95, 0.82, 0.72, 1.0);
// 透射色：光穿过树脂后的颜色
uniform vec4 transmit_color : source_color = vec4(1.0, 0.88, 0.78, 1.0);
// 前向散射瓣：pow(saturate(dot(V, -(L + N·distortion))), power) × scale，视线迎着光看穿物体时最亮
uniform float forward_scale = 1.0;
uniform float forward_power = 3.0;
uniform float forward_distortion = 0.3;
// 漫透射：背面受的光按 max(-N·L, 0) 从正面透出来（磨砂板像柔光纸）
uniform float diffuse_transmission = 1.0;
// 厚度因子：法线越偏离盒面（倒角、顶边）越薄、透得越多，最多多透 edge_thinning 倍
uniform float edge_thinning : hint_range(0.0, 2.0) = 0.5;

group_uniforms see_through;
// 正对视线时的不透明度，斜看时按 Beer–Lambert 路径变长：alpha = 1 - (1 - face_alpha)^(1 / |N·V|)。
// < 1 时用逐帧抖动做真透明，视口必须开 TAA；太低（< 0.8）会像透明玻璃片，后面盒子的棱看得一清二楚
uniform float face_alpha : hint_range(0.0, 1.0) = 1.0;

group_uniforms gap_occlusion;
// 缝隙遮蔽：局部 y 在 gap_top 以上不遮蔽，往下经过 gap_depth 降到 1 - gap_occlusion。
// 同时作用于环境光（AO）和直射光、透射光（在 light() 里乘）
uniform float gap_occlusion : hint_range(0.0, 1.0) = 0.0;
uniform float gap_top = 3.7;
uniform float gap_depth = 0.6;
// 衰减曲线：>1 时遮蔽集中在深处，盒面大部分保持明亮，只在缝底收成一条暗线
uniform float gap_curve : hint_range(0.2, 4.0) = 1.0;

group_uniforms end_face;
// 端面（COLOR.b）的剖面是确定的，直接按原片的显示值给（cassette-model.md §6「端面沿 y」），不用噪波。
// 沿 y：顶带暗，往下亮，从 end_ramp_y.x 到 end_ramp_y.y（PC）。沿 k：|k| 越大越暗，从 near（k=±1）衰减到 far，长度按两侧分开。
// 沿 h：h 在 end_band_h 内亮一条（乘 1 + end_band_gain），到接缝一步降回去，前半层是平的。
uniform float end_strength : hint_range(0.0, 1.0) = 0.0;
uniform vec4 end_top_near : source_color = vec4(0.8, 0.74, 0.68, 1.0);
uniform vec4 end_top_far : source_color = vec4(0.65, 0.58, 0.5, 1.0);
uniform vec4 end_bottom_near : source_color = vec4(0.96, 0.94, 0.9, 1.0);
uniform vec4 end_bottom_far : source_color = vec4(0.7, 0.62, 0.53, 1.0);
uniform vec2 end_ramp_y = vec2(100.0, 480.0);
uniform float end_k_length_near = 3.0;
uniform float end_k_length_far = 5.0;
uniform vec2 end_band_h = vec2(42.0, 72.0);
uniform float end_band_soft = 3.0;
uniform float end_band_gain = 0.0;

group_uniforms layers;
// 主光从盒背水平打来，要穿过身后的盒子：有光处几乎是白的，暖色来自光走过的层数。
// 阵列是以抽出盒为顶点的 V 形，每隔一块低 layer_step（PC）。片元身后的层数 n = y_pc / layer_step + layer_k_weight × max(k, 0)：
// k<0 一侧身后的盒子更低，顶部直接见光；k>0 一侧身后都是更高的盒子。透射乘 layer_tint^n，每个通道各自衰减。1 表示不算层数
uniform vec3 layer_tint = vec3(1.0);
uniform float layer_step = 97.3;
uniform float layer_k_weight = 2.0;
// k<0 一侧朝上的面直接见到主光（身后的盒子更低），也接穿过盒子的光（水平的主光照不到它，靠树脂里的散射）。k>0 一侧被身后更高的盒子挡住
uniform float transmit_top = 0.0;
// 朝上的面看得到整片天，没有缝隙遮蔽，反射的也不是相邻盒子的暖光，颜色单独给。strength 0 表示不单独给
uniform float top_face_strength : hint_range(0.0, 1.0) = 0.0;
uniform vec4 top_face_color : source_color = vec4(0.8, 0.72, 0.66, 1.0);
// 顶带是实心的，光程长，受光乘 band_gain；内腔从 band_y.x 到 band_y.y 过渡（PC）。板面上隐约看到这条分界，才读得出盒子里面是空的
uniform float band_gain = 1.0;
uniform vec2 band_y = vec2(190.0, 250.0);

group_uniforms flat_faces;
// 不透明件（方块）：不走光照，按原片的显示值给。正面、朝上的面分开，左右侧面乘 flat_side_gain。0 表示走光照
uniform float flat_strength : hint_range(0.0, 1.0) = 0.0;
uniform vec4 flat_front : source_color = vec4(0.71, 0.64, 0.58, 1.0);
uniform vec4 flat_top : source_color = vec4(0.87, 0.8, 0.74, 1.0);
uniform float flat_side_gain = 1.0;

group_uniforms end_glow;
// 光从端面进到板里：靠近端面的板面跟着亮，exp(−x / end_glow_length)，x 是到端面的距离（PC）。
// 亮度跟着同一处端面的场景值走，转角才不会读成贴了一条纸
uniform float end_glow_front = 0.0;
uniform float end_glow_top = 0.0;
uniform float end_glow_length = 200.0;
uniform vec4 end_glow_tint : source_color = vec4(1.0, 0.95, 0.88, 1.0);

group_uniforms streaks;
// 板面顺着盒长的不规则色带（原片有，树脂的质感）。受光乘 1 + streak_amount × (噪波 − 0.5)，每块盒子的图样不同，沿盒长缓慢起伏。
// 只在大面上，端面的剖面是确定的，不加（cassette-model.md §5）
uniform float streak_amount : hint_range(0.0, 1.0) = 0.0;
// 色带的宽度（PC），两层
uniform vec2 streak_scale = vec2(110.0, 37.0);
// 沿盒长的起伏：周期和幅度（PC）
uniform vec2 streak_wander = vec2(1100.0, 28.0);

group_uniforms edge_rim;
// 顶面和正面相交的棱：光在树脂里走到棱上散出来，棱读成软的亮边而不是硬折线。两侧各按 exp(−距离 / edge_rim_length) 衰减（PC）
uniform vec3 edge_rim = vec3(0.0);
uniform float edge_rim_length = 25.0;

group_uniforms core;
// 导光盒（INSTANCE_CUSTOM.z > 0）：盒里藏一根发光条，隔着树脂读成一片暖色；顶面一条细亮线。L1 看不穿自己，所以直接画在表面上
uniform vec4 core_color : source_color = vec4(1.0, 0.86, 0.6, 1.0);
// 暖色带：局部 y 从 core_band_y.x 渐入到 core_band_y.y
uniform float core_band_energy = 0.0;
uniform vec2 core_band_y = vec2(1.6, 3.2);
// 顶面细亮线：局部 z 范围，只在朝上的面
uniform float core_line_energy = 0.0;
uniform vec2 core_line_z = vec2(0.008, 0.045);
// 顶面亮线的软边（世界单位）
uniform float core_line_soft = 0.006;

group_uniforms tone;
// 调色管线的曲线锚点，和 film_finish 一致
uniform float anchor_in = 2.0;
uniform float anchor_out : hint_range(0.05, 0.99) = 0.83;
group_uniforms;

// 抖动用的交错梯度噪声（Jimenez 2014）和逐帧偏移：64 帧一循环，TAA 的历史长度远小于它
const vec3 IGN = vec3(0.06711056, 0.00583715, 52.9829189);
const float IGN_FRAME_OFFSET = 5.588238;
const float IGN_PERIOD = 64.0;
// 抖动换帧的频率，按 60 帧每秒
const float DITHER_FPS = 60.0;
// 斜看时 |N·V| 的下限，避免掠射角除零
const float MIN_NDV = 0.05;
// 防止除零
const float EPSILON = 1e-4;
// 菲涅尔 F0（非金属）
const float DIELECTRIC_F0 = 0.04;
// PC 坐标：1 单位 = 600 PC，盒宽 3000、高 2000，局部 z = 0 对应 h = 75
const float PC_PER_UNIT = 600.0;
const float BOX_WIDTH_PC = 3000.0;
const float BOX_HEIGHT_PC = 2000.0;
const float BOX_MID_H = 75.0;
const float BOX_THICKNESS_PC = 150.0;
// 按法线分朝上的面的阈值
const vec2 TOP_FACE_NORMAL = vec2(0.5, 0.9);
// 把盒子编号（k、排号）打散成色带图样的系数
const vec2 PLATE_SEED = vec2(37.13, 91.71);
// 端面显示值的上限：再高曲线反算出来的场景值就爆了
const float END_DISPLAY_MAX = 0.95;
// 接缝：h=78 处一圈 1.5 宽、8 深的浅槽（cassette-model.md §1）
const float END_SEAM_H = 78.0;
const float END_SEAM_HALF = 1.2;
const float END_SEAM_NORMAL = 0.7;
const float END_SEAM_DEPTH = 12.0;

varying vec3 v_local;
varying vec3 v_local_normal;
// 片元算好、传给 light() 的量：缝隙里还能照到的光的比例、厚度因子
varying float v_gap_light;
varying float v_thin;
// INSTANCE_CUSTOM：(k, 排号, 发光条强度, 0)
varying vec4 v_plate;
// 主光穿过身后的盒子以后剩下的比例，和透光里朝上的面的量
varying vec3 v_layer_transmit;
varying float v_top_through;

void vertex() {
	// MultiMesh 的实例变换在 MODEL_MATRIX 里，这里的 VERTEX、NORMAL 仍是网格局部量
	v_local = VERTEX;
	v_local_normal = NORMAL;
	v_plate = INSTANCE_CUSTOM;
}

// 端面的显示值：见 end_face 那组
vec3 end_display(float k, float y_pc, float h) {
	float abs_k = abs(k);
	float length_k = k > 0.0 ? end_k_length_near : end_k_length_far;
	float near_far = exp(-max(abs_k - 1.0, 0.0) / max(length_k, EPSILON));
	vec3 top = mix(end_top_far.rgb, end_top_near.rgb, near_far);
	vec3 bottom = mix(end_bottom_far.rgb, end_bottom_near.rgb, near_far);
	vec3 color = mix(top, bottom, smoothstep(end_ramp_y.x, end_ramp_y.y, y_pc));
	float band = smoothstep(end_band_h.x - end_band_soft, end_band_h.x + end_band_soft, h)
			* (1.0 - smoothstep(end_band_h.y - end_band_soft, end_band_h.y + end_band_soft, h));
	return min(color * (1.0 + end_band_gain * band), vec3(END_DISPLAY_MAX));
}

float streak_hash(float p) {
	return fract(sin(p * 127.1) * 43758.5453);
}

// 一维值噪声，0 到 1
float streak_noise(float p) {
	float i = floor(p);
	float f = fract(p);
	return mix(streak_hash(i), streak_hash(i + 1.0), f * f * (3.0 - 2.0 * f));
}

void fragment() {
	float h = clamp((v_local.y - gradient_bottom) / max(gradient_top - gradient_bottom, EPSILON), 0.0, 1.0);
	ALBEDO = mix(bottom_color.rgb, top_color.rgb, pow(h, gradient_curve));
	ROUGHNESS = roughness;
	SPECULAR = specular;
	SSS_STRENGTH = sss_strength;

	float depth = clamp((gap_top - v_local.y) / max(gap_depth, EPSILON), 0.0, 1.0);
	float band_light = mix(band_gain, 1.0, smoothstep(band_y.x, band_y.y, BOX_HEIGHT_PC - v_local.y * PC_PER_UNIT));
	v_gap_light = (1.0 - gap_occlusion * pow(depth, gap_curve)) * band_light;
	AO = v_gap_light;
	// 直射光的遮蔽在 light() 里自己乘，这里不让引擎再乘一次
	AO_LIGHT_AFFECT = 0.0;
	vec3 local_normal = normalize(v_local_normal);
	v_thin = 1.0 + edge_thinning * (1.0 - abs(local_normal.z));

	if (face_alpha < 1.0) {
		float ndv = max(abs(dot(NORMAL, VIEW)), MIN_NDV);
		float coverage = 1.0 - pow(1.0 - face_alpha, 1.0 / ndv);
		float frame = mod(floor(TIME * DITHER_FPS), IGN_PERIOD);
		vec2 p = FRAGCOORD.xy + IGN_FRAME_OFFSET * frame;
		float noise = fract(IGN.z * fract(dot(p, IGN.xy)));
		if (coverage < noise) {
			discard;
		}
	}

	vec3 emission = vec3(0.0);
	float x_pc = v_local.x * PC_PER_UNIT + BOX_WIDTH_PC * 0.5;
	float y_pc = BOX_HEIGHT_PC - v_local.y * PC_PER_UNIT;
	float h_pc = v_local.z * PC_PER_UNIT + BOX_MID_H;
	float top_face = smoothstep(TOP_FACE_NORMAL.x, TOP_FACE_NORMAL.y, local_normal.y);
	float layers = max(y_pc, 0.0) / max(layer_step, EPSILON) + layer_k_weight * max(v_plate.x, 0.0);
	v_layer_transmit = pow(layer_tint, vec3(layers));
	v_top_through = transmit_top * top_face * smoothstep(0.5, -0.5, v_plate.x);
	if (streak_amount > 0.0) {
		float seed = dot(v_plate.xy, PLATE_SEED);
		float across = y_pc * (1.0 - top_face) + h_pc * top_face + streak_wander.y * sin(x_pc / streak_wander.x + seed);
		float noise = 0.65 * streak_noise(across / streak_scale.x + seed) + 0.35 * streak_noise(across / streak_scale.y + seed * 1.7);
		v_gap_light *= 1.0 + streak_amount * (noise - 0.5) * (1.0 - COLOR.b);
		AO = v_gap_light;
	}
	ALBEDO = mix(ALBEDO, top_face_color.rgb, top_face * top_face_strength);
	if (end_strength > 0.0) {
		vec3 end_scene = vt_display_to_scene(end_display(v_plate.x, y_pc, h_pc), anchor_in, anchor_out);
		// 接缝槽的两面壁：端面上的算成端面，顶面、底面上的法线转回朝外，否则有一条暗线（原片接缝处没有暗线）
		float seam_wall = step(abs(h_pc - END_SEAM_H), END_SEAM_HALF) * step(END_SEAM_NORMAL, abs(local_normal.z));
		float edge_mark = max(COLOR.b, seam_wall * (1.0 - step(END_SEAM_DEPTH, x_pc)));
		vec3 seam_outward = vec3(0.0, v_local.y > BOX_HEIGHT_PC * 0.5 / PC_PER_UNIT ? 1.0 : -1.0, 0.0);
		NORMAL = normalize(mix(NORMAL, (VIEW_MATRIX * (MODEL_MATRIX * vec4(seam_outward, 0.0))).xyz, seam_wall));
		float edge = edge_mark * end_strength;
		float glow = exp(-x_pc / max(end_glow_length, EPSILON)) * mix(end_glow_front, end_glow_top, top_face);
		emission += end_scene * end_strength * mix(glow * end_glow_tint.rgb, vec3(1.0), edge_mark);
		ALBEDO *= 1.0 - edge;
		SPECULAR *= 1.0 - edge;
	}
	if (edge_rim != vec3(0.0)) {
		float to_edge = top_face > 0.5 ? BOX_THICKNESS_PC - h_pc : y_pc;
		emission += edge_rim * exp(-max(to_edge, 0.0) / max(edge_rim_length, EPSILON)) * (1.0 - COLOR.b);
	}
	if (flat_strength > 0.0) {
		float side = step(0.5, abs(local_normal.x));
		vec3 flat_color = mix(flat_front.rgb, flat_top.rgb, top_face) * mix(1.0, flat_side_gain, side);
		emission += vt_display_to_scene(flat_color, anchor_in, anchor_out) * flat_strength;
		ALBEDO *= 1.0 - flat_strength;
		SPECULAR *= 1.0 - flat_strength;
	}
	vec3 core_emission = vec3(0.0);
	if (v_plate.z > 0.0) {
		float band = smoothstep(core_band_y.x, core_band_y.y, v_local.y) * core_band_energy;
		float line = smoothstep(core_line_z.x - core_line_soft, core_line_z.x + core_line_soft, v_local.z)
				* (1.0 - smoothstep(core_line_z.y - core_line_soft, core_line_z.y + core_line_soft, v_local.z));
		core_emission = core_color.rgb * v_plate.z * (band + line * top_face * core_line_energy);
	}

	EMISSION = emission + core_emission;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float lit = max(ndl, 0.0);
	// 带色包裹：超出 Lambert 的那部分（明暗交界外侧）染成 wrap_color
	float wrapped = max((ndl + wrap) / (1.0 + wrap), 0.0);
	vec3 diffuse = vec3(lit) + max(wrapped - lit, 0.0) * wrap_color.rgb;

	// 快速次表面透射：前向散射瓣 + 漫透射，乘厚度因子
	vec3 bent = normalize(LIGHT + NORMAL * forward_distortion);
	float forward = pow(clamp(dot(VIEW, -bent), 0.0, 1.0), forward_power) * forward_scale;
	float back = (max(-ndl, 0.0) + v_top_through) * diffuse_transmission;
	vec3 transmitted = (forward + back) * v_thin * transmit_color.rgb;
	// 层数只算平行光（主光）；局部灯（导光条）就在盒子之间
	vec3 shadowed = ATTENUATION * (LIGHT_IS_DIRECTIONAL ? v_layer_transmit : vec3(1.0));

	DIFFUSE_LIGHT += (diffuse + transmitted) * v_gap_light * LIGHT_COLOR * shadowed / PI;

	// GGX 高光：分布 D × 可见性 V（Schlick-GGX 近似）× 菲涅尔 F
	vec3 half_vector = normalize(LIGHT + VIEW);
	float ndh = max(dot(NORMAL, half_vector), 0.0);
	float alpha = max(ROUGHNESS * ROUGHNESS, EPSILON);
	float alpha2 = alpha * alpha;
	float d = ndh * ndh * (alpha2 - 1.0) + 1.0;
	float distribution = alpha2 / (PI * d * d);
	float ndv = max(dot(NORMAL, VIEW), EPSILON);
	float k = alpha * 0.5;
	float visibility = 0.25 / ((lit * (1.0 - k) + k) * (ndv * (1.0 - k) + k));
	float vdh = max(dot(VIEW, half_vector), 0.0);
	float fresnel = DIELECTRIC_F0 + (1.0 - DIELECTRIC_F0) * pow(1.0 - vdh, 5.0);
	SPECULAR_LIGHT += distribution * visibility * fresnel * lit * v_gap_light * LIGHT_COLOR * shadowed * SPECULAR_AMOUNT;
}
