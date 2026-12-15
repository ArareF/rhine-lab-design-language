// 档案盒的标签纸（透明通道，排在盖板之后，不进屏幕纹理）。不走光照：纸的反照率乘 paper_gain 就是显示线性值，再反算成场景值。
// 曲线在高光端很压：纸要显示 0.87 得给很大的场景值，走光照的话字也跟着被抬成灰的。在显示空间里乘，字才是黑的。
// 贴图是原片衍生素材，元件库不放，由 ArchiveCassette 运行时从模型里取。
shader_type spatial;
render_mode unshaded, blend_mix, cull_back, fog_disabled;

#include "res://addons/vitrine/shaders/include/vt_tone.gdshaderinc"

uniform sampler2D label_texture : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
// 这一刻纸的亮度：显示线性值 / 贴图里纸的值。灯光是动画的，各镜头自己定（ArchiveCassette.label_gain）
instance uniform vec3 paper_gain = vec3(1.0);
// 盒壳溶解（0 不溶解，1 全没了）。这里自己写 ALPHA，GeometryInstance3D.transparency 管不到，由 ArchiveCassette 另外送
instance uniform float shell_dissolve : hint_range(0.0, 1.0) = 0.0;
// 贴图比屏幕上大十多倍，默认的 mip 把细字和纸平均成灰的，往清晰那边偏一点
uniform float mip_bias = -1.0;

group_uniforms tone;
// 镜头开了 film_finish 的 tone_bypass 时（全是烘好的光）直接输出显示线性值
uniform bool tone_bypass = false;
// 调色管线的曲线锚点，和 film_finish 一致
uniform float anchor_in = 2.0;
uniform float anchor_out : hint_range(0.05, 0.99) = 0.83;
group_uniforms;

void fragment() {
	vec3 display = texture(label_texture, UV, mip_bias).rgb * paper_gain;
	ALBEDO = tone_bypass ? display : vt_display_to_scene(display, anchor_in, anchor_out);
	ALPHA = 1.0 - shell_dissolve;
}
