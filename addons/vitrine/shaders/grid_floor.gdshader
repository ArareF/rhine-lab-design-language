// 网格地面（不透明、不受光）：平面上的方格线，显示值直接给，镜头要开 film_finish 的 tone_bypass。
// 线宽按世界单位，用屏幕导数抗锯齿。opacity 把整张地面（底色和线）混回背景色，淡入淡出用；远处也融回背景。
shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled;

// 整张地面的不透明度。0 就是背景
uniform float opacity : hint_range(0.0, 1.0) = 1.0;
// 从 reveal_center 往外铺开：半径（世界单位，局部 xy）内是整张的，再往外 reveal_soft 淡到 reveal_outside。半径取很大就是整张
uniform vec2 reveal_center = vec2(0.0);
uniform float reveal_radius = 1000.0;
uniform float reveal_soft = 2.0;
uniform float reveal_outside : hint_range(0.0, 1.0) = 0.0;
uniform vec4 background_color : source_color = vec4(0.9216, 0.902, 0.8863, 1.0);
uniform vec4 floor_color : source_color = vec4(0.87, 0.85, 0.82, 1.0);
uniform vec4 line_color : source_color = vec4(0.66, 0.64, 0.62, 1.0);
// 线两边的浅一圈（线的倒角）
uniform vec4 line_edge_color : source_color = vec4(0.80, 0.78, 0.75, 1.0);
// 格子边长、线宽、浅边的总宽（世界单位）
uniform float cell_size = 0.2;
uniform float line_width = 0.022;
uniform float edge_width = 0.036;
// 格子原点（世界单位，局部 xy）
uniform vec2 grid_origin = vec2(0.0);
// 从多远开始融回背景、到多远融完（视线距离）
uniform vec2 far_fade = vec2(60.0, 120.0);

varying vec2 v_plane;

void vertex() {
	v_plane = VERTEX.xy;
}

float grid_line(vec2 p, float width) {
	vec2 cell = abs(fract((p - grid_origin) / cell_size + 0.5) - 0.5) * cell_size;
	vec2 blur = fwidth(p) * 0.75;
	vec2 hit = 1.0 - smoothstep(vec2(width * 0.5) - blur, vec2(width * 0.5) + blur, cell);
	// 线比一个像素还细时按覆盖率走，不闪
	hit *= min(vec2(1.0), vec2(width) / max(blur * 2.0, vec2(1e-5)));
	return max(hit.x, hit.y);
}

void fragment() {
	float edge = grid_line(v_plane, edge_width);
	float line = grid_line(v_plane, line_width);
	vec3 color = mix(floor_color.rgb, line_edge_color.rgb, edge);
	color = mix(color, line_color.rgb, line);
	float far = smoothstep(far_fade.x, far_fade.y, -VERTEX.z);
	float spread = 1.0 - smoothstep(reveal_radius, reveal_radius + reveal_soft, length(v_plane - reveal_center));
	ALBEDO = mix(background_color.rgb, color, opacity * (1.0 - far) * mix(reveal_outside, 1.0, spread));
}
