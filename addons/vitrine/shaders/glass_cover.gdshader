// 玻璃盖板（L2，透明）：抽出档案盒的盒身，一个网格，只画外表面。磨砂表示加密，清晰表示已解密（docs/DESIGN.md「玻璃分级」）。
// 配方见 docs/GLASS.md §4.2：屏幕纹理折射 + 盘形磨砂（带深度剔除）+ 透射 + 磨砂散射 + 菲涅尔。
// 透射比和原片颜色都是显示线性空间的量，所以透射和散射都在这个空间里算，再反算成场景值输出（vt_tone）。
// 揭示：实例 uniform clarity 从 0 到 1 时，按网格局部 y 自上而下羽化变清晰。
// 屏幕纹理只含不透明物体，所以盖板前的标签、墨迹放在透明通道、排在盖板之后画，不进屏幕纹理。
//
// 顶点色是面标记（tools/blender/export_glb.py 烘的）：r 刻线（cst_line）、g 窄深槽（cst_dark）、b 左右端面（cst_edge）。
// PC 坐标：盒面宽 3000、高 2000，左上为原点；h 是距盒背的高度。1 单位 = 600 PC。
shader_type spatial;
render_mode blend_mix, depth_draw_always, cull_back, fog_disabled;

#include "res://addons/vitrine/shaders/include/vt_glass.gdshaderinc"
#include "res://addons/vitrine/shaders/include/vt_tone.gdshaderinc"

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;

// 揭示进度，按实例设（GeometryInstance3D.set_instance_shader_parameter）：0 全磨砂，1 全清晰
instance uniform float clarity : hint_range(0.0, 1.0) = 0.0;

group_uniforms frost;
// 磨砂模糊随「后面的东西离玻璃多远」变大（真实磨砂玻璃：贴着的清楚，越远越糊）。
// 全磨砂时半径 = min(frost_radius_min + 间距 × frost_spread, frost_radius)，世界单位，间距按视线方向的深度差算。
uniform float frost_radius_min = 0.02;
uniform float frost_spread = 0.3;
// 上限：盖板高度的 4–7%
uniform float frost_radius = 0.2;
// 透过去的比例（显示线性）：盒内卷盘的淡影靠它
uniform vec3 frost_transmit = vec3(0.72);
// 散射到正面的光（显示线性）：逆光穿过树脂、被磨砂层散射，盖板比背景还亮一点
uniform vec3 frost_scatter = vec3(0.29);
// 盒外的东西（阵列）被粗糙透射糊成一片，看不出形状：间距从 far_start 到 far_end，把后面的显示值混向 far_color
uniform vec4 far_color : source_color = vec4(0.922, 0.902, 0.886, 1.0);
uniform float far_veil : hint_range(0.0, 1.0) = 1.0;
uniform float far_start = 0.3;
uniform float far_end = 0.8;
uniform float roughness_frost : hint_range(0.0, 1.0) = 0.5;

group_uniforms clear;
// 折射强度（UV 单位，只在清晰态，磨砂态被糊掉了；嵌在盒面里的螺丝不然会在旁边错出一个影子）和清晰时的粗糙度
uniform float refraction = 0.002;
uniform float roughness_clear : hint_range(0.0, 1.0) = 0.04;
// 清晰时透过去的比例和散射（显示线性）。33s 还带着一层散射，35s 才完全清晰
uniform vec3 clear_transmit = vec3(0.934, 0.915, 0.884);
uniform vec3 clear_scatter = vec3(0.0);

group_uniforms faces;
// 顶带是实心的，光程长，比内区暗：y_pc 从 band_start 到 band_end 过渡，亮度乘 band_gain_*
uniform float band_start = 190.0;
uniform float band_end = 270.0;
uniform vec3 band_gain_frost = vec3(0.9);
uniform vec3 band_gain_clear = vec3(0.97);
// 左右端面的颜色（原片实测的显示值）。两半层：接缝 h=seam_h 以下是背壳。磨砂态沿 y 从 edge_frost 渐变到 edge_frost_low（y_pc 从 edge_low_y.x 到 edge_low_y.y）
uniform vec4 edge_frost : source_color = vec4(0.94, 0.93, 0.91, 1.0);
uniform vec4 edge_frost_low : source_color = vec4(0.94, 0.93, 0.91, 1.0);
uniform vec2 edge_low_y = vec2(600.0, 1200.0);
uniform vec4 edge_clear : source_color = vec4(0.86, 0.835, 0.82, 1.0);
uniform float edge_back_gain = 1.02;
uniform float seam_h = 78.0;
// 顶面、底面的颜色（原片实测的显示值）
uniform vec4 top_frost : source_color = vec4(0.91, 0.9, 0.88, 1.0);
uniform vec4 top_clear : source_color = vec4(0.835, 0.785, 0.75, 1.0);


group_uniforms lines;
// 刻线（COLOR.r）：清晰态只有朝下的槽壁变深，其余仍是树脂，读成「深线 + 一侧淡高光」；磨砂态看不出来
uniform vec4 line_color : source_color = vec4(0.34, 0.27, 0.2, 1.0);
uniform float line_strength : hint_range(0.0, 1.0) = 0.85;
uniform float line_wall_min : hint_range(0.0, 1.0) = 0.5;
uniform float line_down_full = -0.18;
uniform float line_down_none = -0.02;
// 磨砂态刻线隐约可见（原片 31s 能看到内面板轮廓）：亮度乘这个系数
uniform float line_frost_gain = 0.97;
// 窄深槽（COLOR.g）：清晰态是深线；磨砂态透过去再染色，形状不被糊掉，斜线条只留上半截粗条和底部小点
uniform vec4 pit_clear : source_color = vec4(0.58, 0.54, 0.49, 1.0);
uniform vec3 pit_through = vec3(0.86, 0.83, 0.8);
// 磨砂态斜线条隐去的两段 y_pc
uniform vec2 pit_gap_a = vec2(1703.0, 1721.0);
uniform vec2 pit_gap_b = vec2(1768.0, 1797.0);
uniform float pit_gap_soft = 3.0;
// 磨砂态刻线面留多少真法线：太少时内面板的轮廓完全消失（原片 31s 隐约能看到），1 时槽读得太实
uniform float frost_true_normal : hint_range(0.0, 1.0) = 0.6;

group_uniforms body;
// 正视反射率
uniform float f0 : hint_range(0.0, 1.0) = 0.04;
uniform float specular : hint_range(0.0, 1.0) = 0.5;

group_uniforms reveal;
// 揭示区间：盖板在网格局部 y 上的底和顶
uniform float reveal_bottom = 0.0;
uniform float reveal_top = 3.333;
// 羽化宽度，占揭示区间高度的比例（原片约 24%）
uniform float reveal_feather : hint_range(0.01, 1.0) = 0.24;

group_uniforms tone;
// 调色管线的曲线锚点，和 film_finish 一致。小于等于 0 表示镜头开了 tone_bypass，不换算
uniform float anchor_in = 2.0;
uniform float anchor_out : hint_range(0.05, 0.99) = 0.83;
group_uniforms;

// 1 单位 = 600 PC；盒高 2000 PC；局部 z = 0 对应 h = 75
const float PC_PER_UNIT = 600.0;
const float BOX_HEIGHT_PC = 2000.0;
const float BOX_WIDTH_UNITS = 5.0;
const float BOX_MID_H = 75.0;
// 按法线分顶面、底面的阈值
const vec2 TOP_FACE_NORMAL = vec2(0.5, 0.9);
// 磨砂抽样的旋转噪声逐帧换，靠 TAA 积分：固定不变时贴着玻璃的地方（半径小、mip 低）有一层织纹
const float NOISE_FRAME_OFFSET = 5.588238;
const float NOISE_FPS = 60.0;
const float NOISE_PERIOD = 64.0;

varying vec3 v_local;
varying vec3 v_local_normal;

void vertex() {
	v_local = VERTEX;
	v_local_normal = NORMAL;
}

void fragment() {
	float frost = 1.0 - vt_reveal_mask(v_local.y, clarity, reveal_bottom, reveal_top, reveal_feather);
	vec3 local_normal = normalize(v_local_normal);
	float y_pc = BOX_HEIGHT_PC - v_local.y * PC_PER_UNIT;
	float h = v_local.z * PC_PER_UNIT + BOX_MID_H;
	float line_mark = COLOR.r;
	float pit_mark = COLOR.g;
	float edge_mark = COLOR.b;

	// 磨砂态刻线面的法线大半回到盒面法线，槽就看不出来了
	vec3 face_normal = normalize((VIEW_MATRIX * (MODEL_MATRIX * vec4(0.0, 0.0, 1.0, 0.0))).xyz);
	float flatten = max(line_mark, pit_mark) * frost * (1.0 - frost_true_normal);
	vec3 normal = normalize(mix(NORMAL, face_normal, flatten));

	float n_dot_v = clamp(dot(normal, VIEW), 0.0, 1.0);
	float view_depth = -VERTEX.z;
	vec2 uv = vt_refract_uv(SCREEN_UV, normal, refraction * (1.0 - frost));
	float gap = max(vt_linear_depth(depth_tex, uv, INV_PROJECTION_MATRIX) - view_depth, 0.0);
	float radius_world = frost * min(frost_radius_min + gap * frost_spread, frost_radius);
	float radius_uv = vt_world_to_screen_uv(radius_world, view_depth, PROJECTION_MATRIX);
	vec3 far_scene = vt_display_to_scene(far_color.rgb, anchor_in, anchor_out);
	vec3 behind = vt_frosted_sample_far(screen_tex, depth_tex, uv, radius_uv, view_depth,
			INV_PROJECTION_MATRIX, FRAGCOORD.xy + NOISE_FRAME_OFFSET * mod(floor(TIME * NOISE_FPS), NOISE_PERIOD),
			far_scene, vec2(far_start, far_end), frost * far_veil);
	vec3 behind_display = vt_scene_to_display(behind, anchor_in, anchor_out);

	// 大面：透射 + 散射，顶带暗一点
	float fresnel = vt_fresnel(n_dot_v, f0);
	vec3 color = behind_display * mix(clear_transmit, frost_transmit, frost) * (1.0 - fresnel) + mix(clear_scatter, frost_scatter, frost);
	float band = 1.0 - smoothstep(band_start, band_end, y_pc);
	color *= mix(vec3(1.0), mix(band_gain_clear, band_gain_frost, frost), band);

	// 刻线和窄深槽
	float wall = max(1.0 - smoothstep(line_down_full, line_down_none, local_normal.y), line_wall_min);
	color = mix(color, line_color.rgb, line_mark * (1.0 - frost) * wall * line_strength);
	color *= mix(1.0, line_frost_gain, line_mark * frost);
	color = mix(color, pit_clear.rgb, pit_mark * (1.0 - frost));
	float in_gap_a = smoothstep(pit_gap_a.x, pit_gap_a.x + pit_gap_soft, y_pc) * (1.0 - smoothstep(pit_gap_a.y - pit_gap_soft, pit_gap_a.y, y_pc));
	float in_gap_b = smoothstep(pit_gap_b.x, pit_gap_b.x + pit_gap_soft, y_pc) * (1.0 - smoothstep(pit_gap_b.y - pit_gap_soft, pit_gap_b.y, y_pc));
	color *= mix(vec3(1.0), pit_through, pit_mark * frost * (1.0 - in_gap_a) * (1.0 - in_gap_b));

	// 端面和顶面：透过去的光路长，直接读原片的显示值
	float top_face = smoothstep(TOP_FACE_NORMAL.x, TOP_FACE_NORMAL.y, abs(local_normal.y));
	color = mix(color, mix(top_clear.rgb, top_frost.rgb, frost), top_face * (1.0 - line_mark) * (1.0 - pit_mark));
	vec3 edge_frosted = mix(edge_frost.rgb, edge_frost_low.rgb, smoothstep(edge_low_y.x, edge_low_y.y, y_pc));
	vec3 edge = mix(edge_clear.rgb, edge_frosted, frost);
	edge *= mix(edge_back_gain, 1.0, step(seam_h, h));
	color = mix(color, edge, edge_mark);

	NORMAL = normal;
	ALBEDO = vec3(0.0);
	EMISSION = vt_display_to_scene(color, anchor_in, anchor_out);
	ROUGHNESS = mix(roughness_clear, roughness_frost, frost);
	SPECULAR = specular;
}
