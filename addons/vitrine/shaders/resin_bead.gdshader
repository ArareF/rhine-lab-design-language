// 板角上的透明小珠：tone_bypass 下用。中间接近周围的亮度，边缘折射出一圈暖暗，一个受光的高光点。不进半透明排序（小、又不透多少），只是读成一颗玻璃。
shader_type spatial;
render_mode unshaded, cull_back, fog_disabled, shadows_disabled;

uniform vec4 center_color : source_color = vec4(0.97, 0.96, 0.94, 1.0);
uniform vec4 rim_color : source_color = vec4(0.62, 0.55, 0.46, 1.0);
uniform vec3 highlight_direction = vec3(-0.4, 0.5, 0.75);
uniform float highlight_power = 90.0;
// 贴近相机时不画：到相机的距离从 x 到 y 之间逐渐露出来（抖动镂空，不进半透明排序）。x = y 时不做
uniform vec2 near_hide = vec2(0.0, 0.0);

void fragment() {
	if (near_hide.y > near_hide.x) {
		float shown = smoothstep(near_hide.x, near_hide.y, length(VERTEX));
		if (shown < fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))))) {
			discard;
		}
	}
	float facing = max(dot(NORMAL, VIEW), 0.0);
	vec3 color = mix(rim_color.rgb, center_color.rgb, smoothstep(0.1, 0.65, facing));
	vec3 half_vector = normalize(normalize(highlight_direction) + VIEW);
	color += vec3(pow(max(dot(NORMAL, half_vector), 0.0), highlight_power));
	ALBEDO = min(color, vec3(1.0));
}
