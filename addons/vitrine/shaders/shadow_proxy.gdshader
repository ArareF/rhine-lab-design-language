// 只投影的替身用的不透明材质。透明材质（blend_mix）不进阴影图（Godot 4.7 实测），
// 透明物要投影时，给它一个 cast_shadow = SHADOWS_ONLY 的替身，用这个材质。
// clip_below 和 glass_bead 的同名参数一致：世界 y 低于它的部分不投影（物体自上而下揭开时影子跟着长出来）。
shader_type spatial;
render_mode unshaded, cull_disabled;

uniform float clip_below = -1000000.0;

varying float v_world_y;

void vertex() {
	v_world_y = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}

void fragment() {
	if (v_world_y < clip_below) {
		discard;
	}
	ALBEDO = vec3(0.0);
}
