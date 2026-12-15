// 胶片收尾（canvas_item）：挂在显示 3D 画面的 TextureRect 上。
// 两种输入，由 hdr_grade 区分（舞台 VtStage 的 graded 开关设置，见 stage/stage.gd）：
//   - 开（默认，调色管线）：3D 视口开 use_hdr_2d、环境色调映射为线性，输入是未截断的线性 HDR 场景值（4.7 实测），
//     这里负责全部调色：白平衡 + 光晕底 → 暗角 → 保色相的高光压缩 → 饱和度 → 高光去饱和 → sRGB 编码。
//     舞台视口保持 SDR：本着色器输出的就是 sRGB 编码的显示值，平面层照常按 sRGB 叠加。
//   - 关（旧管线，只做 A/B）：3D 视口已经做完色调映射（AgX 等），输入是 sRGB 编码的显示值；
//     这里只加径向色散（只在画面边缘）、暗角、12Hz 颗粒。
// 色散、暗角、颗粒两种模式都有。
// tone_bypass（只在 hdr_grade 开时生效，给全是烘好的光的镜头用，baked_light）：3D 视口里已经是显示线性值，这里不做曲线，只编码。
// zoom_blur（转场用，默认 0 不做）：朝画面中心的径向运动模糊，推镜头转场时用。
// MSAA 是在 3D 视口里解析的，这样边缘按显示线性值混，和离线渲染一致；在场景值里解析的话，挨着很亮的面的边缘会被曲线抬成一圈亮边。
shader_type canvas_item;

// 输入是线性 HDR 场景值，由本着色器做色调映射
uniform bool hdr_grade = true;
// 输入已经是显示线性值，不做色调映射
uniform bool tone_bypass = false;

group_uniforms chromatic_aberration;
// 画面角落处 R/B 通道的最大错位（像素，按 1920 宽计）
uniform float aberration_px : hint_range(0.0, 8.0) = 1.2;
// 从中心到角落的归一化半径，超过这个值才开始色散
uniform float aberration_start : hint_range(0.0, 1.0) = 0.55;

group_uniforms zoom_blur_group;
// 径向模糊的长度（UV，取样点从原位朝 zoom_blur_center 走这么多）。0 不做
uniform float zoom_blur : hint_range(0.0, 1.0) = 0.0;
uniform vec2 zoom_blur_center = vec2(0.5, 0.5);

group_uniforms directional_blur_group;
// 定向运动模糊（可选，默认 0 不做）：沿这个方向糊（UV 长度）。阵列整体上下动的时候用
uniform vec2 directional_blur = vec2(0.0, 0.0);
// 清晰带：屏幕 y（UV）的中心、半宽。带子以内只糊 directional_blur_center_amount 这个比例，越出带子越糊，到 1 的比例要多走半屏
uniform vec2 directional_blur_band = vec2(0.5, 0.0);
uniform float directional_blur_center_amount = 1.0;
// 只糊屏幕 x（UV）大于这个值的部分（默认 0 全糊）：画面一侧的东西飞走、另一侧不动的时候用
uniform float directional_blur_x_start = 0.0;

group_uniforms glitch;
// RGB 故障（可选，全是 0 时不做）：按行错位、三通道错开、横向拖影、洗色、扫描线、噪点、两边的竖条，参数说明在 vt_glitch.gdshaderinc。平面层要跟着走时包进 VtGlitchGroup
#include "res://addons/vitrine/shaders/include/vt_glitch.gdshaderinc"
group_uniforms;

group_uniforms vignette;
uniform float vignette_strength : hint_range(0.0, 1.0) = 0.12;
uniform float vignette_start : hint_range(0.0, 1.5) = 0.6;
uniform float vignette_end : hint_range(0.0, 2.0) = 1.15;
uniform vec4 vignette_color : source_color = vec4(0.33, 0.27, 0.22, 1.0);

group_uniforms grain;
uniform float grain_strength : hint_range(0.0, 0.2) = 0.018;
// 颗粒刷新率：12Hz 接近胶片放映的颗粒跳动感
uniform float grain_fps = 12.0;

group_uniforms grade;
// 以下只在 hdr_grade 开时生效，数值都是线性光。
// 白平衡增益，乘在场景值上
uniform vec3 white_balance = vec3(1.0, 1.0, 1.0);
// 光晕底（场景线性值，加在白平衡之后）：像镜头的眩光底，把最暗处抬成暖色而不是黑
uniform vec3 flare = vec3(0.0, 0.0, 0.0);
// 曲线锚点：场景值 anchor_in（RGB 最大分量）映射到显示线性值 anchor_out。
// 用背景校准：anchor_in 取背景的场景值，anchor_out 取目标背景色的线性值
uniform float anchor_in = 2.0;
uniform float anchor_out : hint_range(0.05, 0.99) = 0.83;
// 反差指数：1 是 Reinhard 形状，<1 压低反差、抬起暗部
uniform float contrast : hint_range(0.3, 2.0) = 1.0;
// 饱和度（线性空间，相对亮度）
uniform float saturation : hint_range(0.0, 2.0) = 1.0;
// 高光去饱和：显示值超过起点后逐渐混向白，让很亮的暖色（金色光带的芯）发白而不是停在纯色
uniform float highlight_desat_start : hint_range(0.0, 1.0) = 0.85;
uniform float highlight_desat : hint_range(0.0, 1.0) = 0.6;
group_uniforms;

// 色散按 1920 宽的像素定义，换成 UV 用这个参考宽度
const float REFERENCE_WIDTH = 1920.0;
// Rec.709 亮度系数
const vec3 LUMA = vec3(0.2126, 0.7152, 0.0722);
// 防止除零
const float EPSILON = 1e-6;
// 径向模糊的取样数
const int ZOOM_BLUR_SAMPLES = 24;
// directional_blur_x_start 的过渡宽度（UV）
const float DIRECTIONAL_X_SOFT = 0.02;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

vec3 srgb_to_linear(vec3 c) {
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c));
}

vec3 linear_to_srgb(vec3 c) {
	c = clamp(c, 0.0, 1.0);
	return mix(c * 12.92, 1.055 * pow(c, vec3(1.0 / 2.4)) - 0.055, step(vec3(0.0031308), c));
}

// Naka–Rushton 曲线 y = x^c / (x^c + k)：平滑趋近 1，没有硬截断；k 由锚点解出
float tone_curve(float x) {
	float xc = pow(max(x, 0.0), contrast);
	float k = pow(anchor_in, contrast) * (1.0 - anchor_out) / anchor_out;
	return xc / (xc + k);
}

// 保色相的色调映射：只压 RGB 最大分量，三个通道按同一比例缩放，暖色高光不会被压成中性白
vec3 grade(vec3 rgb) {
	rgb = max(rgb * white_balance + flare, vec3(0.0));
	float peak = max(max(rgb.r, rgb.g), rgb.b);
	float mapped = tone_curve(peak);
	vec3 graded = rgb * (mapped / max(peak, EPSILON));
	graded = max(mix(vec3(dot(graded, LUMA)), graded, saturation), vec3(0.0));
	float to_white = smoothstep(highlight_desat_start, 1.0, mapped) * highlight_desat;
	return mix(graded, vec3(mapped), to_white);
}

void fragment() {
	vec2 size = vec2(textureSize(TEXTURE, 0));
	float aspect = size.x / size.y;
	vec2 centered = UV - 0.5;
	// 归一化半径：画面角落 = 1
	float r = length(centered * vec2(aspect, 1.0)) / length(vec2(aspect, 1.0) * 0.5);

	float ca = smoothstep(aberration_start, 1.0, r) * aberration_px / REFERENCE_WIDTH;
	vec2 shift = normalize(centered + 1e-6) * ca;
	vec3 color;
	color.r = texture(TEXTURE, UV + shift).r;
	color.g = texture(TEXTURE, UV).g;
	color.b = texture(TEXTURE, UV - shift).b;
	if (zoom_blur > 0.0) {
		vec2 to_center = (zoom_blur_center - UV) * zoom_blur;
		for (int i = 1; i < ZOOM_BLUR_SAMPLES; i++) {
			color += texture(TEXTURE, UV + to_center * float(i) / float(ZOOM_BLUR_SAMPLES)).rgb;
		}
		color /= float(ZOOM_BLUR_SAMPLES);
	}

	if (directional_blur != vec2(0.0)) {
		float off_band = clamp(max(abs(UV.y - directional_blur_band.x) - directional_blur_band.y, 0.0) * 2.0, 0.0, 1.0);
		vec2 reach = directional_blur * mix(directional_blur_center_amount, 1.0, off_band);
		reach *= smoothstep(directional_blur_x_start - DIRECTIONAL_X_SOFT, directional_blur_x_start, UV.x);
		vec3 summed = vec3(0.0);
		for (int i = 0; i < ZOOM_BLUR_SAMPLES; i++) {
			summed += texture(TEXTURE, UV + reach * (float(i) / float(ZOOM_BLUR_SAMPLES - 1) - 0.5)).rgb;
		}
		color = summed / float(ZOOM_BLUR_SAMPLES);
	}

	bool glitching = glitch_slice_px > 0.0 || glitch_split_px > 0.0 || glitch_smear_px > 0.0 || glitch_wash.a > 0.0 || glitch_scanline > 0.0 || glitch_noise > 0.0 || glitch_side > 0.0;
	if (glitching && (glitch_slice_px > 0.0 || glitch_split_px > 0.0 || glitch_smear_px > 0.0)) {
		vec2 glitch_uv = UV + vec2(vt_glitch_row_shift(UV), 0.0);
		// 3D 这边错开、糊得比平面层的字重（图形的边要读成一圈色）
		float split_uv = glitch_split_px * VT_GLITCH_FILM_SPLIT / VT_GLITCH_WIDTH;
		float smear_uv = glitch_smear_px / VT_GLITCH_WIDTH;
		vec3 summed = vec3(0.0);
		for (int i = 0; i < VT_GLITCH_TAPS; i++) {
			float along = smear_uv * (float(i) / float(VT_GLITCH_TAPS - 1) - 0.5);
			vec2 step_uv = vec2(along, along * VT_GLITCH_FILM_SOFT);
			summed.r += texture(TEXTURE, glitch_uv + step_uv + vec2(split_uv, 0.0)).r;
			summed.g += texture(TEXTURE, glitch_uv + step_uv).g;
			summed.b += texture(TEXTURE, glitch_uv + step_uv - vec2(split_uv, 0.0)).b;
		}
		color = summed / float(VT_GLITCH_TAPS);
	}

	float v = smoothstep(vignette_start, vignette_end, r) * vignette_strength;
	if (hdr_grade) {
		// 暗角在线性光里乘，像镜头的边缘失光；之后再做色调映射和编码
		color *= mix(vec3(1.0), srgb_to_linear(vignette_color.rgb), v);
		color = linear_to_srgb(tone_bypass ? color : grade(color));
	} else {
		color = mix(color, color * vignette_color.rgb, v);
	}

	if (glitching) {
		color = vt_glitch_finish(color, UV, FRAGCOORD.xy);
	}

	float frame = floor(TIME * grain_fps);
	float n = hash12(FRAGCOORD.xy + frame * vec2(17.0, 59.0)) - 0.5;
	color += n * grain_strength;

	COLOR = vec4(color, 1.0);
}
