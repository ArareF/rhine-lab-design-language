// 剪影（canvas_item，挂在 VtImageSlot 上）：贴图的 alpha 是形状，RGB 是低频的颜色；上面压一层很淡的网点。
// 可选的运动模糊（沿一个方向）、虚焦（一圈取样）、按行错开（扫过来时边缘撕裂的样子）。默认都不做。
shader_type canvas_item;

// 贴图 1 倍时的尺寸（px），把 px 换成 UV
uniform vec2 image_px = vec2(1920.0, 1080.0);
// 网点：周期（px）、亮度（加在显示值上）、起作用的亮度下限（越亮的地方网点越明显，全黑处几乎没有）
uniform float dot_pitch = 12.0;
uniform float dot_strength = 0.03;
uniform float dot_from_level = 0.08;
uniform float dot_to_level = 0.2;
// 运动模糊的长度（px，方向就是向量方向）
uniform vec2 motion_px = vec2(0.0);
// 虚焦半径（px）
uniform float blur_px = 0.0;
// 按行错开的最大距离（px）和每段的高度（px）
uniform float slice_px = 0.0;
uniform float slice_height = 26.0;

const int MOTION_TAPS = 20;
const int BLUR_TAPS = 16;
const float GOLDEN_ANGLE = 2.39996;
const float DOT_FADE_BLUR_PX = 4.0;

float hash11(float x) {
	return fract(sin(x * 127.1) * 43758.5453);
}

// 带 alpha 权重累加，半透明边缘不发黑
vec4 gather(sampler2D source, vec2 uv) {
	vec4 c = texture(source, uv);
	return vec4(c.rgb * c.a, c.a);
}

void fragment() {
	vec2 uv = UV;
	if (slice_px > 0.0) {
		float row = floor(uv.y * image_px.y / slice_height);
		uv.x += (hash11(row) - 0.5) * 2.0 * slice_px / image_px.x;
	}
	vec4 sum = vec4(0.0);
	if (dot(motion_px, motion_px) > 0.25) {
		for (int i = 0; i < MOTION_TAPS; i++) {
			float k = (float(i) + 0.5) / float(MOTION_TAPS) - 0.5;
			sum += gather(TEXTURE, uv + motion_px * k / image_px);
		}
		sum /= float(MOTION_TAPS);
	} else if (blur_px > 0.25) {
		for (int i = 0; i < BLUR_TAPS; i++) {
			float a = float(i) * GOLDEN_ANGLE;
			vec2 offset = vec2(cos(a), sin(a)) * sqrt((float(i) + 0.5) / float(BLUR_TAPS)) * blur_px;
			sum += gather(TEXTURE, uv + offset / image_px);
		}
		sum /= float(BLUR_TAPS);
	} else {
		sum = gather(TEXTURE, uv);
	}
	vec3 color = sum.a > 0.0001 ? sum.rgb / sum.a : vec3(0.0);
	// 网点：45° 的方格，圆点
	vec2 px = uv * image_px;
	vec2 cell = vec2(px.x + px.y, px.x - px.y) / (dot_pitch * 1.41421);
	vec2 fractional = fract(cell) - 0.5;
	float round_dot = 1.0 - smoothstep(0.18, 0.32, length(fractional));
	float level = dot(color, vec3(0.3333));
	// 虚了就看不见网点了
	float dot_fade = 1.0 - smoothstep(0.0, DOT_FADE_BLUR_PX, blur_px);
	color += round_dot * dot_strength * dot_fade * smoothstep(dot_from_level, dot_to_level, level);
	// COLOR 进来时已经乘过贴图，这里直接写（节点的 modulate 在后面乘）
	COLOR = vec4(color, sum.a);
}
