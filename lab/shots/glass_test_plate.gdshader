// 测试玻璃板：vt_glass 公共函数的最小用例，只在实验室里用。
// frost = 1 时背后只剩柔和色块，frost = 0 时锐利透出。
shader_type spatial;
render_mode blend_mix, depth_draw_always, cull_back, fog_disabled;

#include "res://addons/vitrine/shaders/include/vt_glass.gdshaderinc"

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;

// 磨砂程度：0 清晰，1 原片 0:31 那样的重磨砂
uniform float frost : hint_range(0.0, 1.0) = 1.0;
// frost = 1 时的模糊半径（世界单位）。原片约为盖板高度的 4–7%
uniform float frost_radius = 0.2;
// 折射强度（UV 单位）
uniform float refraction = 0.01;
// 玻璃厚度（世界单位）和每单位路径的透射色，做暖色吸收
uniform float thickness = 0.03;
uniform vec4 absorb_tint : source_color = vec4(0.94, 0.9, 0.84, 1.0);
// 磨砂散射：越磨砂越接近乳白漫反射
uniform vec4 milk_color : source_color = vec4(0.93, 0.91, 0.89, 1.0);
uniform float milk_amount : hint_range(0.0, 1.0) = 0.35;
// 正视反射率
uniform float f0 : hint_range(0.0, 1.0) = 0.04;
uniform float roughness_clear : hint_range(0.0, 1.0) = 0.05;
uniform float roughness_frost : hint_range(0.0, 1.0) = 0.45;

void fragment() {
	float n_dot_v = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float view_depth = -VERTEX.z;
	vec2 uv = vt_refract_uv(SCREEN_UV, NORMAL, refraction);
	float radius_uv = vt_world_to_screen_uv(frost * frost_radius, view_depth, PROJECTION_MATRIX);
	vec3 behind = vt_frosted_sample(screen_tex, depth_tex, uv, radius_uv, view_depth,
			INV_PROJECTION_MATRIX, FRAGCOORD.xy);
	vec3 transmit = behind * vt_beer_lambert(absorb_tint.rgb, thickness, n_dot_v);
	float fresnel = vt_fresnel(n_dot_v, f0);
	float milk = frost * milk_amount;
	ALBEDO = milk_color.rgb * milk;
	EMISSION = transmit * (1.0 - fresnel) * (1.0 - milk);
	ROUGHNESS = mix(roughness_clear, roughness_frost, frost);
	SPECULAR = 0.5;
}
