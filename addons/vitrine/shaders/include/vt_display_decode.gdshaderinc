// 显示值 → 场景值：film_finish 调色曲线（Naka–Rushton，保色相）的反函数。
// 平面层、原片抠的图是显示值；要放进走调色管线的 3D（经 film_finish 再映射一遍）时，先换算回场景值，出来的颜色才和平面层画的一样。
// 锚点和 film_finish 的默认值一致（背景场景值 2.0 对应显示线性值 0.83）。film_finish 的反差、高光去饱和不反算：只有接近纯白的像素有一点差。

#ifndef VT_DISPLAY_DECODE_INCLUDED
#define VT_DISPLAY_DECODE_INCLUDED

#define VT_ANCHOR_IN 2.0
#define VT_ANCHOR_OUT 0.83
// 曲线在 1 处发散，显示值封顶
#define VT_DISPLAY_PEAK_LIMIT 0.995

vec3 vt_srgb_to_linear(vec3 c) {
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c));
}

// 显示线性值 → 场景值
vec3 vt_display_to_scene(vec3 display_linear) {
	float peak = max(max(display_linear.r, display_linear.g), display_linear.b);
	if (peak <= 0.0) {
		return vec3(0.0);
	}
	float k = VT_ANCHOR_IN * (1.0 - VT_ANCHOR_OUT) / VT_ANCHOR_OUT;
	float limited = min(peak, VT_DISPLAY_PEAK_LIMIT);
	return display_linear * (k * limited / (1.0 - limited) / peak);
}

#endif
