// 透明薄壳（L2 透明层）：太阳球这类「里面有纹理的玻璃泡」（docs/lab-notes/R4-departments.md）。
//
// 为什么不用 glass_bead：那是实心玻璃珠，整个面都换成读屏幕的透射色，白底上读出来是一颗奶白球。薄壳真正的样子是：
//   正对相机的地方几乎什么都不挡，后面的蚀刻、底纹都还在（所以用预乘混合，不把后面盖掉）；
//   轮廓上光路斜着穿过玻璃，才有折射（读屏幕纹理，只在贴边那一圈）和菲涅尔的环境反射（走 Godot 的镜面，ALBEDO 是 0，没有漫反射）；
//   前后两层壳上的纹理跟着转、有视差，这是「看得穿」的主要线索。
// 颜色在显示值里合成（不然半透明的深色在场景值里混，曲线一压就没了），再反算成「挡掉多少背景 + 加多少光」。
//
// 网格用单位球放大（SphereMesh，半径 1 也行，方向只看 VERTEX 的方向）。同一个着色器画三份：back_side 画后半壳，echo 画倒影。
shader_type spatial;
render_mode blend_premul_alpha, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

#include "res://addons/vitrine/shaders/include/vt_glass.gdshaderinc"
#include "res://addons/vitrine/shaders/include/vt_display_decode.gdshaderinc"

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap, repeat_disable;

// 画哪一层：false 前半壳，true 后半壳（从里面看）
uniform bool back_side = false;
// 倒影：只留纹理，往下淡出
uniform bool echo = false;
uniform float echo_strength : hint_range(0.0, 1.0) = 0.36;
uniform vec2 echo_fade_y = vec2(-0.25, 0.75);

group_uniforms veil;
// 球心一层很薄的白（里面的光把壳照亮），往轮廓退到 0。这一层多了就是奶白球
uniform float veil_amount : hint_range(0.0, 1.0) = 0.62;
uniform float veil_power = 1.1;
// 白里的灰色云絮
uniform vec4 cloud_color : source_color = vec4(0.72, 0.72, 0.71, 1.0);
uniform float cloud_amount : hint_range(0.0, 1.0) = 0.3;

group_uniforms veins;
// 深色纹（壳上的裂纹、烟丝）
uniform vec4 dark_color : source_color = vec4(0.16, 0.17, 0.17, 1.0);
uniform float dark_amount : hint_range(0.0, 1.0) = 0.85;
// 烟丝叠起来的地方可以比 1 浓
uniform float dark_gain = 1.5;
uniform float dark_scale = 2.4;
// 烟丝的粗细：指数越大越细
uniform float vein_sharp = 24.0;
// 深色纹集中在贴边那一圈（|n.xy| 的区间）
uniform vec2 dark_rim = vec2(0.6, 0.98);
// 橙色纹
uniform vec4 fire_color : source_color = vec4(0.74, 0.43, 0.12, 1.0);
uniform float fire_amount : hint_range(0.0, 1.0) = 0.9;
uniform float fire_scale = 3.6;
// 后半壳的纹理比前半壳淡
uniform float back_strength : hint_range(0.0, 1.0) = 0.42;

group_uniforms star;
// 中心的放射纹：中心（相对球心的偏移，单位是半径）、花的半径、细线的半径
uniform vec2 star_center = vec2(-0.065, 0.015);
uniform float star_radius = 0.27;
uniform float ray_radius = 0.48;
uniform float star_amount : hint_range(0.0, 1.0) = 0.9;
// 外圈的短刻度：半径区间、多少根、亮的扇区转多快（度 / 秒，跟 spin 走）
uniform vec2 tick_band = vec2(0.76, 0.88);
uniform float tick_count = 160.0;
uniform float tick_amount : hint_range(0.0, 1.0) = 0.42;
uniform float spin_deg = 0.0;

group_uniforms rim;
// 贴边那一圈：折射（UV）和透过去的颜色
uniform vec2 rim_band = vec2(0.93, 0.995);
uniform float rim_refraction = 0.018;
uniform vec4 rim_tint : source_color = vec4(0.8, 0.8, 0.79, 1.0);
// 轮廓细线
uniform vec4 edge_color : source_color = vec4(0.35, 0.36, 0.36, 1.0);
uniform float edge_amount : hint_range(0.0, 1.0) = 0.7;
uniform float specular_amount : hint_range(0.0, 1.0) = 0.2;
uniform float roughness : hint_range(0.0, 1.0) = 0.06;

group_uniforms state;
// 整体淡出
uniform float fade : hint_range(0.0, 1.0) = 1.0;
// 世界坐标 y 低于这个值的部分不画（自上而下揭开）
uniform float clip_below = -1000000.0;
group_uniforms;

varying vec3 v_dir;
varying float v_world_y;
// 球心在视空间的位置：球离画面中心远时，「正对相机」的方向不是 -Z
varying vec3 v_center_view;

void vertex() {
	v_dir = normalize(VERTEX);
	v_world_y = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
	v_center_view = (MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
}

float hash31(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.71, 0.113, 0.419));
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float noise3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash31(i), hash31(i + vec3(1.0, 0.0, 0.0)), f.x),
			mix(hash31(i + vec3(0.0, 1.0, 0.0)), hash31(i + vec3(1.0, 1.0, 0.0)), f.x), f.y),
			mix(mix(hash31(i + vec3(0.0, 0.0, 1.0)), hash31(i + vec3(1.0, 0.0, 1.0)), f.x),
			mix(hash31(i + vec3(0.0, 1.0, 1.0)), hash31(i + vec3(1.0, 1.0, 1.0)), f.x), f.y), f.z);
}

float fbm3(vec3 p) {
	float sum = 0.0;
	float weight = 0.5;
	for (int i = 0; i < 4; i++) {
		sum += noise3(p) * weight;
		p = p * 2.07 + vec3(1.7, 9.2, 3.3);
		weight *= 0.5;
	}
	return sum;
}

// 烟丝：扭过的噪声穿过 0.5 的地方最浓，往两边很快淡掉。没有硬边，读起来是水里的墨，不是地图上的海岸线。sharp 越大越细
float wisp(vec3 p, float sharp) {
	vec3 warp = vec3(fbm3(p + vec3(1.3, 4.1, 7.7)), fbm3(p + vec3(5.2, 1.7, 2.9)), fbm3(p + vec3(8.3, 2.8, 6.1)));
	float field = fbm3(p + warp * 2.0);
	return pow(1.0 - abs(2.0 * field - 1.0), sharp);
}

// 中心的放射花：一圈长短不一的刺 + 一圈很细的线
void star_mask(vec2 q, out float petals, out float rays) {
	float r = length(q);
	float angle = atan(q.y, q.x);
	float fan = angle / VT_TAU * 30.0;
	float cell = floor(fan);
	float across = abs(fract(fan) - 0.5) * 2.0;
	float reach = star_radius * (0.45 + 0.75 * hash31(vec3(cell, 3.0, 7.0)));
	float taper = 1.0 - smoothstep(0.0, 1.0, r / max(reach, 0.001));
	petals = (1.0 - smoothstep(0.05 + 0.45 * taper, 0.3 + 0.45 * taper, across)) * step(r, reach) * sqrt(taper);
	// 花心一团
	petals = max(petals, (1.0 - smoothstep(0.0, star_radius * 0.5, r)) * 0.55);
	float fine = abs(fract(angle / VT_TAU * 96.0) - 0.5) * 2.0;
	float fine_reach = ray_radius * (0.55 + 0.45 * hash31(vec3(floor(angle / VT_TAU * 96.0), 1.0, 5.0)));
	rays = smoothstep(0.82, 0.97, 1.0 - fine) * (1.0 - smoothstep(fine_reach * 0.6, fine_reach, r)) * smoothstep(star_radius * 0.3, star_radius * 0.8, r);
}

// 外圈的短刻度：只有几个扇区亮
float tick_mask(vec2 q) {
	float r = length(q);
	float angle = atan(q.y, q.x) + radians(spin_deg) * 0.6;
	float line = abs(fract(angle / VT_TAU * tick_count) - 0.5) * 2.0;
	float dash = smoothstep(0.72, 0.9, line);
	float cell = floor(angle / VT_TAU * tick_count);
	float length_jitter = 0.5 + 0.5 * hash31(vec3(cell, 2.0, 11.0));
	float band = smoothstep(tick_band.x, tick_band.x + 0.01, r) * (1.0 - smoothstep(mix(tick_band.x, tick_band.y, length_jitter), mix(tick_band.x, tick_band.y, length_jitter) + 0.01, r));
	float sector = smoothstep(0.1, 0.35, sin(angle * 2.0 + 0.8) * 0.5 + sin(angle * 5.0) * 0.25);
	return dash * band * sector;
}

// 显示线性值 ← 场景值（vt_display_to_scene 的反函数）
vec3 scene_to_display(vec3 scene) {
	float peak = max(max(scene.r, scene.g), scene.b);
	if (peak <= 0.0) {
		return vec3(0.0);
	}
	float k = VT_ANCHOR_IN * (1.0 - VT_ANCHOR_OUT) / VT_ANCHOR_OUT;
	return scene * (1.0 / (peak + k));
}

void fragment() {
	if (v_world_y < clip_below) {
		discard;
	}
	if (!echo && FRONT_FACING == back_side) {
		discard;
	}
	// 法线在「看向球心的平面」上的投影：轮廓上长度是 1，球心是 0
	vec3 axis = normalize(-v_center_view);
	vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), axis));
	vec3 lift = cross(axis, side);
	vec2 q = vec2(dot(NORMAL, side), dot(NORMAL, lift));
	float r = length(q);
	float n_dot_v = clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);

	vec3 behind_scene = texture(screen_tex, SCREEN_UV).rgb;
	vec3 base = scene_to_display(behind_scene);
	vec3 shown = base;

	float strength = back_side ? back_strength : 1.0;
	float hide_body = (echo || back_side) ? 0.0 : 1.0;

	// 球心的薄白和云絮（只在前半壳）
	float body = pow(max(1.0 - r * r, 0.0), veil_power);
	if (hide_body > 0.5) {
		// 云絮是碎的：大片的明暗上面再叠一层细丝
		float cloud = smoothstep(0.42, 0.62, fbm3(v_dir * 4.0 + vec3(2.0))) * 0.45 + wisp(v_dir * 5.0 + vec3(5.0), 7.0) * 0.8;
		shown = mix(shown, vec3(1.0), veil_amount * body);
		shown = mix(shown, cloud_color.rgb, cloud_amount * cloud * body);
	}

	// 深色纹：贴边那一圈多
	float dark_mask = smoothstep(dark_rim.x, dark_rim.y, r) * 0.85 + 0.15;
	float dark_patch = smoothstep(0.38, 0.58, fbm3(v_dir * 1.4 + vec3(4.0, 1.0, 0.0)));
	float sharp = echo ? vein_sharp * 0.6 : vein_sharp;
	float dark = (wisp(v_dir * dark_scale, sharp) + 0.6 * wisp(v_dir * dark_scale * 2.3 + vec3(3.0), sharp * 0.8)) * dark_mask * mix(0.15, 1.0, dark_patch);
	shown = mix(shown, dark_color.rgb, clamp(dark * dark_gain * dark_amount * strength, 0.0, 1.0));

	// 橙色纹：中段多，一片片的
	float fire_patch = smoothstep(0.44, 0.6, fbm3(v_dir * 2.6 + vec3(0.0, 6.0, 3.0)));
	float fire = (wisp(v_dir * fire_scale + vec3(11.0), sharp * 1.5) + 0.7 * wisp(v_dir * fire_scale * 2.2 + vec3(7.0), sharp)) * fire_patch * (1.0 - smoothstep(0.86, 0.98, r));
	shown = mix(shown, fire_color.rgb, clamp(fire * fire_amount * strength, 0.0, 1.0));

	if (!back_side && !echo) {
		float petals;
		float rays;
		star_mask(q - star_center, petals, rays);
		float haze = 1.0 - smoothstep(0.0, star_radius * 1.15, length(q - star_center));
		shown = mix(shown, mix(fire_color.rgb, vec3(1.0), 0.25), haze * sqrt(haze) * star_amount * 0.8);
		shown = mix(shown, fire_color.rgb, clamp(petals * star_amount, 0.0, 1.0));
		shown = mix(shown, mix(fire_color.rgb, vec3(1.0), 0.35), clamp(rays * star_amount * 0.75, 0.0, 1.0));
		shown = mix(shown, fire_color.rgb, clamp(tick_mask(q) * tick_amount, 0.0, 1.0));
	}

	// 贴边那一圈：光路斜着穿过玻璃，后面的东西折过来、被吃掉一点
	float rim_part = 0.0;
	if (!echo && !back_side) {
		rim_part = smoothstep(rim_band.x, rim_band.y, r);
		vec2 bent_uv = clamp(SCREEN_UV - q * rim_refraction * rim_part, vec2(0.0), vec2(1.0));
		vec3 bent = scene_to_display(texture(screen_tex, bent_uv).rgb) * rim_tint.rgb;
		shown = mix(shown, bent, rim_part * 0.8);
		shown = mix(shown, edge_color.rgb, edge_amount * smoothstep(0.975, 0.998, r));
	}

	// 倒影：纹理留一部分，往下淡出
	float keep = fade;
	if (echo) {
		keep *= echo_strength * smoothstep(echo_fade_y.x, echo_fade_y.y, v_dir.y);
	}
	shown = mix(base, shown, keep);

	// 显示值 → 「挡掉多少背景 + 加多少光」：比背景暗的只挡，比背景亮的只加
	vec3 target_scene = vt_display_to_scene(clamp(shown, vec3(0.0), vec3(1.0)));
	vec3 ratio = target_scene / max(behind_scene, vec3(0.001));
	float block = clamp(1.0 - min(min(ratio.r, ratio.g), ratio.b), 0.0, 1.0);
	vec3 added = max(target_scene - behind_scene * (1.0 - block), vec3(0.0));

	ALBEDO = vec3(0.0);
	EMISSION = added;
	ALPHA = block;
	ROUGHNESS = roughness;
	SPECULAR = (back_side || echo) ? 0.0 : specular_amount * fade;
}
