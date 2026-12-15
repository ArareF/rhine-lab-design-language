// X 光壳的暗色版（透明，相加混合）：同一套壳（xray_shell）放到黑底上。亮底上壳是挡光（乘透射），黑底上没东西可挡，看到的是壳散射出来的光，所以这里把 1 − 透射 当成散射量。
// 掠射时光程长，边缘最亮，就是"线框"的质感。网格、顶点权重和 xray_shell 一样（COLOR.r）；相加也和前后顺序无关。
// 输出是显示线性值：镜头要开 film_finish 的 tone_bypass。一盏假定的宽光（light_direction）：相机在光这一侧时看到壳的受光面，亮；绕到背面时暗。
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled;

uniform float strength : hint_range(0.0, 1.0) = 1.0;
uniform float density = 0.15;
uniform float grazing_floor : hint_range(0.01, 1.0) = 0.12;
// 散射光的颜色
uniform vec3 scatter_color : source_color = vec3(0.8, 0.79, 0.77);
// 指向光的方向（世界坐标）、相机在背光一侧时的亮度
uniform vec3 light_direction = vec3(0.0, 0.0, 1.0);
uniform float back_light : hint_range(0.0, 1.0) = 1.0;
uniform float stripe_count = 0.0;
uniform float stripe_fill : hint_range(0.0, 1.0) = 0.5;
// 沿轮廓的明暗圈（UV.y）：壳不是一层匀的，有一圈一圈的层。条数、强度（0 不要）
uniform float band_count = 14.0;
uniform float band_strength : hint_range(0.0, 1.0) = 0.0;

float band_hash(float x) {
	return fract(sin(x * 91.3458) * 47453.5453);
}

void fragment() {
	float n_dot_v = max(abs(dot(NORMAL, VIEW)), grazing_floor);
	float amount = density * COLOR.r / n_dot_v;
	if (stripe_count > 0.0) {
		float position = UV.x * stripe_count;
		float blur = fwidth(position);
		float cell = abs(fract(position) - 0.5) * 2.0;
		float stripe = 1.0 - smoothstep(stripe_fill - blur, stripe_fill + blur, cell);
		amount *= mix(stripe, stripe_fill, clamp(blur * 2.0 - 1.0, 0.0, 1.0));
	}
	if (band_strength > 0.0) {
		float row = UV.y * band_count;
		float cell = floor(row);
		float level = mix(band_hash(cell), band_hash(cell + 1.0), smoothstep(0.0, 1.0, row - cell));
		amount *= 1.0 + band_strength * (level * 2.0 - 1.0);
	}
	vec3 world_view = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	float facing = dot(world_view, normalize(light_direction)) * 0.5 + 0.5;
	ALBEDO = scatter_color * (1.0 - exp(-amount)) * strength * mix(back_light, 1.0, facing);
}
