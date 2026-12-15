// 接影面：只显示落在它上面的影子，把身后的画面按阴影压暗（乘法混合）。
// 受光处乘 1，身后的画面逐像素不变；阴影处乘灯的 ATTENUATION（含灯的 shadow_opacity），影子多深由灯的 shadow_opacity 定。
// 用法：放在被摄物身后，单独一个渲染层；给一盏开阴影的平行光，light_cull_mask 只选这一层、
// shadow_caster_mask 只选要投影的东西；别的灯不要照它（每盏照到它的灯的受光都会乘进来）。
//
// 没用内置的 shadow_to_opacity：Godot 4.7 实测它的 alpha 被「环境光 × 反照率」封顶（反照率为黑时恒为 0），
// 这个场景的环境光很暗，影子最多只能压暗十来级，到不了原片的深度（docs/lab-notes/F8-molecule-studio.md）。
shader_type spatial;
render_mode blend_mul, depth_draw_never, cull_disabled, ambient_light_disabled, specular_disabled, fog_disabled;

void fragment() {
	ALBEDO = vec3(1.0);
}

void light() {
	DIFFUSE_LIGHT += vec3(ATTENUATION);
}
