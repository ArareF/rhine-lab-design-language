// 不受光的纯色面（tone_bypass 下就是显示值），配 VtStrokeBandMesh 时可以切一段缺口：UV.x 是沿路径的比例，缺口的中心、半长给时间表走，缺口就沿着路径走。
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_prepass_alpha, fog_disabled, shadows_disabled;

uniform vec4 color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float opacity : hint_range(0.0, 1.0) = 1.0;
// 缺口：中心、半长（沿路径的比例），半长 0 没有缺口
uniform float gap_center = 0.0;
uniform float gap_half = 0.0;

void fragment() {
	if (gap_half > 0.0) {
		float from_center = abs(fract(UV.x - gap_center + 0.5) - 0.5);
		if (from_center < gap_half) {
			discard;
		}
	}
	ALBEDO = color.rgb;
	ALPHA = opacity;
}
