// 不透明的实心色块（不受光）：颜色按显示值给，乘一盏假定的平行光（亮度在 ambient 到 1 之间）。镜头开 film_finish 的 tone_bypass 时用，淡入淡出走节点的 transparency。
shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, depth_prepass_alpha;

uniform vec4 base_color : source_color = vec4(1.0);
// 假定的平行光方向（世界坐标，指向光）
uniform vec3 light_direction = vec3(0.0, 0.0, 1.0);
uniform float ambient : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	vec3 world_normal = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float light = mix(ambient, 1.0, clamp(abs(dot(world_normal, normalize(light_direction))), 0.0, 1.0));
	ALBEDO = base_color.rgb * light;
}
