// 透光的磨砂白玉板（真受光）：一串薄板排成带子时用，实例顺序从后往前画（VtCardRibbon 排）。镜头开 film_finish 的 tone_bypass，3D 里就是显示线性值。
// 光是场景里的灯（light() 里算），环境光是 Environment 的环境色，亮度只改灯，不在这里乘增益。
// 散射模型（路径、衰减、前向散射）在 vt_resin_scatter 里，和 card_resin 共用。这里定的是这串板的层数：
//   这串板是叠着的，光还要穿过前后的邻居：层数 = 朝灯走到板边的距离 × |L·法线| ÷ 板距，每层乘一次 layer_tint。
//   所以靠近板边的光走得短，又白又亮；堆的深处穿过的层数多，发暖发暗（「有光处白、深处暖」就是这个）。正看薄、侧看厚，边自然实。
// 没有真折射，身后的东西不会被磨砂糊掉，虚的那部分靠景深。
shader_type spatial;
render_mode blend_mix, cull_back, depth_draw_always, shadows_disabled, specular_schlick_ggx;

#include "res://addons/vitrine/shaders/include/vt_resin_scatter.gdshaderinc"

group_uniforms body;
// 反照率（散射的颜色）
uniform vec4 albedo_color : source_color = vec4(1.0, 0.985, 0.955, 1.0);
// 消光密度（每世界单位）：决定正看时透多少
uniform float density = 22.0;
// 板自身里灯光的衰减密度（比消光小：大部分是散射，不是吸收）
uniform float light_density = 2.0;
// 板的半尺寸、板距，VtCardRibbon 写
uniform vec3 plate_half = vec3(0.5, 0.335, 0.025);
uniform float stack_pitch = 0.1;

group_uniforms layers;
// 光穿过一层邻居剩下的比例，每个通道不一样：蓝的走得最快，所以堆的深处发暖
uniform vec3 layer_tint = vec3(0.955, 0.925, 0.865);
// 层数的上限（再多也不会更暗了，身后总有多次散射的光）
uniform float max_layers = 26.0;
// 邻居只挡一部分（板和板之间有缝、有散射）：层数乘这个
uniform float layer_weight = 1.0;

group_uniforms ambient;
// 环境光从板边进来：到板边的距离除以这个长度，就是环境光穿过的层数
uniform float ambient_reach = 0.14;
// 环境光衰减到多低（有光泄进来，不会到 0）
uniform float ambient_floor = 0.3;

group_uniforms phase;
// 前向散射：视线迎着灯时更亮。0 各向同性，接近 1 瓣很窄
uniform float forward_g = 0.45;
uniform float forward_mix = 0.5;

group_uniforms surface;
uniform float roughness : hint_range(0.0, 1.0) = 0.42;
uniform float specular_strength = 0.6;

group_uniforms haze;
// 到相机的距离：近处淡开（贴脸的板化进白雾）、远处淡开（暖雾）。begin = end 时不做
uniform vec2 near_fade = vec2(0.0, 0.0);
uniform vec2 far_fade = vec2(0.0, 0.0);
// 整体变白（换成别的东西之前）：0 不变，1 全白、没有层次。灯算出来的部分压不白，所以直接往上加
uniform float whiten : hint_range(0.0, 1.0) = 0.0;
uniform float whiten_lift = 0.42;
// 整体透明度
uniform float opacity : hint_range(0.0, 1.0) = 1.0;

group_uniforms print;
// 板面的印刷（alpha 是有墨的地方），只印在 +z 面
uniform sampler2D face_print : source_color, hint_default_transparent, filter_linear_mipmap_anisotropic, repeat_disable;
uniform bool has_print = false;
uniform float print_strength = 0.55;
group_uniforms;

varying vec3 v_local;
varying vec3 v_local_normal;
varying mat3 v_to_local;
varying vec3 v_entry;
varying vec3 v_dir;
varying float v_path;

void vertex() {
	v_local = VERTEX;
	v_local_normal = NORMAL;
	// 实例变换是正交的，转置就是逆
	v_to_local = transpose(mat3(MODELVIEW_MATRIX));
}

void fragment() {
	vec3 to_camera = normalize(v_to_local * VIEW);
	v_dir = -to_camera;
	v_entry = clamp(v_local, -plate_half, plate_half);
	v_path = vt_resin_box_exit(v_entry, v_dir, plate_half);
	float alpha = 1.0 - exp(-density * v_path);

	// 环境光：到板边的距离决定穿过几层
	float depth_in = vt_resin_edge_depth(v_entry.xy, plate_half.xy, ambient_reach);
	AO = vt_resin_edge_ambient(depth_in, ambient_floor);
	AO_LIGHT_AFFECT = 0.0;
	vec3 color = albedo_color.rgb * vt_resin_layers(layer_tint, depth_in * layer_weight);
	ROUGHNESS = roughness;
	SPECULAR = 0.5;

	if (has_print && v_local_normal.z > 0.5) {
		vec2 print_uv = v_entry.xy / plate_half.xy * vec2(0.5, -0.5) + 0.5;
		vec4 ink = texture(face_print, print_uv);
		color = mix(color, ink.rgb, ink.a * print_strength);
		alpha = mix(alpha, 1.0, ink.a * print_strength);
	}

	float fade = 1.0;
	float view_distance = length(VERTEX);
	if (near_fade.y > near_fade.x) {
		fade *= smoothstep(near_fade.x, near_fade.y, view_distance);
	}
	if (far_fade.y > far_fade.x) {
		fade *= 1.0 - smoothstep(far_fade.x, far_fade.y, view_distance);
	}
	ALBEDO = mix(color, vec3(1.0), whiten);
	EMISSION = vec3(whiten * whiten_lift);
	ALPHA = alpha * fade * opacity;
}

void light() {
	vec3 toward_light = normalize(v_to_local * LIGHT);
	vec3 sum = vec3(0.0);
	for (int i = 0; i < VT_RESIN_LIGHT_SAMPLES; i++) {
		vec3 p = vt_resin_sample_point(v_entry, v_dir, v_path, i);
		// 朝灯走到板边的距离（只看 xy），期间穿过多少层邻居
		vec2 reach = (plate_half.xy - p.xy * sign(toward_light.xy)) / max(abs(toward_light.xy), vec2(VT_RESIN_EPSILON));
		float layers = min(reach.x, reach.y) * abs(toward_light.z) / max(stack_pitch, VT_RESIN_EPSILON);
		sum += vt_resin_self(p, toward_light, plate_half, light_density) * vt_resin_layers(layer_tint, min(layers * layer_weight, max_layers));
	}
	sum /= float(VT_RESIN_LIGHT_SAMPLES);
	float phase = vt_resin_phase(toward_light, v_dir, forward_g, forward_mix);
	DIFFUSE_LIGHT += sum * phase * LIGHT_COLOR * ATTENUATION / PI;

	// 表面高光（灯在表面这一侧才有）
	float ndl = max(dot(NORMAL, LIGHT), 0.0);
	if (ndl > 0.0 && specular_strength > 0.0) {
		vec3 half_vector = normalize(LIGHT + VIEW);
		float ndh = max(dot(NORMAL, half_vector), 0.0);
		float a = max(ROUGHNESS * ROUGHNESS, VT_RESIN_EPSILON);
		float d = ndh * ndh * (a * a - 1.0) + 1.0;
		float ndv = max(dot(NORMAL, VIEW), VT_RESIN_EPSILON);
		float fresnel = 0.04 + 0.96 * pow(1.0 - max(dot(VIEW, half_vector), 0.0), 5.0);
		SPECULAR_LIGHT += a * a / (PI * d * d) * fresnel * ndl / (4.0 * max(ndv * ndl, 0.1)) * LIGHT_COLOR * ATTENUATION * specular_strength;
	}
}
