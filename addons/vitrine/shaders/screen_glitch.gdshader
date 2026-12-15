// 全屏故障（VtScreenGlitch）：读屏幕，切条错位、拖影、RGB 分离、扭曲、反相、收成横带。只看 uniform，同样的参数同样的画面。
shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear;
uniform float invert = 0.0;
uniform float gain = 1.0;
uniform float lift = 0.0;
uniform float flatten = 0.0;
uniform float slice_px = 0.0;
uniform float slice_seed = 0.0;
uniform float rgb_px = 0.0;
uniform vec2 smear = vec2(0.0);
uniform float warp = 0.0;
uniform float blocks = 0.0;
uniform float band = 1.0;

const vec2 STAGE = vec2(1920.0, 1080.0);
const int SMEAR_TAPS = 24;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float soft_noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = smoothstep(vec2(0.0), vec2(1.0), p - cell);
	return mix(mix(hash(cell), hash(cell + vec2(1.0, 0.0)), f.x), mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0, 1.0)), f.x), f.y);
}

// 切条：粗条里套细条，只有一部分条错位
float slice_offset(float y) {
	float coarse = floor(y * 9.0 + hash(vec2(slice_seed, 1.0)) * 3.0);
	float fine = floor(y * 46.0);
	float on_coarse = step(0.45, hash(vec2(coarse, slice_seed)));
	float wide = hash(vec2(coarse, slice_seed + 3.0)) - 0.5;
	float thin = (hash(vec2(fine, slice_seed + 7.0)) - 0.5) * step(0.8, hash(vec2(fine, slice_seed + 9.0)));
	return (on_coarse * wide * 2.0 + thin) * slice_px;
}

vec3 sample_at(vec2 uv) {
	if (rgb_px == 0.0) {
		return texture(screen_texture, uv).rgb;
	}
	float pixel = rgb_px / STAGE.x;
	return vec3(texture(screen_texture, uv + vec2(pixel, 0.0)).r, texture(screen_texture, uv).g, texture(screen_texture, uv - vec2(pixel, 0.0)).b);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	if (warp != 0.0) {
		uv.x += sin(uv.y * 7.0 + slice_seed) * warp / STAGE.x;
		uv.y += sin(uv.x * 9.0 + slice_seed * 2.0) * warp * 0.5 / STAGE.y;
	}
	if (slice_px != 0.0) {
		uv.x += slice_offset(uv.y) / STAGE.x;
	}
	vec3 color = vec3(0.0);
	if (smear != vec2(0.0)) {
		for (int i = 0; i < SMEAR_TAPS; i++) {
			float at = float(i) / float(SMEAR_TAPS - 1) - 0.5;
			color += sample_at(uv + smear / STAGE * at);
		}
		color /= float(SMEAR_TAPS);
	} else {
		color = sample_at(uv);
	}
	if (blocks > 0.0) {
		// 一排微微起伏的细横线、几团横着拉长的软亮斑：只在黑底上看得到
		float wavy = uv.y + sin(uv.x * 6.0 + slice_seed) * 0.004;
		float line = smoothstep(0.93, 1.0, fract(wavy * 26.0));
		float blob = smoothstep(0.72, 0.95, soft_noise(uv * vec2(5.0, 9.0) + slice_seed * 3.1));
		color += blocks * (line * 0.8 + blob * 0.7);
	}
	color = mix(color, vec3(1.0) - color, invert) * gain;
	color = mix(color, vec3(0.0), flatten) + vec3(lift);
	if (band < 1.0) {
		color *= step(abs(SCREEN_UV.y - 0.5) * 2.0, band);
	}
	COLOR = vec4(color, 1.0);
}
