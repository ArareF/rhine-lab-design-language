// 盖在盒面上的一层纸：平时没有（比例 0），被直接照亮时读得出来。颜色是离线烘好的（paper_light，显示线性值），贴图只给墨。
// 配 baked_light：同样的屏幕淡出，输出同样是显示线性值，镜头要开 film_finish 的 tone_bypass。自己带墨，要排在墨那一层（cassette_label_ink）后面画。
shader_type spatial;
render_mode unshaded, blend_mix, cull_back, fog_disabled, depth_draw_never;

#include "res://addons/vitrine/shaders/include/vt_screen_fade.gdshaderinc"

uniform sampler2D label_texture : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
// 贴图里纸的值（显示线性值）
uniform vec3 paper_value = vec3(0.76, 0.687, 0.597);
// 这张纸被照成的颜色（显示线性值）
uniform vec3 paper_light = vec3(1.0);
uniform float paper_amount : hint_range(0.0, 1.0) = 0.0;
// 和 cassette_label_ink 一样，贴图比屏幕上大十多倍，往清晰那边偏一点
uniform float mip_bias = -1.0;
// 混向的显示值，和 baked_light 一样
uniform vec4 fade_color : source_color = vec4(0.922, 0.902, 0.886, 1.0);

const float EPSILON = 1e-4;

void fragment() {
	vec3 ink = texture(label_texture, UV, mip_bias).rgb / paper_value;
	vec3 light = max(paper_light * ink, vec3(EPSILON));
	ALBEDO = fade_color.rgb * pow(light / fade_color.rgb, vec3(1.0 - screen_fade(SCREEN_UV)));
	ALPHA = paper_amount;
}
