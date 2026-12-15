// 半透明白板乘的那一层（docs/lab-notes/R4-orig.md）：见 object_orig.gd 的 _setup_veil。乘数大于 1，把后面的东西抬亮。
shader_type spatial;
render_mode unshaded, blend_mul, depth_draw_never, depth_test_disabled, cull_disabled, fog_disabled, shadows_disabled;

uniform float gain = 1.0;

void fragment() {
	ALBEDO = vec3(gain);
}
