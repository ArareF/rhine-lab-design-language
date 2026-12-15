// 碎晶的发光件（docs/lab-notes/R4-orig.md）：kind 0 是菱形发光框（带一圈泛光，这一幕关了后期泛光），kind 1 是揭开时切面上那条亮线，kind 2 是半透明白板加的那一层（另一层是 shard_veil_mul 的乘）。都是往上加光（场景值），压在深色物体上才看得见。
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, depth_test_disabled, cull_disabled, fog_disabled, shadows_disabled;

uniform int kind = 0;
uniform float fade : hint_range(0.0, 1.0) = 1.0;

group_uniforms frame;
// 菱形的半宽、半高、线宽（UV 坐标，中心是 0，边是 1）
uniform vec2 frame_half = vec2(0.375, 0.46);
uniform float frame_width = 0.042;
uniform vec3 frame_color = vec3(5.0, 3.6, 2.2);
uniform vec3 halo_color = vec3(1.6, 0.62, 0.12);
uniform float halo_radius = 0.6;
uniform float halo_amount = 0.16;

group_uniforms bar;
uniform vec3 bar_color = vec3(3.0, 2.5, 1.5);
// 亮线的厚度（UV）
uniform float bar_core = 0.1;

group_uniforms veil;
uniform float veil_add = 0.0;

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	vec3 light = vec3(0.0);
	if (kind == 0) {
		float diamond = abs(p.x) / frame_half.x + abs(p.y) / frame_half.y;
		float scale = 1.0 / length(vec2(1.0 / frame_half.x, 1.0 / frame_half.y));
		float dist = abs(diamond - 1.0) * scale;
		float line = 1.0 - smoothstep(frame_width * 0.75, frame_width * 1.25, dist);
		float bloom = exp(-dist * dist / (frame_width * frame_width * 9.0));
		float halo = exp(-dot(p, p) / (halo_radius * halo_radius));
		light = frame_color * line + halo_color * (bloom * 0.8 + halo * halo_amount);
	} else if (kind == 2) {
		light = vec3(veil_add);
	} else {
		float x_soft = 1.0 - smoothstep(0.9, 1.0, abs(p.x));
		float core = 1.0 - smoothstep(bar_core * 0.5, bar_core, abs(p.y));
		float soft = exp(-p.y * p.y / 0.12);
		light = bar_color * x_soft * (core + soft * 0.3);
	}
	ALBEDO = light * fade;
}
