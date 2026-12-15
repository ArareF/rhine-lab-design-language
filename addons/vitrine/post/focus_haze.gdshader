// 焦外雾化（spatial，全屏）：按与焦点的距离把画面混向雾色，焦点带内清楚，前后渐雾。
// 原片 0:24 的近处和远处都融进高调暖雾，只有中段清晰；Godot 的深度雾只会越远越浓，近处要靠这个。
// 用法：给相机加一个子 MeshInstance3D，mesh 用 1×1 的 QuadMesh，材质用本着色器，
// extra_cull_margin 设大避免被视锥剔除。它在透明通道里画，景深、泛光、色调映射都在它之后，
// 所以雾化的部分照样会被景深模糊。雾色要和环境雾一致（颜色 × 能量），才能融进背景。
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, depth_test_disabled, cull_disabled, fog_disabled, shadows_disabled;

uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;

// 雾色和 HDR 能量，对齐 Environment 的 fog_light_color × fog_light_energy
uniform vec4 haze_color : source_color = vec4(0.93, 0.9, 0.88, 1.0);
uniform float haze_energy = 2.35;
// 焦点距离（到相机的直线距离）和不起雾的半宽
uniform float focus_distance = 38.0;
uniform float clear_range = 1.5;
// 近侧：离开清晰带后经过 near_ramp 距离升到 near_max
uniform float near_ramp = 4.0;
uniform float near_max : hint_range(0.0, 1.0) = 0.6;
// 远侧：同上。远处通常交给环境深度雾，默认 0
uniform float far_ramp = 8.0;
uniform float far_max : hint_range(0.0, 1.0) = 0.0;
// 清晰带倾斜：焦点距离随画面位置线性变化，focus_distance + dot(SCREEN_UV - 0.5, focus_tilt)。
// 原片 0:24 的清晰带是斜的（左侧整片虚掉），默认 0 不倾斜
uniform vec2 focus_tilt = vec2(0.0);

void vertex() {
	// 1×1 的四边形铺满裁剪空间；z = 1 是反向 Z 的近平面
	POSITION = vec4(VERTEX.xy * 2.0, 1.0, 1.0);
}

void fragment() {
	float depth = textureLod(depth_tex, SCREEN_UV, 0.0).r;
	vec4 view = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, depth, 1.0);
	float d = length(view.xyz / view.w);
	float focus = focus_distance + dot(SCREEN_UV - 0.5, focus_tilt);
	float near_amount = near_max * smoothstep(0.0, near_ramp, focus - clear_range - d);
	float far_amount = far_max * smoothstep(0.0, far_ramp, d - focus - clear_range);
	ALBEDO = haze_color.rgb * haze_energy;
	ALPHA = max(near_amount, far_amount);
}
