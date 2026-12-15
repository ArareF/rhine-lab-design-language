// 玻璃公共函数（L2 透明层共用）：屏幕纹理磨砂采样、折射、菲涅尔、Beer–Lambert 吸收。
//
// 用法（spatial 着色器）：
//   #include "res://addons/vitrine/shaders/include/vt_glass.gdshaderinc"
//   uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap, repeat_disable;
//   uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
//   ...
//   float view_depth = -VERTEX.z;
//   vec2 uv = vt_refract_uv(SCREEN_UV, NORMAL, refraction);
//   float radius_uv = vt_world_to_screen_uv(frost * frost_radius, view_depth, PROJECTION_MATRIX);
//   vec3 behind = vt_frosted_sample(screen_tex, depth_tex, uv, radius_uv, view_depth,
//           INV_PROJECTION_MATRIX, FRAGCOORD.xy);
//
// 屏幕纹理只含不透明物体（见 docs/GLASS.md §3 分层模型）。
// 采样器由宿主着色器声明后传入，本文件不声明 uniform。

#ifndef VT_GLASS_INCLUDED
#define VT_GLASS_INCLUDED

// 盘形抽样点数（GLASS.md §4.2 要求 8–12 点）
#define VT_FROST_TAPS 12
// 黄金角：抽样点按 Vogel 螺旋排布，任意点数都分布均匀
#define VT_GOLDEN_ANGLE 2.39996323
#define VT_TAU 6.28318531
// mip 纹素边长 ≈ 半径 × 该系数。12 点盘形的相邻点间距约为半径的 0.5，
// 取更小的系数让纹素比点距小，多点平均把 mip 双线性插值的块状感抹平。
#define VT_FROST_LOD_SCALE 0.3
// 深度剔除的容差（视空间距离）：场景点比玻璃近这么多才算前景
#define VT_FROST_DEPTH_BIAS 0.02
// 半径小于半个像素时直接单点采样
#define VT_FROST_MIN_RADIUS_PX 0.5
// 斜视时路径长度的上限保护（NdotV 下限）
#define VT_MIN_N_DOT_V 0.05

// 视空间线性深度（正值，世界单位）。Forward+ / Mobile 下深度纹理存的就是 NDC z（4.3 起为反向 Z）。
float vt_linear_depth(sampler2D depth_tex, vec2 screen_uv, mat4 inv_projection) {
	float depth = textureLod(depth_tex, screen_uv, 0.0).r;
	vec4 view = inv_projection * vec4(screen_uv * 2.0 - 1.0, depth, 1.0);
	return -view.z / view.w;
}

// 世界尺寸换算成屏幕 UV（占视口高度的比例），用于让模糊半径跟着物体大小走，不随机位变。
// PROJECTION_MATRIX 带渲染后端的 y 翻转，[1][1] 可能是负数，所以取绝对值。
float vt_world_to_screen_uv(float world_size, float view_depth, mat4 projection) {
	return world_size * abs(projection[1][1]) * 0.5 / max(view_depth, 1e-4);
}

// 折射：屏幕 UV 按视空间法线的 xy 偏移（GLASS.md §4.2）。strength 为 UV 单位。
vec2 vt_refract_uv(vec2 screen_uv, vec3 view_normal, float strength) {
	return screen_uv + view_normal.xy * strength;
}

// 交错梯度噪声（Jimenez 2014），给盘形采样做逐像素旋转，打散固定图样。
float vt_interleaved_noise(vec2 frag_coord) {
	return fract(52.9829189 * fract(dot(frag_coord, vec2(0.06711056, 0.00583715))));
}

// 屏幕纹理磨砂采样：textureLod 降采样 + 盘形多点，带深度剔除。
//   radius_uv    模糊半径，占视口高度的比例（用 vt_world_to_screen_uv 换算）
//   glass_depth  玻璃片元的视空间深度（-VERTEX.z）；比它近的场景点不计入模糊
//   frag_coord   FRAGCOORD.xy，用于逐像素旋转
// 宿主的 screen_tex 必须带 filter_linear_mipmap，否则 lod 不起作用。
vec3 vt_frosted_sample(sampler2D screen_tex, sampler2D depth_tex, vec2 screen_uv, float radius_uv,
		float glass_depth, mat4 inv_projection, vec2 frag_coord) {
	vec2 tex_size = vec2(textureSize(screen_tex, 0));
	float radius_px = radius_uv * tex_size.y;
	if (radius_px < VT_FROST_MIN_RADIUS_PX) {
		return textureLod(screen_tex, screen_uv, 0.0).rgb;
	}
	float lod = log2(max(radius_px * VT_FROST_LOD_SCALE, 1.0));
	vec2 radius = vec2(radius_uv * tex_size.y / tex_size.x, radius_uv);
	float rotation = vt_interleaved_noise(frag_coord) * VT_TAU;
	vec3 sum = vec3(0.0);
	float weight_sum = 0.0;
	for (int i = 0; i < VT_FROST_TAPS; i++) {
		float r = sqrt((float(i) + 0.5) / float(VT_FROST_TAPS));
		float a = float(i) * VT_GOLDEN_ANGLE + rotation;
		vec2 uv = clamp(screen_uv + vec2(cos(a), sin(a)) * r * radius, vec2(0.0), vec2(1.0));
		float scene_depth = vt_linear_depth(depth_tex, uv, inv_projection);
		float w = step(glass_depth - VT_FROST_DEPTH_BIAS, scene_depth);
		sum += textureLod(screen_tex, uv, lod).rgb * w;
		weight_sum += w;
	}
	if (weight_sum < 0.5) {
		return textureLod(screen_tex, screen_uv, lod).rgb;
	}
	return sum / weight_sum;
}

// 同上，再把离玻璃远的东西混向 far_scene：粗糙透射把远处糊成一片，看不出形状，屏幕纹理的有限半径做不到。
// 必须逐个抽样点混：按片元中心的深度混，贴着玻璃的东西（盒内卷盘）的轮廓会被抠出硬边。
//   far_range  到玻璃的距离从 x 到 y 渐入；far_amount 混多少
vec3 vt_frosted_sample_far(sampler2D screen_tex, sampler2D depth_tex, vec2 screen_uv, float radius_uv,
		float glass_depth, mat4 inv_projection, vec2 frag_coord, vec3 far_scene, vec2 far_range, float far_amount) {
	vec2 tex_size = vec2(textureSize(screen_tex, 0));
	float radius_px = radius_uv * tex_size.y;
	if (radius_px < VT_FROST_MIN_RADIUS_PX) {
		return textureLod(screen_tex, screen_uv, 0.0).rgb;
	}
	float lod = log2(max(radius_px * VT_FROST_LOD_SCALE, 1.0));
	vec2 radius = vec2(radius_uv * tex_size.y / tex_size.x, radius_uv);
	float rotation = vt_interleaved_noise(frag_coord) * VT_TAU;
	vec3 sum = vec3(0.0);
	float weight_sum = 0.0;
	for (int i = 0; i < VT_FROST_TAPS; i++) {
		float r = sqrt((float(i) + 0.5) / float(VT_FROST_TAPS));
		float a = float(i) * VT_GOLDEN_ANGLE + rotation;
		vec2 uv = clamp(screen_uv + vec2(cos(a), sin(a)) * r * radius, vec2(0.0), vec2(1.0));
		float scene_depth = vt_linear_depth(depth_tex, uv, inv_projection);
		float w = step(glass_depth - VT_FROST_DEPTH_BIAS, scene_depth);
		float far = far_amount * smoothstep(far_range.x, far_range.y, scene_depth - glass_depth);
		sum += mix(textureLod(screen_tex, uv, lod).rgb, far_scene, far) * w;
		weight_sum += w;
	}
	if (weight_sum < 0.5) {
		return textureLod(screen_tex, screen_uv, lod).rgb;
	}
	return sum / weight_sum;
}

// 菲涅尔（Schlick）。f0 为正视反射率，玻璃约 0.04。
float vt_fresnel(float n_dot_v, float f0) {
	float m = 1.0 - clamp(n_dot_v, 0.0, 1.0);
	float m2 = m * m;
	return f0 + (1.0 - f0) * m2 * m2 * m;
}

// 揭示遮罩：1 已揭示（清晰），0 未揭示（磨砂）。progress 从 0 到 1 时自上而下揭示。
// 前沿下缘从 1 + feather（全未揭示）线性移到 0（全揭示），羽化带在它上方。
//   local_y、bottom、top  网格局部 y 和揭示区间
//   feather               羽化宽度，占揭示区间高度的比例
float vt_reveal_mask(float local_y, float progress, float bottom, float top, float feather) {
	float h = (local_y - bottom) / max(top - bottom, 1e-4);
	float edge = (1.0 - progress) * (1.0 + feather);
	return smoothstep(edge - feather, edge, h);
}

// Beer–Lambert 吸收：返回透射率。
//   tint_per_unit  光走过 1 个世界单位后的透射色（越暖越偏琥珀）
//   thickness      玻璃厚度；路径长度按 thickness / NdotV 计，斜看更厚更暖
vec3 vt_beer_lambert(vec3 tint_per_unit, float thickness, float n_dot_v) {
	float path = thickness / max(n_dot_v, VT_MIN_N_DOT_V);
	return pow(max(tint_per_unit, vec3(1e-4)), vec3(path));
}

#endif
