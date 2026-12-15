// 全屏底板（spatial）：把一张 2D 视口铺满屏幕、放在所有 3D 物体后面，3D 物体就能挡住、透出平面层。配 VtScreenPlate 用。
// 镜头开 film_finish 的 tone_bypass 时用：2D 视口是 sRGB 编码的显示值，这里解码成显示线性值，经 film_finish 再编回来，数值不变。
// warp 是枕形畸变（四条边往里凹），zoom_blur 是径向运动模糊：转场时整张版面一起走，默认都是 0。
shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, shadows_disabled, skip_vertex_transform;

#include "res://addons/vitrine/shaders/include/vt_display_decode.gdshaderinc"

// 镜头走调色管线（film_finish 没开 tone_bypass）时打开：显示线性值再换算成场景值
uniform bool scene_referred = false;

uniform sampler2D plate_texture : filter_linear, repeat_disable;
// 枕形畸变：取样点往中心收 1/sqrt(1 + warp r²)，r 是到 warp_center 的距离（画面高度 = 1）。取样半径有上限 1/sqrt(warp)，方块的四个角会一直拉到屏幕外，不会折回来
uniform float warp = 0.0;
uniform vec2 warp_center = vec2(0.5, 0.5);
// 径向模糊的长度（UV），0 不做
uniform float zoom_blur = 0.0;

// 底板放在最远处（反向深度：0 是远裁剪面）
const float FAR_DEPTH = 0.00001;
const int ZOOM_BLUR_SAMPLES = 32;
const float ASPECT = 16.0 / 9.0;

vec3 srgb_to_linear(vec3 c) {
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c));
}

void vertex() {
	POSITION = vec4(VERTEX.xy * 2.0, FAR_DEPTH, 1.0);
}

void fragment() {
	vec2 from_center = SCREEN_UV - warp_center;
	float r2 = dot(from_center * vec2(ASPECT, 1.0), from_center * vec2(ASPECT, 1.0));
	vec2 uv = warp_center + from_center / sqrt(1.0 + warp * r2);
	vec3 color = texture(plate_texture, uv).rgb;
	if (zoom_blur > 0.0) {
		vec2 to_center = (warp_center - uv) * zoom_blur;
		for (int i = 1; i < ZOOM_BLUR_SAMPLES; i++) {
			color += texture(plate_texture, uv + to_center * float(i) / float(ZOOM_BLUR_SAMPLES)).rgb;
		}
		color /= float(ZOOM_BLUR_SAMPLES);
	}
	ALBEDO = scene_referred ? vt_display_to_scene(srgb_to_linear(color)) : srgb_to_linear(color);
}
