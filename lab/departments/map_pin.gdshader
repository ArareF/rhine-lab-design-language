// 地图定位针（docs/lab-notes/R4-scien.md）：一张正对相机的四边形，水滴形，中间的孔是真透的。不受灯，同 print_sheet 反算成场景值。
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, depth_test_disabled, cull_disabled, fog_disabled, shadows_disabled;

#include "res://addons/vitrine/shaders/include/vt_display_decode.gdshaderinc"

const vec3 ASSUMED_BEHIND = vec3(0.83, 0.79, 0.77);

uniform float fade : hint_range(0.0, 1.0) = 1.0;
uniform vec4 top_color : source_color = vec4(0.17, 0.2, 0.21, 1.0);
uniform vec4 bottom_color : source_color = vec4(0.25, 0.27, 0.28, 1.0);
// 版面（四边形宽 1、高 aspect，针尖在下沿中点）：头的圆心高度、半径，孔的半径
uniform float aspect = 1.29;
uniform float head_y = 0.79;
uniform float head_radius = 0.5;
uniform float hole_radius = 0.2;


void fragment() {
	vec2 p = vec2(abs(UV.x - 0.5), (1.0 - UV.y) * aspect);
	vec2 c = vec2(0.0, head_y);
	float aa = fwidth(p.y) * 1.2;
	// 从针尖到头的切线：切点以下是三角形，以上是圆
	float l = head_y;
	float s = head_radius / l;
	vec2 tangent_dir = vec2(s, sqrt(1.0 - s * s));
	// 到切线的有符号距离（外侧为正）
	float to_edge = dot(p, vec2(tangent_dir.y, -tangent_dir.x));
	float tangent_y = l * (1.0 - s * s);
	float solid = p.y < tangent_y ? to_edge : length(p - c) - head_radius;
	float mask = 1.0 - smoothstep(-aa, aa, solid);
	mask *= smoothstep(hole_radius - aa, hole_radius + aa, length(p - c));
	float shown = mask * fade;
	if (shown < 0.002) {
		discard;
	}
	vec3 straight = mix(bottom_color.rgb, top_color.rgb, clamp(p.y / aspect, 0.0, 1.0));
	vec3 mixed = mix(ASSUMED_BEHIND, straight, shown);
	vec3 behind = vt_display_to_scene(ASSUMED_BEHIND);
	ALBEDO = max((vt_display_to_scene(mixed) - behind * (1.0 - shown)) / max(shown, 0.001), vec3(0.0));
	ALPHA = shown;
}
