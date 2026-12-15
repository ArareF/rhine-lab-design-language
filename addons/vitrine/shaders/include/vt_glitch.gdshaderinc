// RGB 故障的共用部分：film_finish（3D 画面）和 canvas_glitch（平面层的一块）都用。全是 0 时不做。
// 按行错位（一行行的带子各自横移）、三通道错开、横向拖影在两边的着色器里取样；这里给行错位的量和最后的洗色、扫描线、噪点、边上的竖条。
// 这些量都是每帧跳的（时间表一格一格给），不是平滑动画。

// 每格换一次的种子：换了，行错位的图样就换
uniform float glitch_seed = 0.0;
// 行错位的幅度、三通道错开、横向拖影的长度（都是 px，按 1920 宽）
uniform float glitch_slice_px = 0.0;
uniform float glitch_split_px = 0.0;
uniform float glitch_smear_px = 0.0;
// 洗色：把画面往这个颜色带，a 是比例
uniform vec4 glitch_wash = vec4(0.0, 0.0, 0.0, 0.0);
// 细扫描线的深度、噪点的幅度（显示值）
uniform float glitch_scanline = 0.0;
uniform float glitch_noise = 0.0;
// 画面两边的竖条变亮（显示值）
uniform float glitch_side = 0.0;

const float VT_GLITCH_WIDTH = 1920.0;
// 3D 画面错开的倍数、拖影带多少竖向（画面糊而不只是横拖）
const float VT_GLITCH_FILM_SPLIT = 4.0;
const float VT_GLITCH_FILM_SOFT = 0.5;
const float VT_GLITCH_HEIGHT = 1080.0;
// 拖影的取样数
const int VT_GLITCH_TAPS = 9;
// 行错位的带子高度（px）：宽带和窄带叠起来
const vec2 VT_GLITCH_BANDS = vec2(46.0, 9.0);
const float VT_GLITCH_SCANLINE_PERIOD = 5.0;
// 边上的竖条：离边多远开始（UV），每条多宽（UV）
const float VT_GLITCH_SIDE_REACH = 0.1;
const float VT_GLITCH_SIDE_STRIPE = 0.018;
// 噪点是一小块一小块的（压缩坏掉的样子）
const float VT_GLITCH_NOISE_BLOCK = 5.0;

float vt_glitch_hash(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

// 这一行横移多少（UV）。大部分带子不动，少数带子移得多
float vt_glitch_row_shift(vec2 uv) {
	float y = uv.y * VT_GLITCH_HEIGHT;
	float wide = vt_glitch_hash(vec2(floor(y / VT_GLITCH_BANDS.x), glitch_seed)) - 0.5;
	float thin = vt_glitch_hash(vec2(floor(y / VT_GLITCH_BANDS.y), glitch_seed + 7.0)) - 0.5;
	float picked = abs(wide) > 0.28 ? wide : thin * 0.35;
	return picked * 2.0 * glitch_slice_px / VT_GLITCH_WIDTH;
}

// 洗色、扫描线、边上的竖条、噪点。color 是显示值
vec3 vt_glitch_finish(vec3 color, vec2 uv, vec2 fragcoord) {
	color = mix(color, glitch_wash.rgb, glitch_wash.a);
	if (glitch_side > 0.0) {
		float from_edge = min(uv.x, 1.0 - uv.x);
		float stripe = floor(from_edge / VT_GLITCH_SIDE_STRIPE);
		float amount = (1.0 - smoothstep(0.0, VT_GLITCH_SIDE_REACH, from_edge)) * (0.65 + 0.35 * vt_glitch_hash(vec2(stripe, step(uv.x, 0.5))));
		color += glitch_side * amount;
	}
	if (glitch_scanline > 0.0) {
		float wave = sin(fragcoord.y * 6.28318 / VT_GLITCH_SCANLINE_PERIOD) * 0.5 + 0.5;
		color -= glitch_scanline * wave;
	}
	if (glitch_noise > 0.0) {
		color += (vt_glitch_hash(floor(fragcoord / VT_GLITCH_NOISE_BLOCK) + glitch_seed * vec2(17.0, 59.0)) - 0.5) * glitch_noise;
	}
	return clamp(color, vec3(0.0), vec3(1.0));
}
