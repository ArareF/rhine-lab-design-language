// 浅青玻璃片（L2 透明层，主任卡的底）：真透光，背后的东西穿过来被染上一点冷色；片里有低频的云纹（玻璃里的乳浊，不是贴图）；厚度边偏绿、更暗。正面可以印一张图（立绘），wipe 从上往下揭开。
// 网格用 VtRoundedBoxMesh，局部原点在中心，正面朝 +Z。pane_size 要和网格一致。
shader_type spatial;
render_mode blend_mix, depth_draw_always, cull_back, fog_disabled, shadows_disabled;

#include "res://addons/vitrine/shaders/include/vt_glass.gdshaderinc"
#include "res://addons/vitrine/shaders/include/vt_display_decode.gdshaderinc"

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;

uniform vec3 pane_size = vec3(7.0, 6.5, 0.12);
// 穿过一层的透射色：浅青
uniform vec4 tint : source_color = vec4(0.93, 0.975, 0.98, 1.0);
// 穿过的时候略微糊一点（世界单位）
uniform float haze_radius = 0.05;
// 云纹：乳白和偏青的两种浓度、尺度（世界单位）、对比度
uniform vec4 cloud_light : source_color = vec4(0.97, 0.985, 0.985, 1.0);
uniform vec4 cloud_deep : source_color = vec4(0.82, 0.92, 0.94, 1.0);
uniform float cloud_scale = 1.3;
uniform float cloud_amount : hint_range(0.0, 1.0) = 0.55;
// 乳浊：片本身把透过来的影棚光散开，亮度和背后是什么关系不大（显示值），0 就是纯透射
uniform vec4 opal_color : source_color = vec4(0.91, 0.957, 0.96, 1.0);
uniform float opal_amount : hint_range(0.0, 1.0) = 0.0;
// 受灯的乳白量：灯照到的一侧更亮
uniform float milk_amount : hint_range(0.0, 1.0) = 0.12;
// 厚度边的透射色（沿厚边看进去，路径长，偏绿）
uniform vec4 edge_tint : source_color = vec4(0.86, 0.93, 0.9, 1.0);
uniform vec2 edge_range = vec2(0.1, 0.6);
uniform float f0 : hint_range(0.0, 1.0) = 0.04;
uniform float roughness : hint_range(0.0, 1.0) = 0.25;
// 印在正面的图（显示值，带 alpha）
uniform sampler2D print_texture : filter_linear_mipmap_anisotropic, repeat_disable, hint_default_transparent;
uniform bool has_print = false;
uniform vec4 print_rect = vec4(0.0, 0.0, 1.0, 1.0);
// 印刷从上往下揭开的进度
uniform float wipe : hint_range(0.0, 1.0) = 1.0;

varying vec3 v_local_pos;
varying vec3 v_local_normal;

void vertex() {
	v_local_pos = VERTEX;
	v_local_normal = NORMAL;
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = fract(sin(dot(i, vec2(127.1, 311.7))) * 43758.5453);
	float b = fract(sin(dot(i + vec2(1.0, 0.0), vec2(127.1, 311.7))) * 43758.5453);
	float c = fract(sin(dot(i + vec2(0.0, 1.0), vec2(127.1, 311.7))) * 43758.5453);
	float d = fract(sin(dot(i + vec2(1.0, 1.0), vec2(127.1, 311.7))) * 43758.5453);
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float cloud(vec2 p) {
	float sum = 0.0;
	float weight = 0.5;
	for (int i = 0; i < 4; i++) {
		sum += value_noise(p) * weight;
		p = p * 2.03 + vec2(3.1, 1.7);
		weight *= 0.5;
	}
	return sum;
}

void fragment() {
	vec3 local_normal = normalize(v_local_normal);
	float n_dot_v = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float view_depth = -VERTEX.z;
	float radius_uv = vt_world_to_screen_uv(haze_radius, view_depth, PROJECTION_MATRIX);
	vec3 behind = vt_frosted_sample(screen_tex, depth_tex, SCREEN_UV, radius_uv, view_depth, INV_PROJECTION_MATRIX, FRAGCOORD.xy);

	// 云纹扭一下，带一点拉丝
	vec2 p = v_local_pos.xy / cloud_scale;
	p += vec2(cloud(p + 7.3), cloud(p + 2.1)) * 1.4;
	float c = smoothstep(0.28, 0.72, cloud(p));
	vec3 inside = mix(cloud_deep.rgb, cloud_light.rgb, c);
	vec3 cloudy = mix(vec3(1.0), inside, cloud_amount);
	vec3 transmit = mix(behind * tint.rgb * cloudy, vt_display_to_scene(opal_color.rgb * cloudy), opal_amount);

	float edge = smoothstep(edge_range.x, edge_range.y, length(local_normal.xy));
	transmit *= mix(vec3(1.0), edge_tint.rgb, edge);

	vec3 printed = vec3(0.0);
	float print_alpha = 0.0;
	if (has_print) {
		vec2 uv = vec2(v_local_pos.x / pane_size.x + 0.5, 0.5 - v_local_pos.y / pane_size.y);
		vec2 print_uv = (uv - print_rect.xy) / print_rect.zw;
		vec4 sampled = texture(print_texture, print_uv);
		float inside_rect = step(0.0, print_uv.x) * step(print_uv.x, 1.0) * step(0.0, print_uv.y) * step(print_uv.y, 1.0);
		print_alpha = sampled.a * inside_rect * (1.0 - step(wipe, print_uv.y)) * step(0.995, local_normal.z);
		printed = vt_display_to_scene(vt_srgb_to_linear(sampled.rgb));
	}

	float fresnel = vt_fresnel(n_dot_v, f0);
	float milk = milk_amount * (1.0 - print_alpha);
	ALBEDO = vec3(0.96, 0.97, 0.97) * milk;
	EMISSION = mix(transmit * (1.0 - fresnel) * (1.0 - milk), printed, print_alpha);
	ROUGHNESS = roughness;
	SPECULAR = 0.5;
}
