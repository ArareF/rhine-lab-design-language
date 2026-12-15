// 整块虚焦（VtDefocusGroup）：CanvasGroup 的画面，按模糊半径取对应的 mipmap，再撒几个点把方块感抹掉。
shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear_mipmap;
// 模糊半径（px）
uniform float blur_px = 0.0;
uniform vec4 tint : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float tint_amount = 0.0;
// 定向运动模糊（可选，默认 0 不做）：沿这个向量（px）拖一下，方块滑进来时用。和 blur_px 同时给时只走这个
uniform vec2 streak_px = vec2(0.0);

const int TAPS = 12;
const int STREAK_TAPS = 24;
const float GOLDEN_ANGLE = 2.39996;

void fragment() {
	vec4 c = vec4(0.0);
	if (dot(streak_px, streak_px) > 0.25) {
		for (int i = 0; i < STREAK_TAPS; i++) {
			vec2 offset = streak_px * (float(i) / float(STREAK_TAPS - 1) - 0.5) * SCREEN_PIXEL_SIZE;
			c += textureLod(screen_texture, SCREEN_UV + offset, 0.0);
		}
		c /= float(STREAK_TAPS);
	} else if (blur_px > 0.25) {
		float lod = max(log2(blur_px) - 0.5, 0.0);
		for (int i = 0; i < TAPS; i++) {
			float a = float(i) * GOLDEN_ANGLE;
			vec2 offset = vec2(cos(a), sin(a)) * sqrt((float(i) + 0.5) / float(TAPS)) * blur_px * SCREEN_PIXEL_SIZE;
			c += textureLod(screen_texture, SCREEN_UV + offset, lod);
		}
		c /= float(TAPS);
	} else {
		c = textureLod(screen_texture, SCREEN_UV, 0.0);
	}
	if (c.a > 0.0001) {
		c.rgb /= c.a;
	}
	c.rgb = mix(c.rgb, tint.rgb, tint_amount);
	COLOR *= c;
}
