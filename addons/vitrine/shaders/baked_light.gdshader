// 烘好的光：图集里存的是离线路径追踪烘到每块物件表面的显示线性值（sRGB 编码），这里不受光，直接显示。
// 用来带回实时做不出来的东西：软影、光在树脂里散开、透过端面隐约看到后面。
// 图集运行时传入（元件库不放离线烘的素材）。UV2 是物件在 tile 里的位置，INSTANCE_CUSTOM.a 是 tile 序号，没有 MultiMesh 时序号是 0。
// 屏幕淡出按几何平均混（显示线性值的对数空间）：比线性混更留得住对比度、暖色和暗处的细节，原片就是这样，靠近融进背景时螺丝的暗点还看得见。
// 输出就是显示线性值，不反算成场景值：镜头要开 film_finish 的 tone_bypass，环境的背景也按显示值给。这样 MSAA 按显示线性值解析，边缘和离线渲染一致。
shader_type spatial;
render_mode unshaded, fog_disabled, cull_back;

uniform sampler2D light_atlas : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
// 图集的 tile 网格（列、行）
uniform vec2 atlas_grid = vec2(1.0);
// 第二张图集和混合比例（运动镜头按时间、按高度在两套烘焙之间走）：同样的网格、同样的 tile 序号，显示线性值线性混。0 只用第一张，静帧镜头不用管
uniform sampler2D light_atlas_b : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float atlas_mix : hint_range(0.0, 1.0) = 0.0;

#include "res://addons/vitrine/shaders/include/vt_screen_fade.gdshaderinc"

group_uniforms fade;
// 混向的显示值
uniform vec4 fade_color : source_color = vec4(0.922, 0.902, 0.886, 1.0);

group_uniforms highlight;
// 选中高亮的实时近似（可选，默认 0 不做）：序号是 highlight_k 的那一列盒子整块加亮，在图集之上相加。k 可以是小数，走到两列之间时两列各亮一半。不烘的阶段用（DESIGN.md「选中高亮」）
uniform float highlight_k = 0.0;
uniform float highlight_strength = 0.0;
uniform vec3 highlight_color = vec3(0.35, 0.22, 0.1);

group_uniforms;

// 防止 pow(0) 和除零
const float EPSILON = 1e-4;

varying vec2 v_atlas_uv;
varying float v_k;

void vertex() {
	v_k = INSTANCE_CUSTOM.r;
	float tile = INSTANCE_CUSTOM.a;
	vec2 cell = vec2(mod(tile, atlas_grid.x), floor(tile / atlas_grid.x));
	v_atlas_uv = (cell + UV2) / atlas_grid;
}

void fragment() {
	vec3 light = max(mix(texture(light_atlas, v_atlas_uv).rgb, texture(light_atlas_b, v_atlas_uv).rgb, atlas_mix), vec3(EPSILON));
	light += highlight_color * highlight_strength * clamp(1.0 - abs(v_k - highlight_k), 0.0, 1.0);
	ALBEDO = fade_color.rgb * pow(light / fade_color.rgb, vec3(1.0 - screen_fade(SCREEN_UV)));
}
