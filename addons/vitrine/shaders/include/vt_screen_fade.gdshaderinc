// 屏幕空间的超椭圆淡出（baked_light、cassette_label_ink 共用，公式只留这一份）。
// 用法：include 之后 screen_fade(SCREEN_UV) 就是这个像素的淡出系数 f，0 不淡，1 完全融进背景。

#ifndef VT_SCREEN_FADE_INCLUDED
#define VT_SCREEN_FADE_INCLUDED

group_uniforms fade;
// 屏幕空间的超椭圆淡出，混向背景。0 关
uniform float fade_strength : hint_range(0.0, 1.0) = 0.0;
// 中心（画面坐标，y 向上）
uniform vec2 fade_center = vec2(0.525, 0.37);
// 半轴：中心右边、左边、上边、下边
uniform vec4 fade_axes = vec4(0.63, 0.72, 0.416, 0.416);
uniform float fade_power = 2.72;
// 开始淡出、完全融进背景的半径
uniform vec2 fade_range = vec2(0.279, 1.103);
group_uniforms;

float screen_fade(vec2 screen_uv) {
	vec2 d = vec2(screen_uv.x, 1.0 - screen_uv.y) - fade_center;
	d.x /= d.x < 0.0 ? fade_axes.y : fade_axes.x;
	d.y /= d.y > 0.0 ? fade_axes.z : fade_axes.w;
	float r = pow(pow(abs(d.x), fade_power) + pow(abs(d.y), fade_power), 1.0 / fade_power);
	return fade_strength * smoothstep(fade_range.x, fade_range.y, r);
}

#endif
