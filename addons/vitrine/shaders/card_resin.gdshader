// 透光磨砂树脂卡片（真受光）：VtCardChain 的卡，中空的盒子，四周一圈实边，中间薄。
// 散射模型（路径、衰减、前向散射）在 vt_resin_scatter 里，和 resin_plate 共用。这里定的是卡片自己的三件事：
//   中空：走路径时靠近边的密度高、中间低（解析距离，不加几何），边实、大面透一点。
//   层数：和 resin_plate 一样按朝灯走到板边的距离算，所以朝灯的边又白又亮，往里变暖变暗。但链上的卡只部分重叠，身后的卡越少，光能穿过的层越少，所以层数有上限，看这张身后有几张（VtCardChain 写 stack_behind）：链尾淡，链头暗。
//   导光：实边里的光沿边走，穿过邻居时衰减得少，所以四条边都又白又亮。
// 光是场景里的灯（light() 里算）。环境光也算在 light() 里，卡片不读 Environment：department_act 的环境光属于面板，不能动，两幕要读同一个值。
// 算出来的是显示线性值。scene_referred 打开（镜头走调色管线）时换算成场景值，经 film_finish 还原，所以两幕灯的数值一样。
shader_type spatial;
render_mode blend_mix, cull_back, depth_draw_never, shadows_disabled, fog_disabled, ambient_light_disabled, specular_disabled;

#include "res://addons/vitrine/shaders/include/vt_display_decode.gdshaderinc"
#include "res://addons/vitrine/shaders/include/vt_resin_scatter.gdshaderinc"

// 虚焦（可选，每张卡一个值，0 不虚）：四边变软、印刷变糊。值是软边占卡片的比例
instance uniform float defocus = 0.0;
// 这张身后有几张卡（传送带上是小数，跟着卡片走）。VtCardChain 写
instance uniform float stack_behind = 0.0;

// VtCardChain 写：盒子半尺寸（局部，卡片宽 = 1）；镜头走不走调色管线；链的父节点把深度压扁了多少（深度缩放 ÷ 横向缩放），灯的方向要还原回去
uniform vec3 plate_half = vec3(0.5, 0.42, 0.03);
uniform bool scene_referred = false;
uniform float depth_squash = 1.0;
// 走调色管线时透射比乘多少：混合发生在场景值上，亮的东西（白边、白墨）场景值比显示值大得多，透过来会放大。按显示值里混合的结果折算回来
uniform float scene_transmit = 0.2;

group_uniforms body;
// 反照率（散射的颜色）
uniform vec4 albedo_color : source_color = vec4(0.985, 1.0, 0.975, 1.0);
// 消光密度（局部单位）：大面、实边
uniform float density_face = 60.0;
uniform float density_frame = 200.0;
// 实边宽度（局部单位）、过渡占实边宽度的比例
uniform float frame_width = 0.035;
uniform float frame_soft = 0.7;
// 板自身里灯光的衰减密度（比消光小：大部分是散射，不是吸收）
uniform float light_density = 2.0;
// 侧面接不到直射光时剩多少；在卡片平面里，侧面朝向和灯的方向夹角余弦到多少算完全接到
uniform float side_shade = 0.3;
uniform float side_light_span = 0.25;
// 实边里的导光：穿过邻居的层数少算多少（0 不导光，1 实边完全不被邻居挡）
uniform float frame_guide = 0.8;

group_uniforms layers;
// 光穿过一层邻居剩下的比例，蓝的走得最快
uniform vec3 layer_tint = vec3(0.9, 0.88, 0.862);
uniform float layer_weight = 1.0;
// 层数 = 朝灯走到板边的距离 × |L·法线| ÷ 这个距离（局部单位）
uniform float stack_pitch = 0.5;
// 层数上限：自己算几层，身后每有一张卡加几层，最多算几张
uniform float layers_self = 0.8;
uniform float layers_per_behind = 1.1;
uniform float behind_max = 4.2;

group_uniforms ambient;
// 环境光（显示线性值）。从板边进来：到板边的距离除以这个长度，就是环境光穿过的层数
uniform vec3 ambient_light = vec3(0.33, 0.318, 0.307);
uniform float ambient_reach = 0.02;
uniform float ambient_floor = 0.5;
// 环境光到板深处穿过几层
uniform float ambient_layers = 2.0;

group_uniforms phase;
uniform float forward_g = 0.45;
uniform float forward_mix = 0.5;

group_uniforms print;
// 正面的印刷，alpha 是有墨的地方。白墨盖在表面上，不走板里的路径，不被邻居挡
uniform sampler2D face_print : source_color, hint_default_transparent, filter_linear_mipmap_anisotropic, repeat_disable;
uniform bool has_print = false;
group_uniforms;

// 不透明度沿视线取几个点
const int OPACITY_SAMPLES = 4;
// 法线的 z 分量在这个范围以下算侧面
const float SIDE_NORMAL_MIN = 0.3;
const float SIDE_NORMAL_MAX = 0.7;
// 虚焦到印刷 mip 层级的换算
const float DEFOCUS_TO_LOD = 40.0;

varying vec3 v_local;
varying vec3 v_local_normal;
varying mat3 v_to_local;
varying vec3 v_entry;
varying vec3 v_dir;
varying float v_path;
// 表面的颜色：反照率（有墨的地方是墨色）
varying vec3 v_color;
// 环境光到这里剩下多少、穿过那几层以后的颜色
varying float v_ambient;
varying vec3 v_ambient_tint;
// 这里有没有墨
varying float v_ink;

void vertex() {
	v_local = VERTEX;
	v_local_normal = NORMAL;
	// 卡片的基向量带缩放和切变，不是正交的，只能求逆
	v_to_local = inverse(mat3(MODELVIEW_MATRIX));
}

// 这一点在实边里的程度（0–1）
float frame_amount(vec2 p) {
	vec2 to_edge = plate_half.xy - abs(p);
	return 1.0 - smoothstep(frame_width * (1.0 - frame_soft), frame_width, min(to_edge.x, to_edge.y));
}

void fragment() {
	// 姿势是屏幕上量的，相机当正交看（VIEW 在正交相机下也随屏幕位置变，两幕会对不上）：视线就是视图空间的 +z
	vec3 to_camera = normalize(v_to_local * vec3(0.0, 0.0, 1.0));
	v_dir = -to_camera;
	v_entry = clamp(v_local, -plate_half, plate_half);
	v_path = vt_resin_box_exit(v_entry, v_dir, plate_half);

	// 光学厚度：沿路径把密度加起来
	float density_sum = 0.0;
	for (int i = 0; i < OPACITY_SAMPLES; i++) {
		vec2 p = v_entry.xy + v_dir.xy * v_path * (float(i) + 0.5) / float(OPACITY_SAMPLES);
		density_sum += mix(density_face, density_frame, frame_amount(p));
	}
	float alpha = 1.0 - exp(-density_sum / float(OPACITY_SAMPLES) * v_path);
	if (scene_referred) {
		alpha = 1.0 - (1.0 - alpha) * scene_transmit;
	}

	float depth_in = vt_resin_edge_depth(v_entry.xy, plate_half.xy, ambient_reach);
	v_ambient = vt_resin_edge_ambient(depth_in, ambient_floor);
	v_ambient_tint = vt_resin_layers(layer_tint, (1.0 - exp(-depth_in)) * ambient_layers);
	v_color = albedo_color.rgb;

	vec2 to_edge_uv = (plate_half.xy - abs(v_entry.xy)) / (plate_half.xy * 2.0);
	v_ink = 0.0;
	if (has_print && v_local_normal.z > 0.5) {
		vec2 print_uv = v_entry.xy / plate_half.xy * vec2(0.5, -0.5) + 0.5;
		vec4 ink = defocus > 0.0 ? textureLod(face_print, print_uv, defocus * DEFOCUS_TO_LOD) : texture(face_print, print_uv);
		v_ink = ink.a;
		v_color = mix(v_color, ink.rgb, ink.a);
		v_ambient = mix(v_ambient, 1.0, ink.a);
		v_ambient_tint = mix(v_ambient_tint, vec3(1.0), ink.a);
		alpha = mix(alpha, 1.0, ink.a);
	}
	if (defocus > 0.0) {
		alpha *= smoothstep(0.0, defocus, min(to_edge_uv.x, to_edge_uv.y));
	}
	// 颜色都在 light() 里算（要一起换算成场景值），这里是白的
	ALBEDO = vec3(1.0);
	ROUGHNESS = 1.0;
	ALPHA = alpha;
}

void light() {
	vec3 toward_light = normalize(v_to_local * (LIGHT * vec3(1.0, 1.0, depth_squash)));
	float layers_limit = layers_self + min(stack_behind, behind_max) * layers_per_behind;
	vec3 sum = vec3(0.0);
	for (int i = 0; i < VT_RESIN_LIGHT_SAMPLES; i++) {
		vec3 p = vt_resin_sample_point(v_entry, v_dir, v_path, i);
		// 朝灯走到板边的距离（只看 xy），期间穿过多少层，不超过身后有的
		vec2 reach = (plate_half.xy - p.xy * sign(toward_light.xy)) / max(abs(toward_light.xy), vec2(VT_RESIN_EPSILON));
		float layers = min(reach.x, reach.y) * abs(toward_light.z) / max(stack_pitch, VT_RESIN_EPSILON);
		layers = min(layers * layer_weight, layers_limit);
		layers *= 1.0 - frame_amount(p.xy) * frame_guide;
		sum += vt_resin_self(p, toward_light, plate_half, light_density) * vt_resin_layers(layer_tint, layers);
	}
	sum /= float(VT_RESIN_LIGHT_SAMPLES);
	// 侧面：背着灯或者跟灯擦边的那条接不到直射的光
	float side = 1.0 - smoothstep(SIDE_NORMAL_MIN, SIDE_NORMAL_MAX, abs(v_local_normal.z));
	float side_facing = dot(normalize(v_local_normal.xy), normalize(toward_light.xy));
	sum *= mix(1.0, mix(side_shade, 1.0, smoothstep(0.0, side_light_span, side_facing)), side);
	sum = mix(sum, vec3(1.0), v_ink);
	float phase = vt_resin_phase(toward_light, v_dir, forward_g, forward_mix);
	vec3 radiance = (ambient_light * v_ambient * v_ambient_tint + sum * phase * LIGHT_COLOR * ATTENUATION / PI) * v_color;
	DIFFUSE_LIGHT += scene_referred ? vt_display_to_scene(radiance) : radiance;
}
