// 悬浮的印刷层（VtPrintSheet.FLOAT）：一张透明的 2D 视口贴在 3D 平面上，透视、遮挡都对，颜色和平面层画的一样（显示值换算成场景值，经 film_finish 还原）。
// 视口是预乘的 sRGB 显示值。不受灯：标签条、小字是印上去的，亮度不随灯变。
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

#include "res://addons/vitrine/shaders/include/vt_display_decode.gdshaderinc"

uniform sampler2D print_texture : filter_linear, repeat_disable;
uniform float opacity : hint_range(0.0, 1.0) = 1.0;
// 半透明的白如果直接在场景值里混，曲线一压就成了不透明的白。这里按「背后是底色」反算：混完的场景值经曲线正好等于显示值里混的结果。背后不是底色（压在深色上）时有一点差
const vec3 ASSUMED_BEHIND = vec3(0.83, 0.79, 0.77);

void fragment() {
	vec4 print_color = texture(print_texture, UV);
	float alpha = print_color.a;
	vec3 straight = alpha > 0.001 ? print_color.rgb / alpha : vec3(0.0);
	float shown = alpha * opacity;
	vec3 mixed = mix(ASSUMED_BEHIND, vt_srgb_to_linear(clamp(straight, 0.0, 1.0)), shown);
	vec3 behind = vt_display_to_scene(ASSUMED_BEHIND);
	ALBEDO = max((vt_display_to_scene(mixed) - behind * (1.0 - shown)) / max(shown, 0.001), vec3(0.0));
	ALPHA = shown;
}
