// 透明液体的贴片（L2 透明层）：一张贴图记下液体每一点的透过率、高光、厚度，贴片本身什么都不画，只决定背后怎么透过来（docs/lab-notes/R4-eco.md）。
//
// 贴图：R 透过率，G 高光（解码除以 highlight_code），B 厚度（剪影鼓起来的距离场）。可以给两张，按 key_mix 过渡，做慢慢变形。
// 光照模型，都在显示线性值里算，最后反算成「挡掉多少背景 + 加多少光」（和 vein_shell 同样的做法，所以白底上也压得住深色）：
//   折射：背后的画面按厚度的梯度偏移（只读屏幕纹理，不盖掉背后的东西）
//   吸收：比尔定律，每个通道的吸收系数不同，薄的地方几乎无色，厚的地方偏暖，所以不会发白
//   高光：直接加
// echo 是倒影：贴图上下翻过来、取模糊的 mip、只留吸收，往下淡出。揭开的时候前沿发白（heat）。
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

#include "res://addons/vitrine/shaders/include/vt_display_decode.gdshaderinc"

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform sampler2D key_a : filter_linear_mipmap, repeat_disable;
uniform sampler2D key_b : filter_linear_mipmap, repeat_disable;
uniform float key_mix : hint_range(0.0, 1.0) = 0.0;
// 贴图 G 通道的编码倍数
uniform float highlight_code = 3.0;

// 屏幕纹理只有不透明的东西（后面的板）。贴片背后还有玻璃板和膜，它们把背后抬亮了这么多（场景值的倍数），不算进去吸收就不够深
uniform float behind_gain = 1.6;

group_uniforms refraction;
// 屏幕 UV 的偏移：厚度梯度（轮廓鼓起来）、透过率梯度（里面的皱褶）
uniform float refract_body = 0.05;
uniform float refract_detail = 0.03;
// 算梯度的步长（贴图 UV）
uniform float gradient_step = 0.004;

group_uniforms liquid;
// 每个通道的吸收系数（1 是和亮度一样）：蓝吸收得多，所以偏暖
uniform vec3 absorb = vec3(0.735, 1.051, 1.252);
uniform float absorb_gain = 1.0;
uniform float highlight_gain = 1.4;

group_uniforms echo;
uniform bool echo = false;
uniform float echo_lod = 2.8;
uniform float echo_gain = 1.5;
// 贴片 UV 的 y：从这里淡到这里
uniform vec2 echo_fade_v = vec2(0.14, 0.5);

group_uniforms state;
uniform float fade : hint_range(0.0, 1.0) = 1.0;
// 贴片 UV 的 y 大于这个值的不画（自上而下揭开）
uniform float clip_v = 2.0;
// 揭开的前沿发白：多宽（贴片 UV）、多白
uniform float heat_span = 0.12;
uniform float heat_amount = 0.0;
group_uniforms;

vec3 sample_key(vec2 uv, float lod) {
	return mix(textureLod(key_a, uv, lod).rgb, textureLod(key_b, uv, lod).rgb, key_mix);
}

// 显示线性值 ← 场景值（vt_display_to_scene 的反函数）
vec3 scene_to_display(vec3 scene) {
	float peak = max(max(scene.r, scene.g), scene.b);
	if (peak <= 0.0) {
		return vec3(0.0);
	}
	float k = VT_ANCHOR_IN * (1.0 - VT_ANCHOR_OUT) / VT_ANCHOR_OUT;
	return scene * (1.0 / (peak + k));
}

void fragment() {
	vec2 uv = UV;
	if (echo) {
		uv.y = 1.0 - uv.y;
	}
	if (!echo && uv.y > clip_v) {
		discard;
	}
	vec3 data = sample_key(uv, echo ? echo_lod : 0.0);
	float transmit = data.r;
	float highlight = echo ? 0.0 : data.g / highlight_code;
	float thick = data.b;
	if (transmit >= 0.999 && highlight <= 0.0 && thick <= 0.0) {
		discard;
	}

	vec3 behind_scene = texture(screen_tex, SCREEN_UV).rgb * behind_gain;
	vec3 base = scene_to_display(behind_scene);
	vec3 shown = base;

	if (echo) {
		float keep = 1.0 - smoothstep(echo_fade_v.x, echo_fade_v.y, UV.y);
		shown = base * pow(vec3(transmit), absorb * echo_gain * keep);
	} else {
		// 梯度取低一级 mip，压缩噪声不进折射
		vec2 step_x = vec2(gradient_step, 0.0);
		vec2 step_y = vec2(0.0, gradient_step);
		vec3 dx = sample_key(uv + step_x, 1.0) - sample_key(uv - step_x, 1.0);
		vec3 dy = sample_key(uv + step_y, 1.0) - sample_key(uv - step_y, 1.0);
		vec2 bend = vec2(dx.b, dy.b) * refract_body + vec2(dx.r, dy.r) * refract_detail;
		vec2 bent_uv = clamp(SCREEN_UV - bend, vec2(0.0), vec2(1.0));
		vec3 through = scene_to_display(texture(screen_tex, bent_uv).rgb * behind_gain);
		// 透过去的是偏移后的背后，乘上吸收，加高光
		shown = through * pow(vec3(transmit), absorb * absorb_gain) + vec3(highlight * highlight_gain);
		if (heat_amount > 0.0) {
			float heat = smoothstep(clip_v - heat_span, clip_v, uv.y) * heat_amount;
			// 只有真有水的地方发白（透过率、高光），厚度是补过洞的剪影，不能算
			float presence = clamp((1.0 - transmit) * 6.0 + highlight * 8.0, 0.0, 1.0);
			shown = mix(shown, vec3(1.0), heat * presence);
		}
	}
	shown = mix(base, shown, fade);

	// 显示值 → 「挡掉多少背景 + 加多少光」：比背景暗的只挡，比背景亮的只加
	vec3 target_scene = vt_display_to_scene(clamp(shown, vec3(0.0), vec3(1.0)));
	vec3 ratio = target_scene / max(behind_scene, vec3(0.001));
	float block = clamp(1.0 - min(min(ratio.r, ratio.g), ratio.b), 0.0, 1.0);
	ALBEDO = max(target_scene - behind_scene * (1.0 - block), vec3(0.0));
	ALPHA = block;
}
