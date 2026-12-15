// RGB 故障（VtGlitchGroup）：CanvasGroup 的画面按行错位、三通道错开、横向拖影。平面层在 film_finish 之后，要跟着故障的那一块包在组里；参数和 film_finish 的 glitch_* 同名，时间表同时给两边。
// 组里默认是单色的深墨字：三个通道的覆盖率错开以后，读成字边的青、品红。
shader_type canvas_item;
render_mode unshaded;

#include "res://addons/vitrine/shaders/include/vt_glitch.gdshaderinc"

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear;
// 墨的颜色（覆盖率满的通道就是它）
uniform vec4 ink : source_color = vec4(0.02, 0.03, 0.02, 1.0);
// 没有墨的通道显示成多亮（透出来的底的大概值）
uniform float paper = 0.93;
// 竖向糊（px）：拖开的字读成模糊条
uniform float soft_px = 0.0;

float coverage(vec2 uv, float smear_uv, float soft_uv) {
	float sum = 0.0;
	for (int i = 0; i < VT_GLITCH_TAPS; i++) {
		float u = float(i) / float(VT_GLITCH_TAPS - 1) - 0.5;
		// 竖向用另一个顺序走，取样点铺成一块而不是一条斜线
		float v = fract(float(i) * 0.618) - 0.5;
		sum += texture(screen_texture, uv + vec2(smear_uv * u, soft_uv * v)).a;
	}
	return sum / float(VT_GLITCH_TAPS);
}

void fragment() {
	vec2 uv = SCREEN_UV + vec2(vt_glitch_row_shift(SCREEN_UV), 0.0);
	float split = glitch_split_px / VT_GLITCH_WIDTH;
	float smear = glitch_smear_px / VT_GLITCH_WIDTH;
	float soft = soft_px / VT_GLITCH_HEIGHT;
	vec3 per_channel = vec3(coverage(uv + vec2(split, 0.0), smear, soft), coverage(uv, smear, soft), coverage(uv - vec2(split, 0.0), smear, soft));
	float alpha = max(per_channel.r, max(per_channel.g, per_channel.b));
	vec3 color = mix(vec3(paper), ink.rgb, per_channel / max(alpha, 0.0001));
	COLOR = vec4(color, alpha * COLOR.a);
	if (glitch_smear_px <= 0.0 && glitch_split_px <= 0.0 && glitch_slice_px <= 0.0) {
		COLOR = texture(screen_texture, SCREEN_UV);
		if (COLOR.a > 0.0001) {
			COLOR.rgb /= COLOR.a;
		}
	}
}
