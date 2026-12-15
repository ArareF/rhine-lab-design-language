// 透射片（L1，不透明）：档案盒里的卷盘、薄膜、细线。原片里它们只衰减光、不散射、不折射，像 X 光片。
// 透射比在顶点色 COLOR 上，是在显示线性空间实测的。
// 必须留在不透明通道，否则进不了屏幕纹理，盖板透不到（docs/GLASS.md §3）。
// 所以它不真的透明，也不受光：显示值 = 透射比 × 背景，再反算成场景值输出。背后如果不是背景色，这里不会跟着变。
// 磨砂态透射比压向 1（T^frost_gamma）：透射比是清晰态量的，磨砂态原片只剩淡影。
shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled;

#include "res://addons/vitrine/shaders/include/vt_glass.gdshaderinc"
#include "res://addons/vitrine/shaders/include/vt_tone.gdshaderinc"

// 揭示进度，和盖板同一个值
instance uniform float clarity : hint_range(0.0, 1.0) = 0.0;

// 磨砂态、清晰态的透射比指数。透射比是 35s 量的，33s 还没完全清晰，取小于 1
uniform float frost_gamma : hint_range(0.0, 1.0) = 0.6;
uniform float clear_gamma : hint_range(0.0, 1.0) = 1.0;
// 磨砂态透射再乘的颜色：光在树脂里走得长，卷盘的淡影偏暖
uniform vec3 frost_tint = vec3(1.0);
// 背后的显示值：背景色
uniform vec4 background : source_color = vec4(0.922, 0.902, 0.886, 1.0);
// 额外乘的颜色：细白线比背景亮，大于 1
uniform vec3 tint = vec3(1.0);

group_uniforms reveal;
// 和 glass_cover 的揭示参数一致
uniform float reveal_bottom = 0.0;
uniform float reveal_top = 3.333;
uniform float reveal_feather : hint_range(0.01, 1.0) = 0.24;

group_uniforms tone;
// 调色管线的曲线锚点，和 film_finish 一致
uniform float anchor_in = 2.0;
uniform float anchor_out : hint_range(0.05, 0.99) = 0.83;
group_uniforms;

varying float v_local_y;

void vertex() {
	v_local_y = VERTEX.y;
}

void fragment() {
	float frost = 1.0 - vt_reveal_mask(v_local_y, clarity, reveal_bottom, reveal_top, reveal_feather);
	vec3 transmit = pow(max(COLOR.rgb, vec3(1e-3)), vec3(mix(clear_gamma, frost_gamma, frost)));
	transmit *= mix(vec3(1.0), frost_tint, frost);
	// 无光照模式下输出的是 ALBEDO，可以大于 1
	ALBEDO = vt_display_to_scene(transmit * tint * background.rgb, anchor_in, anchor_out);
}
