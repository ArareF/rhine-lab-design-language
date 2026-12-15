// 阵列盒子上的标签：压在烘好的光上的一层墨，不是一张自己有亮度的纸（抽出盒的标签是纸，见 cassette_label）。
// 量的（pv_0024，array-0024.md 阶段 B）：标签的纸和同一块盒面差不到一成，不同盒子亮度差几倍也跟着走，所以纸按盒面算，只有字和黑条把底下的光压暗。
// blend_mul 乘在 baked_light 已经淡出的颜色上。淡出是 out = bg·(light/bg)^(1−f)，光乘 m 以后 out 正好多乘 m^(1−f)，所以这里不用知道底下的光，淡出区也不会露出来。
// 输出在显示线性空间，镜头要开 film_finish 的 tone_bypass，和 baked_light 一样。贴图是原片衍生素材，元件库不放，由 ArchiveArray 运行时从模型里取。
shader_type spatial;
render_mode unshaded, blend_mul, cull_back, fog_disabled;

#include "res://addons/vitrine/shaders/include/vt_screen_fade.gdshaderinc"

uniform sampler2D label_texture : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
// 贴图里纸的值（显示线性值，tools/blender/label_texture.py 的 PAPER）
uniform vec3 paper_value = vec3(0.76, 0.687, 0.597);
// 纸相对盒面的亮度
uniform vec3 paper_tint = vec3(1.0);
// 墨有多深：1 就是贴图的黑
uniform float ink_depth : hint_range(0.0, 1.0) = 1.0;
// 贴图比屏幕上大十多倍，默认的 mip 把细字和纸平均成灰的，往清晰那边偏一点（和 cassette_label 一样）
uniform float mip_bias = -1.0;

void fragment() {
	vec3 ink = texture(label_texture, UV, mip_bias).rgb / paper_value;
	ALBEDO = pow(paper_tint * mix(vec3(1.0), ink, ink_depth), vec3(1.0 - screen_fade(SCREEN_UV)));
}
