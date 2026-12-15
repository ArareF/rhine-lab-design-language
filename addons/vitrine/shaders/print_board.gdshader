// 受光的不透明板子（VtPrintSheet.BOARD）：一张 2D 视口当反照率贴在板面上，板子被场景的灯照亮，亮度起伏来自灯。在不透明通道，前面的玻璃能折射到它。
// 板子立在一块看不见的暖色地面上：越靠近地面，板面看到的半球里地面占得越多（解析的形状因子），天光被挡掉、换成地面弹上来的暖光。这是光照模型，不是渐变：地面的高度、伸多远、亮度决定全部。floor_reach 是 0 时没有地面。
shader_type spatial;
render_mode cull_disabled, shadows_disabled;

uniform sampler2D print_texture : source_color, filter_linear, repeat_disable;
uniform float roughness : hint_range(0.0, 1.0) = 0.7;
uniform float specular : hint_range(0.0, 1.0) = 0.2;

// 地面的世界高度、从板子往前伸多远（世界单位，0 没有地面）
uniform float floor_y = 0.0;
uniform float floor_reach = 0.0;
// 地面的亮度（场景值）：反照率乘落到地面上的光
uniform vec3 floor_radiance = vec3(0.0);

varying float v_world_y;

void vertex() {
	v_world_y = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}

void fragment() {
	vec3 albedo = texture(print_texture, UV).rgb;
	ALBEDO = albedo;
	ROUGHNESS = roughness;
	SPECULAR = specular;
	if (floor_reach > 0.0) {
		// 竖直面元看一块贴着它底边、往前伸 floor_reach 的水平面的形状因子（宽度当无限）：贴地 1/2，越高越小
		float h = max(v_world_y - floor_y, 0.0);
		float seen = 0.5 * (1.0 - h / sqrt(h * h + floor_reach * floor_reach));
		AO = 1.0 - seen;
		EMISSION = albedo * floor_radiance * seen;
	}
}
