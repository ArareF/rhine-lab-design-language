// 整组淡入淡出的面纱：一片朝相机的面，透明度是 veil，颜色取全屏底板在同一屏幕位置的颜色（和底板同一种换算）。盖在一组 3D 物体前面，veil 从 1 到 0 就是这组东西从背景里淡出来，比一个个材质改透明度简单，也不用动玻璃的屏幕纹理。
shader_type spatial;
render_mode unshaded, blend_mix, depth_test_disabled, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

#include "res://addons/vitrine/shaders/include/vt_display_decode.gdshaderinc"

uniform sampler2D plate_texture : filter_linear, repeat_disable;
uniform float veil : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	ALBEDO = vt_display_to_scene(vt_srgb_to_linear(texture(plate_texture, SCREEN_UV).rgb));
	ALPHA = veil;
}
