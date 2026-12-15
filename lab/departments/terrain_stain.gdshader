// SCIEN 的地形图（docs/lab-notes/R4-scien.md）：面板透视平面上的一块地面，上面有棕色色块、网格、几个圈。
// 原片这块地面是平面合成做的（量过：透视比真 3D 弱），四角量出来算一个单应矩阵就对上了，所以这里是一张贴在面板上的四边形，片元里把「面板局部坐标」换算到「地面坐标」。
// 棕色和网格跟着 spin 转（量过：每秒约 17.6°，色块在地面坐标里几乎不动，只是慢慢长出深色核心），圈不转。
// 不受灯：和悬浮印刷一样是印上去的。颜色在显示值里合成，再按「背后是底色」反算成场景值（同 print_sheet）。
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

#include "res://addons/vitrine/shaders/include/vt_display_decode.gdshaderinc"

const vec3 ASSUMED_BEHIND = vec3(0.83, 0.79, 0.77);

// 面板局部 xy → 地面坐标（±1 是网格那块方）：单应矩阵的三行
uniform vec3 ground_row_0 = vec3(1.0, 0.0, 0.0);
uniform vec3 ground_row_1 = vec3(0.0, 1.0, 0.0);
uniform vec3 ground_row_2 = vec3(0.0, 0.0, 1.0);
// 这张四边形中心的面板局部坐标
uniform vec2 quad_center = vec2(0.0);
uniform float spin_deg = 0.0;
uniform float fade : hint_range(0.0, 1.0) = 1.0;

group_uniforms stain;
// 可换的色块来源：横排 atlas_keys 格，R 覆盖度、G 深色核心；has_atlas 是 false 时用程序噪声
uniform bool has_atlas = false;
uniform sampler2D stain_atlas : filter_linear, repeat_disable;
uniform float atlas_keys = 1.0;
// 走到第几格（小数就在相邻两格之间混）
uniform float key_pos = 0.0;
// 图集覆盖的地面范围（±）
uniform float atlas_reach = 1.1;
// 程序噪声时：缓慢变形的时刻
uniform float noise_time = 0.0;
// 浅棕（边上、网纹的底）、中棕、核心
uniform vec4 pale_color : source_color = vec4(0.89, 0.77, 0.66, 1.0);
uniform vec4 stain_color : source_color = vec4(0.8, 0.62, 0.48, 1.0);
uniform vec4 core_color : source_color = vec4(0.5, 0.4, 0.31, 1.0);
// 颜色有多深（0 只有浅棕，1 到中棕）：原片刚出来时淡，4 秒左右才到位
uniform float tone : hint_range(0.0, 1.0) = 1.0;
// 覆盖度多少算边
uniform vec2 edge_range = vec2(0.06, 0.42);
uniform float edge_noise = 0.34;
// 细网纹：周期（地面单位）、深浅、颜色
uniform float net_period = 0.024;
uniform float net_amount = 0.55;
uniform vec4 net_color : source_color = vec4(0.72, 0.47, 0.31, 1.0);
// 刚揭开时整块发亮发黄（1 最亮），很快退掉
uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform vec4 flash_color : source_color = vec4(0.97, 0.82, 0.62, 1.0);

group_uniforms grid;
uniform float grid_cells = 15.0;
uniform vec4 grid_color : source_color = vec4(0.33, 0.34, 0.34, 0.44);
uniform float grid_width_px = 0.85;
// 副线（每两根主线之间一根，只有一个方向）
uniform float sub_amount = 0.4;
uniform float dot_radius_px = 1.15;
// 网格压在棕色上要淡一些
uniform float grid_on_stain = 0.55;

group_uniforms rings;
// 四个圈：xy 圆心（地面坐标）、z 半径、w 线宽（px）
uniform vec4 ring_main = vec4(-0.01, -0.112, 1.343, 2.4);
uniform vec4 ring_outer = vec4(-0.02, -0.1, 1.51, 1.0);
uniform vec4 ring_top = vec4(-0.043, -0.871, 0.851, 1.2);
uniform vec4 ring_bottom = vec4(0.041, 1.03, 0.445, 1.2);
uniform vec4 ring_color : source_color = vec4(0.4, 0.41, 0.41, 0.8);
uniform float ring_faint = 0.55;
// 圈从圆心长出来：0 没有，1 到位
uniform float ring_main_open = 1.0;
uniform float ring_rest_open = 1.0;
uniform float ring_dot_turn = 0.0;
uniform float ring_dot_radius_px = 1.5;

group_uniforms ripple;
// 定位针脚下的白斑和两圈涟漪（地面坐标，跟着转）
uniform vec2 ripple_at = vec2(0.0);
uniform float ripple_open : hint_range(0.0, 1.0) = 0.0;
uniform float ripple_radius = 0.1;

group_uniforms reveal;
// 揭开：切面在面板局部 y 上从上往下走，切面以下还没有。切面贴着一条亮线，上面一段发白、带碎屑
uniform float clip_y = -1000.0;
uniform float band_height = 1.0;
uniform vec4 cut_color : source_color = vec4(1.0, 0.93, 0.62, 1.0);
// 整块发亮只在切面上方这么高（局部单位）
uniform float flash_height = 2.6;

varying vec2 v_local;


void vertex() {
	v_local = VERTEX.xy + quad_center;
}


float hash12(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}


float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash12(i), hash12(i + vec2(1.0, 0.0)), u.x), mix(hash12(i + vec2(0.0, 1.0)), hash12(i + vec2(1.0, 1.0)), u.x), u.y);
}


float fbm(vec2 p) {
	float sum = 0.0;
	float amp = 0.5;
	for (int i = 0; i < 4; i++) {
		sum += amp * value_noise(p);
		p = p * 2.03 + vec2(17.3, 9.1);
		amp *= 0.5;
	}
	return sum;
}


// 恒定屏幕宽度的线：d 是地面上到线的距离，per_px 是一个像素对应多少地面距离
float line_mask(float d, float per_px, float width_px) {
	float px = abs(d) / max(per_px, 1e-5);
	return 1.0 - smoothstep(width_px * 0.5 - 0.5, width_px * 0.5 + 0.5, px);
}


// 一组等距的线：比一个像素还密时退化成平均覆盖度，不闪
float lines_mask(float x, float period, float per_px, float width_px) {
	float m = line_mask((fract(x / period + 0.5) - 0.5) * period, per_px, width_px);
	float coverage = clamp(width_px * per_px / period, 0.0, 1.0);
	return mix(m, coverage, smoothstep(0.35, 0.8, per_px * 2.0 / period));
}


// 程序噪声的色块：没有本地图集时用。放大倍数、阈值是看图定的
void procedural_stain(vec2 g, out float cover, out float core) {
	vec2 warp = vec2(fbm(g * 1.6 + vec2(noise_time * 0.05, 3.1)), fbm(g * 1.6 + vec2(7.7, noise_time * 0.04)));
	float n = fbm(g * 2.1 + warp * 1.2 + vec2(0.0, noise_time * 0.02));
	float falloff = 1.0 - smoothstep(0.35, 1.0, length(g * vec2(1.0, 1.08)));
	float limit = 1.0 - smoothstep(0.68, 0.96, length(g));
	cover = smoothstep(0.3, 0.52, n * 0.7 + falloff * 0.45) * limit;
	core = smoothstep(0.58, 0.72, fbm(g * 1.9 + warp + 11.0) * 0.8 + falloff * 0.26) * limit;
}


void sample_stain(vec2 g, out float cover, out float core) {
	if (!has_atlas) {
		procedural_stain(g, cover, core);
		return;
	}
	vec2 uv = (g / atlas_reach) * 0.5 + 0.5;
	if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0) {
		cover = 0.0;
		core = 0.0;
		return;
	}
	float last = atlas_keys - 1.0;
	float pos = clamp(key_pos, 0.0, last);
	float a = floor(pos);
	float b = min(a + 1.0, last);
	vec2 sample_a = texture(stain_atlas, vec2((uv.x + a) / atlas_keys, uv.y)).rg;
	vec2 sample_b = texture(stain_atlas, vec2((uv.x + b) / atlas_keys, uv.y)).rg;
	vec2 mixed = mix(sample_a, sample_b, pos - a);
	cover = mixed.r;
	core = mixed.g;
}


// 预乘累加：src 以 alpha a 盖上去
void over(inout vec3 premul, inout float alpha, vec3 src, float a) {
	premul = src * a + premul * (1.0 - a);
	alpha = a + alpha * (1.0 - a);
}


float ring_line(vec2 uv, vec4 ring, float open, float width_scale) {
	if (open <= 0.0) {
		return 0.0;
	}
	float f = length(uv - ring.xy);
	float per_px = fwidth(f);
	return line_mask(f - ring.z * open, per_px, ring.w * width_scale);
}


// 圈上的小黑点：按角度等分，每格一个、位置错开，有的格子空着
float ring_dots(vec2 uv, vec4 ring, float open, float seed, float count) {
	if (open < 0.99) {
		return 0.0;
	}
	vec2 d = uv - ring.xy;
	float turns = atan(d.y, d.x) / 6.28318 + ring_dot_turn;
	float cell = floor(turns * count);
	float present = step(0.45, hash12(vec2(mod(cell, count), seed)));
	float at = (cell + 0.2 + 0.6 * hash12(vec2(seed, mod(cell, count)))) / count - ring_dot_turn;
	vec2 center = ring.xy + ring.z * vec2(cos(at * 6.28318), sin(at * 6.28318));
	float px = length((uv - center) / max(fwidth(uv), vec2(1e-5)));
	return present * (1.0 - smoothstep(ring_dot_radius_px - 0.6, ring_dot_radius_px + 0.6, px));
}


void fragment() {
	if (v_local.y < clip_y) {
		discard;
	}
	vec3 h = vec3(dot(ground_row_0, vec3(v_local, 1.0)), dot(ground_row_1, vec3(v_local, 1.0)), dot(ground_row_2, vec3(v_local, 1.0)));
	vec2 uv = h.xy / h.z;
	float angle = radians(spin_deg);
	float co = cos(angle);
	float si = sin(angle);
	// 转回去：棕色、网格都是在这个不转的坐标里写的
	vec2 g = vec2(co * uv.x + si * uv.y, -si * uv.x + co * uv.y);
	vec2 per_px = fwidth(g);

	float band = 1.0 - smoothstep(0.0, band_height, v_local.y - clip_y);
	band = clip_y > -999.0 ? band : 0.0;
	float inside = step(abs(g.x), 1.0) * step(abs(g.y), 1.0);

	vec3 premul = vec3(0.0);
	float alpha = 0.0;

	// ---- 棕色 ----
	float cover;
	float core;
	sample_stain(g, cover, core);
	float rough = fbm(g * 60.0) - 0.5;
	float edged = smoothstep(edge_range.x, edge_range.y, cover + rough * edge_noise * (1.0 - smoothstep(0.4, 0.8, cover)));
	float net_x = lines_mask(g.x, net_period, per_px.x, 1.0);
	float net_y = lines_mask(g.y, net_period, per_px.y, 1.0);
	float net = max(net_x, net_y);
	// 边上是一圈网点：越靠边越只剩网纹
	float dotted = mix(net * 0.9, 1.0, smoothstep(0.35, 0.95, edged));
	core = smoothstep(0.02, 0.85, core);
	vec3 body = mix(pale_color.rgb, stain_color.rgb, smoothstep(0.28, 0.6, cover) * tone);
	body = mix(body, net_color.rgb, net * net_amount * (1.0 - core) * smoothstep(0.1, 0.7, value_noise(g * 5.0 + 3.0)));
	body = mix(body, core_color.rgb, core);
	// 揭开：整块先亮、切面附近边上发白
	float flash_here = clip_y > -999.0 ? 1.0 - smoothstep(0.0, flash_height, v_local.y - clip_y) : 1.0;
	body = mix(body, flash_color.rgb, flash * flash_here * (1.0 - core * 0.5));
	float stain_alpha = edged * dotted;
	over(premul, alpha, body, stain_alpha);
	// 边上一圈白（比色块往外多一点）
	float white_rim = band * smoothstep(0.0, 0.1, cover) * (1.0 - smoothstep(0.22, 0.5, cover));
	over(premul, alpha, vec3(1.0), white_rim);

	// ---- 网格 ----
	float grid_x = lines_mask(g.x, 2.0 / grid_cells, per_px.x, grid_width_px);
	float grid_y = max(lines_mask(g.y, 2.0 / grid_cells, per_px.y, grid_width_px), lines_mask(g.y, 1.0 / grid_cells, per_px.y, grid_width_px * 0.7) * sub_amount);
	float grid = max(grid_x, grid_y);
	float clip_soft = line_mask(max(abs(g.x), abs(g.y)) - 1.0, max(per_px.x, per_px.y), 2.0);
	float grid_inside = max(inside, clip_soft);
	vec2 cell = (fract(g * grid_cells * 0.5 + 0.5) - 0.5) / (grid_cells * 0.5);
	float grid_dot = 1.0 - smoothstep(dot_radius_px - 0.6, dot_radius_px + 0.6, length(cell / max(per_px, vec2(1e-5))));
	vec3 grid_tint = mix(grid_color.rgb, vec3(1.0), band);
	over(premul, alpha, grid_tint, grid * grid_color.a * grid_inside * mix(1.0, grid_on_stain, edged) * (1.0 - band * 0.2));
	over(premul, alpha, grid_tint, grid_dot * inside * min(grid_color.a * 1.3, 1.0));
	// 切面上方的白碎屑
	float dust = step(0.72, value_noise(g * 90.0)) * band * band * inside * (1.0 - edged);
	over(premul, alpha, vec3(1.0), dust * 0.85);

	// ---- 定位针的白斑、涟漪 ----
	if (ripple_open > 0.0) {
		float d = length(g - ripple_at);
		float glow = (1.0 - smoothstep(ripple_radius * 0.25, ripple_radius * 0.8, d)) * ripple_open;
		over(premul, alpha, vec3(1.0), glow * 0.92);
		float per = fwidth(d);
		over(premul, alpha, vec3(1.0), line_mask(d - ripple_radius * 1.05 * ripple_open, per, 1.6) * ripple_open * 0.9);
		over(premul, alpha, vec3(1.0), line_mask(d - ripple_radius * 1.5 * ripple_open, per, 1.2) * ripple_open * 0.7);
	}

	// ---- 圈（不转）----
	float rings_alpha = ring_line(uv, ring_main, ring_main_open, 1.0) * ring_color.a;
	over(premul, alpha, ring_color.rgb, rings_alpha);
	float faint = ring_color.a * ring_faint;
	over(premul, alpha, ring_color.rgb, ring_line(uv, ring_outer, ring_rest_open, 1.0) * faint);
	over(premul, alpha, ring_color.rgb, ring_line(uv, ring_top, ring_rest_open, 1.0) * faint);
	over(premul, alpha, ring_color.rgb, ring_line(uv, ring_bottom, ring_rest_open, 1.0) * faint);
	vec3 dot_tint = ring_color.rgb * 0.6;
	float dots = ring_dots(uv, ring_main, ring_main_open, 1.0, 14.0) + ring_dots(uv, ring_outer, ring_rest_open, 2.0, 6.0) + ring_dots(uv, ring_top, ring_rest_open, 3.0, 9.0) + ring_dots(uv, ring_bottom, ring_rest_open, 4.0, 6.0);
	over(premul, alpha, dot_tint, clamp(dots, 0.0, 1.0) * ring_color.a);

	// ---- 切面的亮线 ----
	if (clip_y > -999.0) {
		float cut = line_mask(v_local.y - clip_y, fwidth(v_local.y), 14.0);
		float across = inside * max(edged, 0.6);
		over(premul, alpha, cut_color.rgb, cut * across);
	}

	float shown = alpha * fade;
	if (shown < 0.002) {
		discard;
	}
	vec3 straight = premul / max(alpha, 0.001);
	vec3 mixed = mix(ASSUMED_BEHIND, clamp(straight, vec3(0.0), vec3(1.0)), shown);
	vec3 behind = vt_display_to_scene(ASSUMED_BEHIND);
	ALBEDO = max((vt_display_to_scene(mixed) - behind * (1.0 - shown)) / max(shown, 0.001), vec3(0.0));
	ALPHA = shown;
}
