// 影棚环境：上下渐变 + 三块柔光箱。天空着色器（studio_sky.gdshader）和要「看到影棚」的玻璃（glass_bead 的 studio_transmit）共用这一份。
// 方位角 0° 指向 -Z（相机默认朝向），顺时针为正；方向都是世界空间。
// 参数是 uniform：天空材质（env/studio_environment.tres 里的 sky_material）是唯一的数值来源；
// 别的材质引用这份 include 时只拿到同名的 uniform，数值由宿主脚本从天空材质同步过去（docs/GLASS.md §5），不在材质里另存一份。

group_uniforms gradient;
uniform vec4 zenith_color : source_color = vec4(0.95, 0.93, 0.91, 1.0);
uniform vec4 horizon_color : source_color = vec4(0.92, 0.89, 0.86, 1.0);
uniform vec4 ground_color : source_color = vec4(0.62, 0.55, 0.49, 1.0);
uniform float gradient_energy = 1.0;
// 地平线过渡宽度（sin 仰角）
uniform float horizon_blend : hint_range(0.01, 1.0) = 0.25;

group_uniforms softboxes;
uniform vec4 softbox_color : source_color = vec4(1.0, 0.97, 0.93, 1.0);
// 边缘羽化（占半宽的比例）
uniform float softbox_softness : hint_range(0.01, 1.0) = 0.35;
// 每块：方位角/仰角（度）、宽高（度）、能量
uniform vec2 key_direction = vec2(0.0, 40.0);
uniform vec2 key_size = vec2(70.0, 18.0);
uniform float key_energy = 3.0;
uniform vec2 left_direction = vec2(-80.0, 15.0);
uniform vec2 left_size = vec2(14.0, 50.0);
uniform float left_energy = 1.2;
uniform vec2 right_direction = vec2(80.0, 15.0);
uniform vec2 right_size = vec2(14.0, 50.0);
uniform float right_energy = 1.2;
group_uniforms;

// 方位角/仰角（度）→ 单位方向；方位 0° = -Z，正值转向 +X
vec3 studio_direction_from_angles(vec2 az_el_deg) {
	float az = radians(az_el_deg.x);
	float el = radians(az_el_deg.y);
	return vec3(sin(az) * cos(el), sin(el), -cos(az) * cos(el));
}

// 矩形柔光箱遮罩：把视线投到柔光箱所在平面上，按宽高的半角正切做软边矩形
float studio_softbox(vec3 eye_dir, vec2 az_el_deg, vec2 size_deg) {
	vec3 center = studio_direction_from_angles(az_el_deg);
	float facing = dot(eye_dir, center);
	if (facing <= 0.0) {
		return 0.0;
	}
	vec3 right = normalize(cross(center, vec3(0.0, 1.0, 0.0)));
	vec3 up = cross(right, center);
	vec2 p = vec2(dot(eye_dir, right), dot(eye_dir, up)) / facing;
	vec2 q = abs(p) / tan(radians(size_deg * 0.5));
	vec2 edge = 1.0 - smoothstep(vec2(1.0 - softbox_softness), vec2(1.0), q);
	return edge.x * edge.y;
}

// 影棚在 eye_dir（世界空间单位方向）上的辐亮度
vec3 studio_radiance(vec3 eye_dir) {
	float y = eye_dir.y;
	vec3 upper = mix(horizon_color.rgb, zenith_color.rgb, smoothstep(0.0, 1.0, y));
	vec3 base = mix(ground_color.rgb, upper, smoothstep(-horizon_blend, horizon_blend, y));
	vec3 boxes = softbox_color.rgb * (
			studio_softbox(eye_dir, key_direction, key_size) * key_energy
			+ studio_softbox(eye_dir, left_direction, left_size) * left_energy
			+ studio_softbox(eye_dir, right_direction, right_size) * right_energy);
	return base * gradient_energy + boxes;
}
