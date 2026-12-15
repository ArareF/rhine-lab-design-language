// X 光壳（透明，乘法混合）：半透明的灰色壳，只衰减身后的光、不散射、不折射。乘法和前后顺序无关，几层壳叠起来不用排序。
// 透射 = exp(−密度 × 权重 / |N·V|)：掠射时光程长，壳的边缘自然变深，读成圆润的实体。
// 顶点色 r 是这个位置的权重（VtRevolveMesh 按轮廓点给）。stripe_count 大于 0 时沿 UV.x 分成竖条（格栅），条之间透光。
// 输出是显示线性值的透射比：镜头要开 film_finish 的 tone_bypass（这样乘出来才是真的透射）。
shader_type spatial;
render_mode unshaded, blend_mul, depth_draw_never, cull_disabled, fog_disabled;

// 整体强度：0 完全看不见（透射 1），1 正常。淡入淡出用
uniform float strength : hint_range(0.0, 1.0) = 1.0;
// 正视时单层的光学密度
uniform float density = 0.15;
// 每个通道的密度比例：大于 1 的通道吸收多。(1, 1, 1) 是中性灰
uniform vec3 absorb_tint = vec3(1.0, 1.0, 1.0);
// 掠射时 |N·V| 的下限，防止边缘全黑
uniform float grazing_floor : hint_range(0.01, 1.0) = 0.12;
// 格栅：一圈多少条，0 不要。条的宽度占比
uniform float stripe_count = 0.0;
uniform float stripe_fill : hint_range(0.0, 1.0) = 0.5;

void fragment() {
	float n_dot_v = max(abs(dot(NORMAL, VIEW)), grazing_floor);
	float amount = density * COLOR.r / n_dot_v;
	if (stripe_count > 0.0) {
		float position = UV.x * stripe_count;
		float blur = fwidth(position);
		float cell = abs(fract(position) - 0.5) * 2.0;
		float stripe = 1.0 - smoothstep(stripe_fill - blur, stripe_fill + blur, cell);
		// 条比一个像素还细时退成平均
		amount *= mix(stripe, stripe_fill, clamp(blur * 2.0 - 1.0, 0.0, 1.0));
	}
	ALBEDO = exp(-amount * absorb_tint * strength);
}
