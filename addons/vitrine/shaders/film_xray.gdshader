// 透射片（透明版，乘法混合）：盒内的薄膜、细线、折纸小件，只衰减身后的光。和 film_transmit 同一份顶点色（透射比，闭合薄片每个面开过方）。
// film_transmit 留在不透明通道是为了让磨砂盖板透得到；这里不用透到（磨砂态本来就看不到），乘法才能让胶带叠在环上还看得见环。
// 排在盖板之后画，不做深度测试。输出是显示线性值的透射比：镜头要开 film_finish 的 tone_bypass。
shader_type spatial;
render_mode unshaded, blend_mul, depth_draw_never, depth_test_disabled, cull_disabled, fog_disabled;

#include "res://addons/vitrine/shaders/include/vt_glass.gdshaderinc"

// 揭示进度，和盖板同一个值。磨砂的地方不画
instance uniform float clarity : hint_range(0.0, 1.0) = 0.0;
// 透射比的指数
uniform float clear_gamma : hint_range(0.0, 2.0) = 1.0;
// 整体强度：0 完全看不见
uniform float strength : hint_range(0.0, 1.0) = 1.0;

group_uniforms reveal;
// 和 glass_cover 的揭示参数一致
uniform float reveal_bottom = 0.0;
uniform float reveal_top = 3.333;
uniform float reveal_feather : hint_range(0.01, 1.0) = 0.24;
group_uniforms;

varying float v_local_y;

void vertex() {
	v_local_y = VERTEX.y;
}

void fragment() {
	// 片上的颜色是透射比，闭合薄片每个面已经开过方
	float clear = vt_reveal_mask(v_local_y, clarity, reveal_bottom, reveal_top, reveal_feather);
	ALBEDO = pow(max(COLOR.rgb, vec3(1e-3)), vec3(clear_gamma * clear * strength));
}
