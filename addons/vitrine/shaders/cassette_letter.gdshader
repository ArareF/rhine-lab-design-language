// 档案盒的浮雕字（透明通道，排在盖板之后）：清晰态是朝光亮、背光暗的细线，磨砂态几乎看不到。
// 不受光，颜色直接按显示值给。
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back, fog_disabled;

#include "res://addons/vitrine/shaders/include/vt_glass.gdshaderinc"
#include "res://addons/vitrine/shaders/include/vt_tone.gdshaderinc"

// 揭示进度，和盖板同一个值
instance uniform float clarity : hint_range(0.0, 1.0) = 0.0;
// 盒壳溶解（0 不溶解，1 全没了）。这里自己写 ALPHA，GeometryInstance3D.transparency 管不到，由 ArchiveCassette 另外送
instance uniform float shell_dissolve : hint_range(0.0, 1.0) = 0.0;

// 背光面、朝光面的显示值
uniform vec4 dark_color : source_color = vec4(0.42, 0.36, 0.3, 1.0);
uniform vec4 light_color : source_color = vec4(0.97, 0.95, 0.92, 1.0);
// 假定的光方向（网格局部坐标）和明暗过渡的半宽（按法线点积计）
uniform vec3 light_direction = vec3(-0.3, 0.95, 0.0);
uniform float relief_range = 0.5;
// 磨砂态、清晰态的不透明度
uniform float frost_alpha : hint_range(0.0, 1.0) = 0.012;
uniform float clear_alpha : hint_range(0.0, 1.0) = 1.0;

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
varying vec3 v_local_normal;

void vertex() {
	v_local_y = VERTEX.y;
	v_local_normal = NORMAL;
}

void fragment() {
	float frost = 1.0 - vt_reveal_mask(v_local_y, clarity, reveal_bottom, reveal_top, reveal_feather);
	float facing = dot(normalize(v_local_normal), normalize(light_direction));
	float relief = clamp(facing / (2.0 * relief_range) + 0.5, 0.0, 1.0);
	ALBEDO = vt_display_to_scene(mix(dark_color.rgb, light_color.rgb, relief), anchor_in, anchor_out);
	ALPHA = mix(clear_alpha, frost_alpha, frost) * (1.0 - shell_dissolve);
}
