// 噪点条（VtNoiseBar）：一块灰色雪花，seed_value 每格换一个数。
shader_type canvas_item;
render_mode unshaded;

uniform vec4 ink : source_color = vec4(0.25, 0.25, 0.25, 1.0);
uniform float seed_value = 0.0;
// 雪花一颗多大（px）
const float GRAIN_PX = 2.0;

// 整数格子上的哈希（sin 的那种在大坐标上会出斜纹）
float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

void fragment() {
	vec2 cell = floor(FRAGCOORD.xy / GRAIN_PX);
	float grain = hash(cell + floor(seed_value * 97.0));
	COLOR = vec4(ink.rgb * (0.15 + 2.4 * grain * grain * grain), ink.a);
}
