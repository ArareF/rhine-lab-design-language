// 不透明的黑色碎晶（L3 实体）：硬边、切面高光、缝隙透出来的光（docs/lab-notes/R4-orig.md）。
//
// 光是真的：切面是逐面法线的网格，低反照率，亮暗来自灯的漫反射（朝灯的面亮）、环境里的柔光箱和灯的镜面反射，转起来切面会一片片闪。
// 大切面上的碎纹：物体空间的 Voronoi，每格一个法线偏移和一个反照率，格子边界是硬的，读起来是一块块碎开的小切面，不用加几何。
// 橙光：物体内部有个光源（core_position）。离它越近越亮，只从缝隙（Voronoi 边界、面和面的接缝）和内芯漏出来，是自发光，不是灯。
//
// 顶点色：r 这个面的反照率倍数，g 粗糙度偏移，b 1 表示内部的芯，a 这个面的随机数。UV：重心坐标（第三个分量 1-u-v）。
//
// 深度：这个物体比玻璃板和悬浮印刷之间的缝隙大得多，真实深度会把悬浮印刷挡住。所以 DEPTH 写「压扁到缝隙里」的值：物体自己前后遮挡不变，整块又夹在玻璃板和悬浮印刷之间。
shader_type spatial;
render_mode blend_mix, depth_draw_always, cull_back, fog_disabled, shadows_disabled;

group_uniforms surface;
// 深色面的反照率（金属的 F0）
uniform vec4 body_color : source_color = vec4(0.14, 0.14, 0.145, 1.0);
// 碎纹里偶尔的浅色面
uniform vec4 pale_color : source_color = vec4(0.5, 0.5, 0.49, 1.0);
// 浅色面占多少（Voronoi 格子的随机数大于这个值）
uniform float pale_above : hint_range(0.0, 1.0) = 0.92;
uniform float metallic_amount : hint_range(0.0, 1.0) = 0.45;
uniform float roughness_amount : hint_range(0.0, 1.0) = 0.24;

group_uniforms chips;
// 碎纹格子的频率（每世界单位多少格）：竖向拉长
uniform vec3 chip_scale = vec3(2.4, 1.3, 2.4);
// 每格法线偏移多少
uniform float chip_tilt : hint_range(0.0, 1.5) = 0.55;
// 碎纹只在上半部分明显，下半部分是大块光面（物体局部 y 的区间：这以下几乎没有碎纹）
uniform vec2 chip_fade_y = vec2(-3.4, -1.2);
// 面和面接缝的磨损（重心坐标宽度、反照率）：切出来的边是亮的
uniform float edge_width = 0.02;
uniform float edge_albedo : hint_range(0.0, 1.0) = 0.3;

group_uniforms core;
// 物体内部的光源（物体空间，在转轴上，转动时不动）
uniform vec3 core_position = vec3(0.0, 0.88, 0.0);
uniform float core_radius = 0.58;
uniform vec3 core_color = vec3(2.6, 1.05, 0.22);
// 缝隙的宽度（Voronoi F2-F1）、缝隙有多亮、面接缝有多亮、面本身透出来多少、内芯多亮
uniform float crack_width = 0.05;
uniform float crack_gain = 2.0;
uniform float seam_gain = 0.8;
uniform float bleed_gain = 0.05;
uniform float inner_gain = 0.8;

group_uniforms reveal;
// 揭开：世界高度，这以下还没出现
uniform float clip_below = -100000.0;
// 切面发光的高度（世界单位）、颜色
uniform float cut_band = 0.12;
uniform vec3 cut_color = vec3(2.2, 1.9, 1.3);
// 物体淡出（0–1，显示值里的比例）
uniform float fade : hint_range(0.0, 1.0) = 1.0;

group_uniforms squash;
// 面板的原点和法线（世界空间，每帧写）
uniform vec3 plate_origin = vec3(0.0);
uniform vec3 plate_normal = vec3(0.0, 0.0, 1.0);
// 压扁：物体放到离面板多远，压成多薄
uniform float squash_center = 0.8;
uniform float squash_scale = 0.08;

varying vec3 v_model;
varying vec3 v_world;

// 白板的显示线性值（vt_display_decode 的锚点）。曲线是 s/(s+k)，所以场景值正比于 d/(1-d)
const float BG_DISPLAY = 0.83;
const float DARK_DISPLAY = 0.04;

vec3 hash3(vec3 p) {
	p = vec3(dot(p, vec3(127.1, 311.7, 74.7)), dot(p, vec3(269.5, 183.3, 246.1)), dot(p, vec3(113.5, 271.9, 124.6)));
	return fract(sin(p) * 43758.5453123);
}

// 返回 F2-F1；cell_random 是这一格的随机数
float chips(vec3 p, out vec3 cell_random) {
	vec3 base = floor(p);
	vec3 frac_part = p - base;
	float f1 = 8.0;
	float f2 = 8.0;
	cell_random = vec3(0.0);
	for (int z = -1; z <= 1; z++) {
		for (int y = -1; y <= 1; y++) {
			for (int x = -1; x <= 1; x++) {
				vec3 cell = vec3(float(x), float(y), float(z));
				vec3 d = cell + hash3(base + cell) - frac_part;
				float dist = dot(d, d);
				if (dist < f1) {
					f2 = f1;
					f1 = dist;
					cell_random = hash3(base + cell + 17.0);
				} else if (dist < f2) {
					f2 = dist;
				}
			}
		}
	}
	return sqrt(f2) - sqrt(f1);
}

void vertex() {
	v_model = VERTEX;
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if (v_world.y < clip_below) {
		discard;
	}
	vec3 cell_random;
	float gap = chips(v_model * chip_scale, cell_random);
	float chip_keep = smoothstep(chip_fade_y.x, chip_fade_y.y, v_model.y);
	vec3 tilt = (cell_random - 0.5) * 2.0 * chip_tilt * mix(0.15, 1.0, chip_keep);
	vec3 tilt_view = (VIEW_MATRIX * vec4(mat3(MODEL_MATRIX) * tilt, 0.0)).xyz;
	NORMAL = normalize(NORMAL + tilt_view);

	float bary = min(min(UV.x, UV.y), 1.0 - UV.x - UV.y);
	float seam = 1.0 - smoothstep(0.0, edge_width, bary);
	float pale = step(pale_above, cell_random.x) * chip_keep;
	vec3 albedo = mix(body_color.rgb, pale_color.rgb, pale) * COLOR.r;
	// 只有一部分面的边是崩开的，都亮就成线框了
	albedo = mix(albedo, max(albedo, vec3(edge_albedo)), seam * step(0.72, COLOR.a));
	ALBEDO = albedo;
	METALLIC = metallic_amount;
	ROUGHNESS = clamp(roughness_amount + COLOR.g, 0.04, 1.0);

	float to_core = distance(v_model, core_position);
	float glow = exp(-to_core * to_core / (core_radius * core_radius));
	float crack = (1.0 - smoothstep(0.0, crack_width, gap)) * chip_keep;
	vec3 emission = core_color * glow * (bleed_gain + crack * crack_gain + seam * seam_gain + COLOR.b * inner_gain);
	float cut = 1.0 - smoothstep(0.0, cut_band, v_world.y - clip_below);
	EMISSION = emission + cut_color * cut;

	// 淡出在显示值里算：场景值里 50% 透明的黑叠在白板上几乎就是白了
	float display = mix(BG_DISPLAY, DARK_DISPLAY, fade);
	ALPHA = 1.0 - (display / (1.0 - display)) / (BG_DISPLAY / (1.0 - BG_DISPLAY));

	// 压扁的深度：沿视线走到压扁以后的那个面
	vec3 origin_view = (VIEW_MATRIX * vec4(plate_origin, 1.0)).xyz;
	vec3 normal_view = normalize((VIEW_MATRIX * vec4(plate_normal, 0.0)).xyz);
	float height = dot(VERTEX - origin_view, normal_view);
	float squashed = squash_center + (height - squash_center) * squash_scale;
	float along = (squashed + dot(origin_view, normal_view)) / dot(VERTEX, normal_view);
	vec4 clip = PROJECTION_MATRIX * vec4(VERTEX * along, 1.0);
	DEPTH = clip.z / clip.w;
}
