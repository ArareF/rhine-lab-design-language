// 调色管线曲线的换算（docs/GLASS.md §6）：film_finish 用保色相的 Naka–Rushton 曲线 y = x / (x + k)，
// 只压 RGB 最大分量，三个通道等比缩放；k 由锚点 anchor_in → anchor_out 解出。
// 透射比、原片颜色都是在显示线性空间里量的，要在这个空间里算，再换回场景值交给管线。
// contrast 固定按 1 算，和 film_finish 的默认值一致。高光去饱和（显示值 0.85 以上）没有反算。
//
// 用法：材质里写两个 uniform（默认 2.0、0.83）传进来；调色管线的锚点改了要一起改。
// anchor_in ≤ 0 表示镜头开了 film_finish 的 tone_bypass（3D 视口里就是显示线性值），两个方向都不换算。

#ifndef VT_TONE_INCLUDED
#define VT_TONE_INCLUDED

// 显示值的上限，避免 1 / (1 − y) 爆掉
#define VT_TONE_MAX_DISPLAY 0.995
#define VT_TONE_EPSILON 1e-5

float vt_tone_k(float anchor_in, float anchor_out) {
	return anchor_in * (1.0 - anchor_out) / anchor_out;
}

// 场景值 → 显示线性值
vec3 vt_scene_to_display(vec3 scene, float anchor_in, float anchor_out) {
	if (anchor_in <= 0.0) {
		return scene;
	}
	float peak = max(max(scene.r, max(scene.g, scene.b)), VT_TONE_EPSILON);
	return scene / (peak + vt_tone_k(anchor_in, anchor_out));
}

// 显示线性值 → 场景值
vec3 vt_display_to_scene(vec3 display, float anchor_in, float anchor_out) {
	if (anchor_in <= 0.0) {
		return display;
	}
	float peak = clamp(max(display.r, max(display.g, display.b)), VT_TONE_EPSILON, VT_TONE_MAX_DISPLAY);
	return display * vt_tone_k(anchor_in, anchor_out) / (1.0 - peak);
}

#endif
