// 透光磨砂树脂的散射模型（`resin_plate`、`card_resin` 共用）。方向、距离都在网格局部坐标里，由调用的着色器换算好传进来。
// 每个片元沿视线在板里走一段（盒子的解析出口），算三件事：
//   不透明度：Beer–Lambert，1 - exp(-密度 × 路径)。
//   灯打进来的散射：路径上取几个点，每个点朝灯走到板外，路上衰减（vt_resin_self）；还要穿过邻居，每层乘一次带色的透射比（vt_resin_layers）。层数怎么数，各材质按自己的排法算。
//   环境光：只能从板边进来，到板边越远越弱（vt_resin_edge_depth）。
// 前向散射是 Henyey–Greenstein（vt_resin_phase）。

#ifndef VT_RESIN_SCATTER_INCLUDED
#define VT_RESIN_SCATTER_INCLUDED

#define VT_RESIN_EPSILON 1e-4
// 视线路径上取几个点（灯的散射）
#define VT_RESIN_LIGHT_SAMPLES 3

// 从盒内一点沿方向走到盒面的距离
float vt_resin_box_exit(vec3 p, vec3 d, vec3 half_size) {
	vec3 reach = (half_size - p * sign(d)) / max(abs(d), vec3(VT_RESIN_EPSILON));
	return max(min(reach.x, min(reach.y, reach.z)), 0.0);
}

// 路径上第 index 个采样点
vec3 vt_resin_sample_point(vec3 entry, vec3 dir, float path, int index) {
	return entry + dir * path * (float(index) + 0.5) / float(VT_RESIN_LIGHT_SAMPLES);
}

// 灯在板自身里走到 p 剩下的比例
float vt_resin_self(vec3 p, vec3 toward_light, vec3 half_size, float light_density) {
	return exp(-light_density * vt_resin_box_exit(p, toward_light, half_size));
}

// 穿过 layers 层邻居剩下的比例，每个通道不一样：蓝的走得最快，所以堆的深处发暖
vec3 vt_resin_layers(vec3 layer_tint, float layers) {
	return pow(layer_tint, vec3(layers));
}

// 片元到板边的距离除以环境光能走的长度，就是环境光穿过的层数
float vt_resin_edge_depth(vec2 p, vec2 half_xy, float reach) {
	vec2 to_edge = half_xy - abs(p);
	return max(min(to_edge.x, to_edge.y), 0.0) / max(reach, VT_RESIN_EPSILON);
}

// 环境光到板深处剩下多少：有光泄进来，不会到 0
float vt_resin_edge_ambient(float edge_depth, float ambient_floor) {
	return mix(ambient_floor, 1.0, exp(-edge_depth));
}

// Henyey–Greenstein：光的行进方向是 -L，视线朝相机是 -dir。迎着灯看更亮
float vt_resin_phase(vec3 toward_light, vec3 dir, float g, float amount) {
	float cos_angle = dot(toward_light, dir);
	float g2 = g * g;
	float phase_value = (1.0 - g2) / pow(max(1.0 + g2 - 2.0 * g * cos_angle, VT_RESIN_EPSILON), 1.5);
	return mix(1.0, phase_value, amount);
}

#endif
