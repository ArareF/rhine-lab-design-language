// 磨砂薄膜（L2 透明层）：贴在玻璃板旁边的一层乳白膜。逆光：背后的影棚光穿过来（backlit），再被前面的灯照亮一点，所以比背后亮。四边软，密度从一侧往另一侧退，主光那边最厚。
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

uniform vec4 milk_color : source_color = vec4(0.97, 0.965, 0.95, 1.0);
// 密度：从左（UV.x = 0）到右。右边留一点，膜没有完全消失
uniform float density_left : hint_range(0.0, 1.0) = 0.8;
uniform float density_right : hint_range(0.0, 1.0) = 0.12;
// 密度从 density_left 退到 density_right 的区间（UV.x）
uniform vec2 density_span = vec2(0.17, 0.21);
// 四边的软边宽度（UV），左右、上下分开
uniform vec2 edge_soft = vec2(0.004, 0.012);
// 从背后透过来的光（场景值，背景是 2.0）
uniform float backlit = 0.0;
uniform float roughness : hint_range(0.0, 1.0) = 0.9;
uniform float specular : hint_range(0.0, 1.0) = 0.1;

void fragment() {
	vec2 to_edge = min(UV, 1.0 - UV);
	float edge = smoothstep(0.0, edge_soft.x, to_edge.x) * smoothstep(0.0, edge_soft.y, to_edge.y);
	float density = mix(density_left, density_right, smoothstep(density_span.x, density_span.y, UV.x));
	ALBEDO = milk_color.rgb;
	EMISSION = milk_color.rgb * backlit;
	ROUGHNESS = roughness;
	SPECULAR = specular;
	ALPHA = density * edge;
}
