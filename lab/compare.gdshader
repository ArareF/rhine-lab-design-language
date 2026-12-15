// 对照层：TEXTURE 是金帧，屏幕纹理是舞台上已画好的渲染结果。
// 擦除：分界线左边金帧、右边渲染（和 captures/*_vs.jpg 的左右一致）。
shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
// 1 擦除，2 半透明，3 差值（0 = 关，由脚本直接隐藏节点）
uniform int mode = 1;
uniform float wipe_position : hint_range(0.0, 1.0) = 0.5;
uniform float overlay_opacity : hint_range(0.0, 1.0) = 0.5;
uniform vec4 wipe_line_color : source_color = vec4(1.0, 0.36, 0.0, 1.0);
uniform float wipe_line_px = 2.0;
// 差值放大倍数，方便看出细小色差
uniform float difference_gain = 2.0;

const int MODE_WIPE = 1;
const int MODE_OVERLAY = 2;
const int MODE_DIFFERENCE = 3;

void fragment() {
	vec3 golden = texture(TEXTURE, UV).rgb;
	vec3 render = texture(screen_tex, SCREEN_UV).rgb;
	vec3 color = render;
	if (mode == MODE_WIPE) {
		color = UV.x < wipe_position ? golden : render;
		float line_half = wipe_line_px * 0.5 * SCREEN_PIXEL_SIZE.x;
		if (abs(SCREEN_UV.x - wipe_position) < line_half) {
			color = wipe_line_color.rgb;
		}
	} else if (mode == MODE_OVERLAY) {
		color = mix(render, golden, overlay_opacity);
	} else if (mode == MODE_DIFFERENCE) {
		color = abs(render - golden) * difference_gain;
	}
	COLOR = vec4(color, 1.0);
}
