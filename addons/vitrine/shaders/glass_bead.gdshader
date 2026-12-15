// 实心玻璃珠（L2 透明层）：玻璃分子的球和连杆（金帧 pv_0138）。
// 实心玻璃像透镜：背后的画面在里面倒过来、缩小；中心路径长、吸收多，
// 边缘光被全反射带走而发暗。亮点高光交给灯光和天空的镜面反射。
//
// lens_radius 是实例参数：球取球半径，杆取杆半径，由生成分子的脚本逐个设置。
// 屏幕纹理只含不透明物体，珠子看不到别的玻璃（GLASS.md §3）。
// 要看到身后的透明层时，宿主给一张背景图（backdrop_tex）并打开 use_backdrop：
// 同一相机、同一视口比例、不含珠子本身、和屏幕纹理同一色彩空间（线性 HDR）。默认关，行为不变。
//
// 可选的液体模式（liquid_enabled，默认关，行为不变）：珠子变成「薄玻璃壳装乳白液体」。
// 在物体空间里算视线和壳的解析交点：球按球算；管和颈（沿本地 Y 的回转体）按片元所在高度的圆柱近似。
// 液体是小一圈的内球（内管），边界用低频 3D 噪声推一推，做出起伏和第二道内轮廓；
// 打在壳和液体之间的那圈照旧走透射（含背景图折射），打进液体的走液体颜色（受场景灯光的 ALBEDO）乘体内的明暗团块。
// 液面的鼓包用噪声梯度偏转法线，NORMAL 按遮盖往液面法线混（liquid_normal_mix），场景灯光就在鼓包上打出明暗；
// 壳的高光也走同一个 NORMAL，所以在液体上会跟着鼓包变形（原片的高光也是软而不规则的）。
// 噪声、团块、气泡都在物体空间，物体转的时候跟着转。逐个部件的参数（liquid_kind、liquid_seed、bubble_a/b）是实例参数，
// 由生成分子的脚本设置。
//
// 可选的透射看影棚（studio_transmit，默认关，行为不变；docs/lab-notes/F8-molecule-studio.md）：透射不再取身后的画面，
// 而是按折射后的方向查影棚环境（studio_env.gdshaderinc，和天空同一份函数）。球按实心球算两次折射；
// 管和颈在液体模式下按厚壁圆柱（外壁是壳、内壁是液面）求交，壁里的内反射逐次查影棚叠起来。
// 影棚的参数（include 里的 uniform）由宿主脚本从场景天空材质同步过来，材质里不存。
shader_type spatial;
render_mode blend_mix, depth_draw_always, cull_back, fog_disabled;

#include "res://addons/vitrine/shaders/include/vt_glass.gdshaderinc"
#include "res://addons/vitrine/sky/studio_env.gdshaderinc"

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
// 可选的背景图：打开时代替屏幕纹理取身后（透镜偏移、柔化相同）
uniform bool use_backdrop = false;
uniform sampler2D backdrop_tex : filter_linear, repeat_disable;

// 透镜半径（世界单位）
instance uniform float lens_radius = 0.5;
// 透镜倍率：背后的画面在珠子里倒置并缩到这个倍数
uniform float lens_power : hint_range(0.0, 2.0) = 0.5;
// 轻微柔化（世界单位）
uniform float soften_radius = 0.01;
// 每走 1 个单位的透射色：偏粉的暖色，中心路径长所以更明显
uniform vec4 absorb_tint : source_color = vec4(0.95, 0.9, 0.88, 1.0);
// 边缘暗化：越靠轮廓越接近 rim_tint 倍的透射
uniform vec4 rim_tint : source_color = vec4(0.45, 0.4, 0.38, 1.0);
uniform float rim_power = 1.0;
uniform float rim_amount : hint_range(0.0, 1.0) = 1.0;
// 受光的体色：一点乳白，让珠子有明暗
uniform vec4 body_color : source_color = vec4(0.95, 0.88, 0.85, 1.0);
uniform float body_amount : hint_range(0.0, 1.0) = 0.04;
uniform float f0 : hint_range(0.0, 1.0) = 0.04;
uniform float roughness : hint_range(0.0, 1.0) = 0.12;
// 实心玻璃把四周倒过来：影棚上亮下暗，珠子里就是上暗下亮（默认 0 不做）。env_flip 是亮暗差的比例
uniform float env_flip : hint_range(0.0, 1.0) = 0.0;
// 正中间亮一点（球把后面的光聚过来，默认 0 不做）
uniform float center_gain = 0.0;
// 下沿内侧的一弯亮光（光穿过球聚在对面，默认 0 不做）
uniform float caustic_amount = 0.0;
uniform vec2 caustic_band = vec2(0.45, 0.9);
// 整体淡出（默认 1 不淡）
uniform float fade : hint_range(0.0, 1.0) = 1.0;
// 世界坐标 y 低于这个值的部分不画（默认不切）：物体自上而下揭开
uniform float clip_below = -1000000.0;

// ---- 液体模式（默认关）----
uniform bool liquid_enabled = false;
// 部件形状：0 球（半径 lens_radius）；1 管或颈（沿本地 Y 的回转体，半径取片元所在高度的）
instance uniform float liquid_kind = 0.0;
// 噪声种子：每个部件不同，团块和液面起伏不重样
instance uniform float liquid_seed = 0.0;
// 气泡（只对球）：xyz 是相对球心的位置、w 是半径，都以球半径为单位；w = 0 没有
instance uniform vec4 bubble_a = vec4(0.0);
instance uniform vec4 bubble_b = vec4(0.0);
// 管、颈两端的球（透射看影棚时用）：沿本地 Y 轴，(球心 y, 半径, 球心 y, 半径)，物体空间；半径 0 是那头没有球
instance uniform vec4 tube_ends = vec4(0.0);
// 液体的颜色（受场景灯光的反照率）
uniform vec4 liquid_color : source_color = vec4(0.88, 0.8, 0.74, 1.0);
// 液面半径占壳半径的比例：球、管各一个
uniform float liquid_fill : hint_range(0.0, 1.0) = 0.86;
uniform float liquid_fill_tube : hint_range(0.0, 1.0) = 0.7;
// 液面起伏：半径的相对振幅、噪声频率（球按方向取，管按圆周方向和轴向高度取，轴向频率是每单位长度）
uniform float liquid_wobble = 0.08;
uniform float liquid_wobble_scale = 1.6;
uniform float liquid_wobble_tube_axial = 2.0;
// 乳浊度：视线在液体里每走 1 个壳半径的遮盖（越大越不透）
uniform float liquid_density = 3.0;
uniform float liquid_density_tube = 3.0;
// 液体自身的亮（代替周围亮背景从后面透进来的散射），乘液体颜色
uniform float liquid_glow = 0.0;
// 体内团块：沿视线取几处 3D 噪声的平均，明暗幅度、频率（每个壳半径几个起伏）、
// 对比（平均以后噪声偏向 0.5，乘这个倍数再截到 ±1）
uniform float blob_amount = 0.25;
uniform float blob_amount_tube = 0.25;
uniform float blob_scale = 2.0;
uniform float blob_contrast = 1.0;
// 团块只取表层多深（壳半径）
uniform float blob_depth = 2.0;
// 液面鼓包的法线强度、场景灯光按液面法线打的比例（0 按壳的法线，壳的高光也跟着变）
uniform float liquid_bump = 0.0;
uniform float liquid_bump_tube = 0.0;
uniform float liquid_normal_mix : hint_range(0.0, 1.0) = 0.0;
// 液面轮廓内侧的一道暗边（第二道内轮廓），宽度按液面上的 cos 算
uniform float liquid_edge_dark = 0.2;
uniform float liquid_edge_width = 0.25;
// 气泡：暗圈从半径的几成开始、暗多少；里面亮多少；亮点（视空间方向、大小、亮度）；
// 埋进液体多深就淡多少（每个壳半径的衰减）
uniform float bubble_ring_start : hint_range(0.0, 1.0) = 0.65;
uniform float bubble_ring_dark : hint_range(0.0, 1.0) = 0.45;
uniform float bubble_inner_gain = 1.08;
uniform vec3 bubble_glint_dir = vec3(-0.45, 0.55, 0.7);
uniform float bubble_glint_size : hint_range(0.0, 1.0) = 0.12;
uniform float bubble_glint = 0.8;
uniform float bubble_fog = 2.5;

// ---- 透射看影棚（默认关）----
uniform bool studio_transmit = false;
// 透过玻璃看到的影棚亮度倍数：天空的数值是按环境光、反射校的（gradient_energy 很低），直接看会比背景暗得多
uniform float studio_exposure = 1.0;
// 玻璃的折射率；管和颈的液面（厚壁圆柱的内壁）半径取 liquid_fill_tube
uniform float studio_ior = 1.5;
// 液面按法线查影棚的亮度倍数（乘液体颜色），和取样的锥半角（度，乳液把影棚抹软）
uniform float studio_liquid_gain = 0.0;
uniform float studio_liquid_spread = 35.0;
// 透射查影棚的轻磨砂：折射出去的方向在这个锥半角（度）里取平均，壳面的细微不平把透过来的棚光抹软；0 不抹（默认）
uniform float studio_transmit_spread = 0.0;
// 液面查影棚的方向：0 按液面法线（反射式，上亮下暗）；1 按视线穿过球折射出去的方向
// （乳液把从身后、四周透进来的光往前散，看到的是倒过来的影棚，和透射同一个方向）
uniform float studio_liquid_through : hint_range(0.0, 1.0) = 0.0;
// 管和颈的壁有多清：壁那份（不打进液芯的）按这个比例直接透出身后已经画好的画面（不折射，管细，偏移看不出），
// 其余仍查影棚；轮廓处按 n·v 收回去，留一道折射暗边。0 不透（默认）
uniform float tube_clear : hint_range(0.0, 1.0) = 0.0;
// 管壁变透时，n·v 从 0 到这个值之间从不透过渡到透（轮廓留一道折射暗边）；大了过渡更软
uniform float tube_clear_edge : hint_range(0.01, 1.0) = 0.5;
// 壳面反射影棚的强度（乘菲涅耳）。场景天空给的反射照旧在（它按全场的环境光校，很暗），
// 分子在自己的影棚里，轮廓掠射处主要该反射的是这个影棚；0 不加（默认）
uniform float studio_reflect = 0.0;

// ---- 壳面的起伏（默认 0 不做）：像手工吹的玻璃，轮廓、高光、折射边都有轻微的不规则 ----
// 物体空间的低频噪声沿法线推顶点（跟着转，不闪），法线按同一个起伏场的梯度偏。
// 振幅按部件半径（lens_radius）的比例，频率是每个半径几个起伏
uniform float shell_wobble = 0.0;
uniform float shell_wobble_scale = 1.5;

varying float v_world_y;
// 液体模式用：物体空间的片元位置、相机位置
varying vec3 v_obj_pos;
varying vec3 v_obj_cam;
// 物体空间的法线（含壳面起伏）
varying vec3 v_obj_normal;

// 气泡外缘的柔化宽度（占气泡半径）
const float BUBBLE_EDGE_SOFT = 0.08;
// 团块沿视线取几处、越深越淡的衰减（取样深度归一到 0–1 后的指数）
const int BLOB_TAPS = 3;
const float BLOB_FALLOFF = 1.5;
// 液面鼓包的噪声频率（相对团块）、求梯度的差分步长
const float LIQUID_BUMP_SCALE = 1.0;
const float LIQUID_BUMP_EPS = 0.05;
// 厚壁圆柱里最多跟几次反射（每次在外壁出射一部分、反射一部分，在液面反射一部分、进液体一部分）
const int STUDIO_TUBE_BOUNCES = 4;
// 液体的折射率（液面的反射按玻璃 → 液体算）
const float STUDIO_LIQUID_IOR = 1.33;
// 液面查影棚：中心一处加周围一圈几处
const int STUDIO_SOFT_TAPS = 4;
// 壳面起伏求梯度的差分步长（噪声坐标）
const float SHELL_WOBBLE_EPS = 0.05;

// 3D 值噪声（0–1），液体的起伏和团块用
float liquid_hash(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float liquid_noise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(liquid_hash(i), liquid_hash(i + vec3(1.0, 0.0, 0.0)), f.x),
			mix(liquid_hash(i + vec3(0.0, 1.0, 0.0)), liquid_hash(i + vec3(1.0, 1.0, 0.0)), f.x), f.y),
			mix(mix(liquid_hash(i + vec3(0.0, 0.0, 1.0)), liquid_hash(i + vec3(1.0, 0.0, 1.0)), f.x),
			mix(liquid_hash(i + vec3(0.0, 1.0, 1.0)), liquid_hash(i + vec3(1.0, 1.0, 1.0)), f.x), f.y), f.z);
}

// 两层的低频噪声（0–1）
float liquid_fbm(vec3 x) {
	return liquid_noise(x) * 0.67 + liquid_noise(x * 2.03 + vec3(17.1)) * 0.33;
}

// 一个气泡：返回 (明暗倍数, 亮点)。ro、rd 是物体空间的视线，liquid_entry 是视线进液体的距离
vec2 liquid_bubble(vec4 bubble, float shell_radius, vec3 ro, vec3 rd, float liquid_entry, mat3 obj_to_view) {
	if (bubble.w <= 0.0) {
		return vec2(1.0, 0.0);
	}
	vec3 center = bubble.xyz * shell_radius;
	float radius = bubble.w * shell_radius;
	vec3 oc = ro - center;
	float t_mid = -dot(oc, rd);
	float dist = length(oc + rd * t_mid);
	if (dist >= radius) {
		return vec2(1.0, 0.0);
	}
	float q = dist / radius;
	float t_in = t_mid - sqrt(radius * radius - dist * dist);
	float vis = exp(-max(t_in - liquid_entry, 0.0) / shell_radius * bubble_fog);
	// 分支里不能用 fwidth，边缘按固定比例柔化
	float inside = 1.0 - smoothstep(1.0 - BUBBLE_EDGE_SOFT, 1.0, q);
	float ring = smoothstep(bubble_ring_start, 1.0, q);
	float shade = mix(1.0, mix(bubble_inner_gain, 1.0 - bubble_ring_dark, ring), inside * vis);
	vec3 n_view = normalize(obj_to_view * ((oc + rd * t_in) / radius));
	float glint = smoothstep(1.0 - bubble_glint_size, 1.0, dot(n_view, normalize(bubble_glint_dir)));
	return vec2(shade, glint * bubble_glint * inside * vis);
}

// 液体：返回 (遮盖 0–1, 明暗倍数, 气泡亮点)；surface_normal 是液面（带鼓包）在物体空间的法线
vec3 liquid_eval(float kind, float seed, float shell_lens, vec4 bub_a, vec4 bub_b, mat3 obj_to_view, out vec3 surface_normal) {
	vec3 ro = v_obj_cam;
	vec3 rd = normalize(v_obj_pos - v_obj_cam);
	vec3 seed3 = vec3(seed, seed * 1.618, seed * 2.414);
	float shell_radius;
	float dist;
	float half_chord;
	float t_mid;
	float liquid_r;
	vec3 sample_scale;
	float density;
	float blob_amp;
	float bump;
	if (kind < 0.5) {
		// 球：视线离球心最近的点、它的方向决定液面在这儿的半径
		shell_radius = shell_lens;
		t_mid = -dot(ro, rd);
		vec3 closest = ro + rd * t_mid;
		dist = length(closest);
		vec3 dir = closest / max(dist, 1e-5);
		liquid_r = shell_radius * (liquid_fill + liquid_wobble * (liquid_fbm(dir * liquid_wobble_scale + seed3) * 2.0 - 1.0));
		half_chord = sqrt(max(liquid_r * liquid_r - dist * dist, 0.0));
		sample_scale = vec3(blob_scale / shell_radius);
		density = liquid_density;
		blob_amp = blob_amount;
		bump = liquid_bump;
	} else {
		// 管、颈：在片元所在的高度按圆柱算（颈是圆台，近似）
		shell_radius = max(length(v_obj_pos.xz), 1e-4);
		vec2 o2 = ro.xz;
		vec2 d2 = rd.xz;
		float dd = max(dot(d2, d2), 1e-6);
		t_mid = -dot(o2, d2) / dd;
		vec2 closest = o2 + d2 * t_mid;
		dist = length(closest);
		vec2 dir = closest / max(dist, 1e-5);
		float y = ro.y + rd.y * t_mid;
		vec3 wob_at = vec3(dir * liquid_wobble_scale, y * liquid_wobble_tube_axial) + seed3;
		liquid_r = shell_radius * (liquid_fill_tube + liquid_wobble * (liquid_fbm(wob_at) * 2.0 - 1.0));
		half_chord = sqrt(max(liquid_r * liquid_r - dist * dist, 0.0) / dd);
		sample_scale = vec3(blob_scale / shell_radius);
		density = liquid_density_tube;
		blob_amp = blob_amount_tube;
		bump = liquid_bump_tube;
	}
	float aa = max(fwidth(dist), 1e-5);
	float in_liquid = smoothstep(-aa, aa, liquid_r - dist);
	// 视线没进液体时，液面法线取壳的法线（F8 管的液面份额改由厚壁圆柱求交给，没进液体的片元也可能有液体）
	surface_normal = kind < 0.5 ? normalize(v_obj_pos) : normalize(vec3(v_obj_pos.x, 0.0, v_obj_pos.z));
	if (in_liquid <= 0.0) {
		return vec3(0.0, 1.0, 0.0);
	}
	float path = 2.0 * half_chord;
	float cover = in_liquid * (1.0 - exp(-density * path / shell_radius));
	// 液面上的 cos：1 在正中，0 在液面轮廓
	float facing = sqrt(max(1.0 - (dist * dist) / max(liquid_r * liquid_r, 1e-8), 0.0));
	float edge = 1.0 - smoothstep(0.0, liquid_edge_width, facing);
	float entry = t_mid - half_chord;
	vec3 p_in = ro + rd * entry;
	// 液面的鼓包：法线朝噪声下坡的方向偏（只取切向分量），给场景灯光打出明暗
	vec3 n0 = kind < 0.5 ? normalize(p_in) : normalize(vec3(p_in.x, 0.0, p_in.z));
	vec3 q = p_in * sample_scale * LIQUID_BUMP_SCALE + seed3;
	float n_c = liquid_fbm(q);
	vec3 grad = vec3(liquid_fbm(q + vec3(LIQUID_BUMP_EPS, 0.0, 0.0)), liquid_fbm(q + vec3(0.0, LIQUID_BUMP_EPS, 0.0)),
			liquid_fbm(q + vec3(0.0, 0.0, LIQUID_BUMP_EPS))) - vec3(n_c);
	grad /= LIQUID_BUMP_EPS;
	grad -= n0 * dot(grad, n0);
	surface_normal = normalize(n0 - bump * grad);
	// 乳浊的液体只看得到表层：在进液体后 blob_depth 个壳半径以内取，越深权重越小
	float span = min(path, blob_depth * shell_radius);
	float blob = 0.0;
	float blob_weight = 0.0;
	for (int i = 0; i < BLOB_TAPS; i++) {
		float k = (float(i) + 0.5) / float(BLOB_TAPS);
		float w = exp(-k * BLOB_FALLOFF);
		blob += liquid_fbm((p_in + rd * span * k) * sample_scale + seed3) * w;
		blob_weight += w;
	}
	blob /= blob_weight;
	float shade = (1.0 + blob_amp * clamp((blob * 2.0 - 1.0) * blob_contrast, -1.0, 1.0)) * (1.0 - liquid_edge_dark * edge);
	float glint = 0.0;
	if (kind < 0.5) {
		vec2 ba = liquid_bubble(bub_a, shell_radius, ro, rd, entry, obj_to_view);
		vec2 bb = liquid_bubble(bub_b, shell_radius, ro, rd, entry, obj_to_view);
		shade *= ba.x * bb.x;
		glint = (ba.y + bb.y) * in_liquid;
	}
	return vec3(cover, shade, glint);
}

// ---- 透射看影棚（F8）----

// 界面的菲涅耳反射率（Schlick）：从折射率 n1 的一侧射向 n2，cos_i 是入射角余弦。从密到疏时按折射角算，全反射返回 1
float studio_fresnel(float cos_i, float n1, float n2) {
	float c = clamp(cos_i, 0.0, 1.0);
	if (n1 > n2) {
		float sin2_t = (n1 / n2) * (n1 / n2) * (1.0 - c * c);
		if (sin2_t >= 1.0) {
			return 1.0;
		}
		c = sqrt(1.0 - sin2_t);
	}
	float r0 = (n1 - n2) / (n1 + n2);
	r0 *= r0;
	return r0 + (1.0 - r0) * pow(1.0 - c, 5.0);
}

// 实心球（球心在物体原点）：视线在球面 p 点、沿入射面法线 n 进去（n 带壳面起伏），两次折射后的出射方向（物体空间）
vec3 studio_sphere_dir(vec3 p, vec3 rd, vec3 n) {
	vec3 d = refract(rd, n, 1.0 / studio_ior);
	// 从 p 沿 d 走到球面另一侧
	vec3 q = p - d * (2.0 * dot(p, d));
	vec3 n_in = -normalize(q);
	vec3 out_dir = refract(d, n_in, studio_ior);
	return dot(out_dir, out_dir) > 1e-6 ? out_dir : reflect(d, n_in);
}

// 圆（半径 r，圆心在原点）和 xz 平面里的射线 o + d·t 的交点：从里面出去取大根，从外面进来取小根；没交点返回 -1
float studio_circle_hit(vec2 o, vec2 d, float r, bool from_inside) {
	float a = dot(d, d);
	float b = dot(o, d);
	float c = dot(o, o) - r * r;
	float disc = b * b - a * c;
	if (disc < 0.0 || a < 1e-8) {
		return -1.0;
	}
	float s = sqrt(disc);
	return from_inside ? (-b + s) / a : (-b - s) / a;
}

// 光线 o + d·t（物体空间）有没有打进两端的球（tube_ends）：打进了，seen 是透过那个球（实心球两次折射）看到的影棚乘液体颜色；
// o 已经在球里（壁里的光路走进了球）时从里面折射出去
bool studio_end_ball(vec3 o, vec3 d, mat3 obj_to_world, out vec3 seen) {
	float t_best = 1e9;
	bool hit = false;
	seen = vec3(0.0);
	for (int e = 0; e < 2; e++) {
		vec2 end = e == 0 ? tube_ends.xy : tube_ends.zw;
		if (end.y <= 0.0) {
			continue;
		}
		vec3 oc = o - vec3(0.0, end.x, 0.0);
		float b = dot(oc, d);
		float c = dot(oc, oc) - end.y * end.y;
		float disc = b * b - c;
		if (disc <= 0.0) {
			continue;
		}
		vec3 out_dir;
		float t;
		if (c < 0.0) {
			// 已经在球里：走到球面，折射出去
			t = 0.0;
			vec3 q = oc + d * (-b + sqrt(disc));
			vec3 n_in = -normalize(q);
			out_dir = refract(d, n_in, studio_ior);
			out_dir = dot(out_dir, out_dir) > 1e-6 ? out_dir : reflect(d, n_in);
		} else {
			t = -b - sqrt(disc);
			if (t <= 0.0) {
				continue;
			}
			vec3 entry = oc + d * t;
			out_dir = studio_sphere_dir(entry, d, normalize(entry));
		}
		if (t < t_best) {
			t_best = t;
			hit = true;
			seen = studio_radiance(normalize(obj_to_world * out_dir)) * liquid_color.rgb;
		}
	}
	return hit;
}

// 厚壁圆柱（沿本地 Y；外壁半径 outer，液面半径 core，core = 0 是实心）：视线在外壁 p 点折射进壁里，
// 在壁里来回走：碰外壁时出射的那份按出射方向查影棚、其余反射回来（斜看时多是全反射）；
// 碰液面时进液体的那份记进 core_share、其余反射。外壁第一次的反射不算（场景的镜面反射给）。
// 圆台的颈按片元所在高度的半径当圆柱。管是有限长的：两端接着球（tube_ends），壁里的光路走进球、
// 或者从外壁出射以后打到两端的球，看到的就是透过那个球的影棚，不再是影棚本身。斜着看进管子时，
// 哪一段光路走到头、打到哪个球，沿轴随视角变（F8 第三轮）。返回查到的颜色之和（世界空间方向）
vec3 studio_tube(vec3 p, vec3 rd, float outer, float core, mat3 obj_to_world, out float core_share) {
	vec3 d = refract(rd, normalize(vec3(p.x, 0.0, p.z)), 1.0 / studio_ior);
	float w = 1.0;
	vec3 sum = vec3(0.0);
	core_share = 0.0;
	for (int i = 0; i < STUDIO_TUBE_BOUNCES; i++) {
		float t_core = core > 0.0 ? studio_circle_hit(p.xz, d.xz, core, false) : -1.0;
		// 这段壁里的光路走到头、进了两端的球：从球里折射出去，后面不再跟
		float t_wall = t_core > 1e-5 ? t_core : max(studio_circle_hit(p.xz, d.xz, outer, true), 0.0);
		vec3 p_next = p + d * t_wall;
		bool inside_end = false;
		for (int e = 0; e < 2; e++) {
			vec2 end = e == 0 ? tube_ends.xy : tube_ends.zw;
			inside_end = inside_end || (end.y > 0.0 && length(p_next - vec3(0.0, end.x, 0.0)) < end.y);
		}
		if (inside_end) {
			vec3 ball_seen;
			studio_end_ball(p_next, d, obj_to_world, ball_seen);
			sum += w * ball_seen;
			w = 0.0;
			break;
		}
		if (t_core > 1e-5) {
			p += d * t_core;
			vec3 n_core = normalize(vec3(p.x, 0.0, p.z));
			float f = studio_fresnel(dot(-d, n_core), studio_ior, STUDIO_LIQUID_IOR);
			core_share += w * (1.0 - f);
			w *= f;
			d = reflect(d, n_core);
		} else {
			p += d * max(studio_circle_hit(p.xz, d.xz, outer, true), 0.0);
			vec3 n_in = -normalize(vec3(p.x, 0.0, p.z));
			float f = studio_fresnel(dot(-d, n_in), studio_ior, 1.0);
			if (f < 1.0) {
				vec3 out_dir = refract(d, n_in, studio_ior);
				vec3 seen;
				if (!studio_end_ball(p, out_dir, obj_to_world, seen)) {
					seen = studio_radiance(normalize(obj_to_world * out_dir));
				}
				sum += w * (1.0 - f) * seen;
			}
			w *= f;
			d = reflect(d, n_in);
		}
	}
	// 跟到头还剩的那份按最后的方向算
	return sum + w * studio_radiance(normalize(obj_to_world * d));
}

// 在方向 n 上查影棚：n 一处加周围一圈（锥半角 spread_deg）的平均。液体用它把柔光箱抹软，透射用它做轻磨砂
vec3 studio_blur(vec3 n, float spread_deg) {
	if (spread_deg <= 0.0) {
		return studio_radiance(n);
	}
	vec3 t = normalize(cross(n, abs(n.y) < 0.99 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0)));
	vec3 b = cross(n, t);
	float s = sin(radians(spread_deg));
	float c = cos(radians(spread_deg));
	vec3 sum = studio_radiance(n);
	for (int i = 0; i < STUDIO_SOFT_TAPS; i++) {
		float a = VT_TAU * float(i) / float(STUDIO_SOFT_TAPS);
		sum += studio_radiance(normalize(n * c + (t * cos(a) + b * sin(a)) * s));
	}
	return sum / float(STUDIO_SOFT_TAPS + 1);
}

// 液面查影棚（锥半角 studio_liquid_spread）
vec3 studio_soft(vec3 n) {
	return studio_blur(n, studio_liquid_spread);
}

// 背景图的柔化取样：和 vt_frosted_sample 一样的盘形多点、深度剔除（深度用主画面的，背景图和它同一相机）。
// Godot 不允许同一个函数的取样器参数先后接过滤、提示不同的贴图（屏幕纹理带 hint_screen_texture），所以单写一份。背景图没有 mip，只取第 0 级
vec3 backdrop_sample(vec2 screen_uv, float radius_uv, float glass_depth, mat4 inv_projection, vec2 frag_coord) {
	vec2 tex_size = vec2(textureSize(backdrop_tex, 0));
	float radius_px = radius_uv * tex_size.y;
	if (radius_px < VT_FROST_MIN_RADIUS_PX) {
		return textureLod(backdrop_tex, screen_uv, 0.0).rgb;
	}
	vec2 radius = vec2(radius_uv * tex_size.y / tex_size.x, radius_uv);
	float rotation = vt_interleaved_noise(frag_coord) * VT_TAU;
	vec3 sum = vec3(0.0);
	float weight_sum = 0.0;
	for (int i = 0; i < VT_FROST_TAPS; i++) {
		float r = sqrt((float(i) + 0.5) / float(VT_FROST_TAPS));
		float a = float(i) * VT_GOLDEN_ANGLE + rotation;
		vec2 uv = clamp(screen_uv + vec2(cos(a), sin(a)) * r * radius, vec2(0.0), vec2(1.0));
		float w = step(glass_depth - VT_FROST_DEPTH_BIAS, vt_linear_depth(depth_tex, uv, inv_projection));
		sum += textureLod(backdrop_tex, uv, 0.0).rgb * w;
		weight_sum += w;
	}
	if (weight_sum < 0.5) {
		return textureLod(backdrop_tex, screen_uv, 0.0).rgb;
	}
	return sum / weight_sum;
}

void vertex() {
	if (shell_wobble > 0.0) {
		// 起伏场 h(p) = 半径 × 振幅 × (fbm − 0.5)·2，沿法线推；法线减去 h 的切向梯度
		float k = shell_wobble_scale / lens_radius;
		vec3 seed3 = vec3(liquid_seed * 0.71, liquid_seed * 1.37, liquid_seed * 2.03) + vec3(31.7);
		vec3 q = VERTEX * k + seed3;
		float amp = lens_radius * shell_wobble * 2.0;
		float h0 = liquid_fbm(q);
		vec3 grad = (vec3(liquid_fbm(q + vec3(SHELL_WOBBLE_EPS, 0.0, 0.0)), liquid_fbm(q + vec3(0.0, SHELL_WOBBLE_EPS, 0.0)),
				liquid_fbm(q + vec3(0.0, 0.0, SHELL_WOBBLE_EPS))) - vec3(h0)) / SHELL_WOBBLE_EPS * k * amp;
		vec3 n = normalize(NORMAL);
		VERTEX += n * amp * (h0 - 0.5);
		NORMAL = normalize(n - (grad - n * dot(grad, n)));
	}
	v_obj_normal = NORMAL;
	v_world_y = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
	v_obj_pos = VERTEX;
	v_obj_cam = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
}

void fragment() {
	if (v_world_y < clip_below) {
		discard;
	}
	float n_dot_v = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float view_depth = -VERTEX.z;
	vec2 tex_size = vec2(textureSize(screen_tex, 0));
	// 视空间法线的 xy ≈ 片元相对透镜中轴的偏移 / 半径。屏幕 UV 的 y 向下，x 按宽高比换算
	float radius_uv = vt_world_to_screen_uv(lens_radius, view_depth, PROJECTION_MATRIX);
	vec2 offset = vec2(NORMAL.x * tex_size.y / tex_size.x, -NORMAL.y) * radius_uv;
	vec2 uv = clamp(SCREEN_UV - offset * (1.0 + lens_power), vec2(0.0), vec2(1.0));
	float soften_uv = vt_world_to_screen_uv(soften_radius, view_depth, PROJECTION_MATRIX);
	vec3 behind;
	mat3 obj_to_world = mat3(MODEL_MATRIX);
	// 透射看影棚时管的液面份额（厚壁圆柱求交得出），负数是没算
	float tube_core = -1.0;
	// 视线穿过球折射出去的方向（世界空间），液体按它查影棚时用
	vec3 through_dir = vec3(0.0, 1.0, 0.0);
	if (studio_transmit) {
		vec3 rd = normalize(v_obj_pos - v_obj_cam);
		if (liquid_kind < 0.5) {
			// 入射点按解析的球面交点（网格是多边形，插值出来的点略在球面里面）
			float b = dot(v_obj_cam, rd);
			float disc = b * b - (dot(v_obj_cam, v_obj_cam) - lens_radius * lens_radius);
			vec3 entry = disc > 0.0 ? v_obj_cam + rd * (-b - sqrt(disc)) : normalize(v_obj_pos) * lens_radius;
			through_dir = normalize(obj_to_world * studio_sphere_dir(entry, rd, normalize(v_obj_normal)));
			behind = studio_blur(through_dir, studio_transmit_spread);
		} else {
			float outer = max(length(v_obj_pos.xz), 1e-4);
			float core = liquid_enabled ? outer * liquid_fill_tube : 0.0;
			behind = studio_tube(v_obj_pos, rd, outer, core, obj_to_world, tube_core);
			// 进了液体的那份：液体半透，透过去的光大致沿原方向
			through_dir = normalize(obj_to_world * rd);
			behind += tube_core * studio_radiance(through_dir);
		}
		behind *= studio_exposure;
	} else if (use_backdrop) {
		behind = backdrop_sample(uv, soften_uv, view_depth, INV_PROJECTION_MATRIX, FRAGCOORD.xy);
	} else {
		behind = vt_frosted_sample(screen_tex, depth_tex, uv, soften_uv, view_depth,
				INV_PROJECTION_MATRIX, FRAGCOORD.xy);
	}

	// 穿过圆截面的路径长 = 2r·cosθ
	float path = 2.0 * lens_radius * n_dot_v;
	vec3 transmit = behind * pow(max(absorb_tint.rgb, vec3(1e-4)), vec3(path));
	float rim = pow(1.0 - n_dot_v, rim_power) * rim_amount;
	transmit *= mix(vec3(1.0), rim_tint.rgb, rim);
	// 视空间法线 y 向上：下半球里看到的是上面亮的影棚
	float below = -NORMAL.y;
	transmit *= 1.0 + env_flip * below + center_gain * n_dot_v * n_dot_v;
	float bulge = length(NORMAL.xy);
	float crescent = max(below, 0.0) * smoothstep(caustic_band.x, mix(caustic_band.x, caustic_band.y, 0.7), bulge) * (1.0 - smoothstep(mix(caustic_band.x, caustic_band.y, 0.7), caustic_band.y, bulge));
	transmit += behind * caustic_amount * crescent * crescent;

	float fresnel = vt_fresnel(n_dot_v, f0);
	// 壳面反射的影棚（按壳的法线，液体模式改 NORMAL 之前算）
	vec3 shell_reflect = vec3(0.0);
	if (studio_transmit && studio_reflect > 0.0) {
		vec3 r_world = normalize(mat3(INV_VIEW_MATRIX) * reflect(-VIEW, NORMAL));
		shell_reflect = studio_radiance(r_world) * fresnel * studio_reflect;
	}
	vec3 albedo = body_color.rgb * body_amount;
	vec3 emission = transmit * (1.0 - fresnel) * (1.0 - body_amount);
	if (liquid_enabled) {
		mat3 obj_to_view = mat3(VIEW_MATRIX) * mat3(MODEL_MATRIX);
		vec3 surface_normal;
		vec3 liquid = liquid_eval(liquid_kind, liquid_seed, lens_radius, bubble_a, bubble_b, obj_to_view, surface_normal);
		if (tube_core >= 0.0) {
			// 管：液体的份额按折射后看进液面的比例（厚壁把液芯放大），乘液芯正中那条弦的不透明度
			liquid.x = tube_core * (1.0 - exp(-liquid_density_tube * 2.0 * liquid_fill_tube));
		}
		NORMAL = normalize(mix(NORMAL, normalize(obj_to_view * surface_normal), liquid.x * liquid_normal_mix));
		vec3 liquid_rgb = liquid_color.rgb * liquid.y;
		albedo = mix(albedo, liquid_rgb, liquid.x);
		vec3 liquid_light = liquid_rgb * liquid_glow;
		if (studio_transmit) {
			// 液体受影棚：按液面法线和穿过去的方向之间（studio_liquid_through）查，乳液把棚光散进来，不只靠场景灯
			vec3 look = normalize(mix(normalize(obj_to_world * surface_normal), through_dir, studio_liquid_through));
			liquid_light += liquid_rgb * studio_soft(look) * studio_liquid_gain;
		}
		emission = mix(emission, liquid_light * (1.0 - fresnel), liquid.x) + vec3(liquid.z);
	}
	ALBEDO = albedo;
	EMISSION = emission + shell_reflect;
	ROUGHNESS = roughness;
	SPECULAR = 0.5;
	float alpha = 1.0;
	if (tube_core >= 0.0 && tube_clear > 0.0) {
		// 管、颈的壁透出身后：液芯和轮廓那道折射暗边留着，其余按 tube_clear 变透
		float wall = (1.0 - min(tube_core, 1.0)) * smoothstep(0.0, tube_clear_edge, n_dot_v);
		alpha = 1.0 - tube_clear * wall;
	}
	ALPHA = fade * alpha;
}
