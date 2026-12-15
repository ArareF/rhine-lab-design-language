// 厚玻璃板（L2 透明层）：科室面板的外层（docs/GLASS.md §4.4，金帧 pv_0138）。
// 几乎透明，靠倒角上的长条高光、厚度边暗线和六边形蚀刻显形；背后的东西离得越远越虚。
// 厚度边是暗线：沿厚边方向看进去，光在板里来回全反射、走很长的路，吸收多；只有灯照到厚边、光射进来的地方才亮。
//
// 网格用 VtRoundedBoxMesh：局部原点在中心，正面朝 +Z。slab_size 要和网格的 size 一致。
// 倒角上的长条高光来自天空柔光箱和镜头里的面光源（Godot 的镜面反射），本着色器不画假高光。
// 屏幕纹理只含不透明物体：玻璃背后的白板、文字要是不透明材质（GLASS.md §3）。
shader_type spatial;
render_mode blend_mix, depth_draw_always, cull_back, fog_disabled;

#include "res://addons/vitrine/shaders/include/vt_glass.gdshaderinc"

// 尖顶六边形格子的基矢 (1, √3)：相邻中心距 1，内切圆半径 0.5，外接圆半径 1/√3
#define HEX_LATTICE vec2(1.0, 1.7320508)
#define HEX_CIRCUMRADIUS 0.57735027
// 斜边的法向（尖顶格子里，与 x 轴成 60°）
#define HEX_SLANT_NORMAL vec2(0.5, 0.8660254)
// 只有正面带蚀刻：局部法线 z 超过这个值才算正面
#define FRONT_FACE_MIN_NZ 0.995
// 背面蚀刻的视差：折射光线的 z 分量下限，防止掠射时位移发散
#define MIN_REFRACTED_Z 0.2

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;

group_uniforms slab;
// 网格完整尺寸，和 VtRoundedBoxMesh.size 一致：用来归一化局部坐标、算厚度
uniform vec3 slab_size = vec3(14.8, 10.0, 0.35);
// 折射率：只用来算背面蚀刻的视差
uniform float ior = 1.5;

group_uniforms haze;
// 轻微雾化：背后的物体离玻璃越远越虚。
// 模糊半径（世界单位）= haze_base + haze_spread × 背后距离，不超过 haze_max
uniform float haze_base = 0.004;
uniform float haze_spread = 0.03;
uniform float haze_max = 0.25;
// 雾化的乳白：作为受光的漫反射，让玻璃比背后略亮
uniform vec4 milk_color : source_color = vec4(0.95, 0.94, 0.93, 1.0);
uniform float milk_amount : hint_range(0.0, 1.0) = 0.2;

group_uniforms optics;
// 倒角折射：屏幕 UV 按"法线偏离正面法线的量"偏移。平面区不偏移
uniform float bevel_refraction = 0.03;
// 每走 1 个单位的透射色（轻微吸收，偏暖灰）
uniform vec4 absorb_tint : source_color = vec4(0.96, 0.96, 0.94, 1.0);
uniform float f0 : hint_range(0.0, 1.0) = 0.04;
uniform float roughness : hint_range(0.0, 1.0) = 0.1;

group_uniforms edge;
// 厚度边的范围：|n.xy|（局部法线偏离正面的正弦）从 edge_range.x 到 edge_range.y 渐入，覆盖圆边和侧面。
// 正视时圆边上的屏幕位置和这个正弦成正比，所以暗线在上下边也能铺满整条圆边
uniform vec2 edge_range = vec2(0.1, 0.5);
// 厚度边暗线：沿厚边方向那条长路径上的总透射色（不是每单位），越小越暗
uniform vec4 edge_transmit : source_color = vec4(0.6, 0.6, 0.58, 1.0);
// 光射进来的地方才亮：圆边外侧按受光做漫反射（ALBEDO），灯照不到就只剩暗线。
// 外侧朝向哪边就被哪边的灯照亮：上边迎着上方的条形灯、左边迎着主光，下边背光。
// edge_scatter_range 是 (1 − |n.z|) 的渐入区间，只取圆边外侧那一段
uniform vec4 edge_scatter_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float edge_scatter : hint_range(0.0, 1.0) = 0.5;
uniform vec2 edge_scatter_range = vec2(0.3, 0.7);
// 旧做法（P0-C）：侧面不管受不受光一律提亮。pv_0138 里厚度边是暗线，配方里设 0，只为兼容保留。
// glow_range 是 (1 − |n.z|) 的渐入区间
uniform vec4 edge_glow_color : source_color = vec4(1.0, 0.99, 0.97, 1.0);
uniform float edge_glow = 0.0;
uniform vec2 edge_glow_range = vec2(0.55, 0.95);
// 倒角中段的全反射暗化：光在这里大多被反射走，透射变暗，读成细暗线
uniform float bevel_dark : hint_range(0.0, 1.0) = 0.85;
// 倒角中段的范围（1 − |n.z|）
uniform vec2 bevel_band = vec2(0.02, 0.7);

group_uniforms etch;
// 平顶六边形蚀刻：外接圆半径和线宽（世界单位）
uniform float etch_cell = 0.41;
uniform float etch_line = 0.032;
// 蚀刻处更磨砂、更白
uniform float etch_frost_radius = 0.12;
uniform float etch_milk : hint_range(0.0, 1.0) = 0.3;
// 蚀刻槽把影棚四周的光散射出来：在白底上也要比底更亮，所以单独加一点自发光（HDR）
uniform float etch_glow = 0.45;
uniform float etch_opacity : hint_range(0.0, 1.0) = 1.0;
// 横向分布：归一化局部 x（0 左缘，1 右缘）在 etch_fade 区间内渐入，主要出现在右侧
uniform vec2 etch_fade = vec2(0.4, 0.75);
// 每个格子的强弱随机程度：0 全部一样，1 有的格子几乎看不见
uniform float etch_cell_variation : hint_range(0.0, 1.0) = 0.75;
// 背面蚀刻：透过厚度看到的第二层格子，按折射视差错开，表现板厚
uniform float etch_back : hint_range(0.0, 1.0) = 0.35;
group_uniforms;

varying vec3 v_local_pos;
varying vec3 v_local_normal;
// 局部空间里从相机指向顶点的向量
varying vec3 v_local_view;
// 正面法线（局部 +Z）在视空间的方向
varying vec3 v_face_normal_view;

void vertex() {
	v_local_pos = VERTEX;
	v_local_normal = NORMAL;
	vec3 camera_local = (inverse(MODEL_MATRIX) * vec4(INV_VIEW_MATRIX[3].xyz, 1.0)).xyz;
	v_local_view = VERTEX - camera_local;
	v_face_normal_view = normalize((MODELVIEW_MATRIX * vec4(0.0, 0.0, 1.0, 0.0)).xyz);
}

// 平顶六边形网格。cell 为外接圆半径。返回 (到最近一条边的距离, 格子编号.xy)，距离单位与 p 相同
vec3 hex_grid(vec2 p, float cell) {
	float scale = HEX_CIRCUMRADIUS / cell;
	// 平顶 = 尖顶格子交换 xy
	vec2 q = p.yx * scale;
	vec2 half_lattice = HEX_LATTICE * 0.5;
	vec2 a = mod(q, HEX_LATTICE) - half_lattice;
	vec2 b = mod(q - half_lattice, HEX_LATTICE) - half_lattice;
	vec2 g = dot(a, a) < dot(b, b) ? a : b;
	vec2 ag = abs(g);
	float hex_distance = max(dot(ag, HEX_SLANT_NORMAL), ag.x);
	return vec3((0.5 - hex_distance) / scale, q - g);
}

float cell_hash(vec2 id) {
	return fract(sin(dot(id, vec2(12.9898, 78.233))) * 43758.5453);
}

// 某点的蚀刻强度（0–1）：线 × 格子随机强弱
float etch_at(vec2 p) {
	vec3 hex = hex_grid(p, etch_cell);
	float aa = fwidth(hex.x);
	float half_line = etch_line * 0.5;
	float line = 1.0 - smoothstep(half_line - aa, half_line + aa, hex.x);
	float cell_weight = mix(1.0, cell_hash(hex.yz), etch_cell_variation);
	return line * cell_weight;
}

void fragment() {
	vec3 local_normal = normalize(v_local_normal);
	float side = 1.0 - abs(local_normal.z);
	float n_dot_v = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float view_depth = -VERTEX.z;

	// 蚀刻：只在正面，按局部 x 渐入；背面那层按折射视差错开。
	// 不放进分支：etch_at 里有 fwidth，分支内求导数在相邻像素走不同分支时没有定义
	float front = step(FRONT_FACE_MIN_NZ, local_normal.z);
	float region = smoothstep(etch_fade.x, etch_fade.y, v_local_pos.x / slab_size.x + 0.5);
	vec3 refracted = refract(normalize(v_local_view), vec3(0.0, 0.0, 1.0), 1.0 / ior);
	vec2 back_p = v_local_pos.xy + refracted.xy * (slab_size.z / max(-refracted.z, MIN_REFRACTED_Z));
	float etch = max(etch_at(v_local_pos.xy), etch_at(back_p) * etch_back);
	etch *= front * region * etch_opacity;

	// 倒角折射：平面区不偏移，倒角上按法线的偏离量偏移
	vec2 uv = vt_refract_uv(SCREEN_UV, NORMAL - v_face_normal_view, bevel_refraction);
	uv = clamp(uv, vec2(0.0), vec2(1.0));

	// 雾化半径随背后距离增长
	float scene_depth = vt_linear_depth(depth_tex, uv, INV_PROJECTION_MATRIX);
	float behind = max(scene_depth - view_depth, 0.0);
	float haze_radius = min(haze_base + haze_spread * behind, haze_max);
	float radius_world = mix(haze_radius, etch_frost_radius, etch);
	float radius_uv = vt_world_to_screen_uv(radius_world, view_depth, PROJECTION_MATRIX);
	vec3 behind_color = vt_frosted_sample(screen_tex, depth_tex, uv, radius_uv, view_depth,
			INV_PROJECTION_MATRIX, FRAGCOORD.xy);

	vec3 transmit = behind_color * vt_beer_lambert(absorb_tint.rgb, slab_size.z, n_dot_v);
	float bevel = smoothstep(bevel_band.x, mix(bevel_band.x, bevel_band.y, 0.5), side)
			* (1.0 - smoothstep(mix(bevel_band.x, bevel_band.y, 0.5), bevel_band.y, side));
	transmit *= 1.0 - bevel_dark * bevel;
	float edge = smoothstep(edge_range.x, edge_range.y, length(local_normal.xy));
	transmit *= mix(vec3(1.0), edge_transmit.rgb, edge);

	float fresnel = vt_fresnel(n_dot_v, f0);
	float milk = mix(milk_amount, etch_milk, etch);
	float glow = smoothstep(edge_glow_range.x, edge_glow_range.y, side);

	float edge_outer = smoothstep(edge_scatter_range.x, edge_scatter_range.y, side);
	ALBEDO = mix(milk_color.rgb * milk, edge_scatter_color.rgb * edge_scatter, edge_outer);
	EMISSION = transmit * (1.0 - fresnel) * (1.0 - milk)
			+ milk_color.rgb * etch_glow * etch
			+ edge_glow_color.rgb * edge_glow * glow;
	ROUGHNESS = roughness;
	SPECULAR = 0.5;
}
