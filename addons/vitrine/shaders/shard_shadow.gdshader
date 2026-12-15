// 碎晶落在面板上的软影（docs/lab-notes/R4-orig.md）：同一份网格按固定方向平移（离面板越远移得越多），画几份错开的半透明，叠出半影。没有模糊，也不是阴影贴图。
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, depth_test_disabled, cull_back, fog_disabled, shadows_disabled;

// 世界单位。base 是物体中心那个深度的偏移，per_depth 是每往相机一个单位多移多少
uniform vec2 shift_base = vec2(0.42, -0.62);
uniform vec2 shift_per_depth = vec2(0.05, -0.07);
uniform vec2 jitter = vec2(0.0);
uniform vec3 shadow_color : source_color = vec3(0.1, 0.085, 0.07);
uniform float strength : hint_range(0.0, 1.0) = 0.13;
uniform float clip_below = -100000.0;
uniform float fade : hint_range(0.0, 1.0) = 1.0;
uniform vec3 center_world = vec3(0.0);
uniform vec3 plate_normal = vec3(0.0, 0.0, 1.0);

varying float v_world_y;

void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_y = world.y;
	float depth = dot(world - center_world, plate_normal);
	world.xy += shift_base + shift_per_depth * depth + jitter;
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(world, 1.0));
}

void fragment() {
	if (v_world_y < clip_below) {
		discard;
	}
	ALBEDO = shadow_color;
	ALPHA = strength * fade;
}
