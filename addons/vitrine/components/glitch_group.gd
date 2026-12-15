class_name VtGlitchGroup
extends CanvasGroup
## 子节点作为一整块跟着 RGB 故障走（平面层在 film_finish 之后，默认不进故障）。参数和 film_finish 的 glitch_* 同名，apply 一次给全。文字的范围算不进去，fit_margin 要给够。

const GLITCH_SHADER := preload("res://addons/vitrine/shaders/canvas_glitch.gdshader")
## 整屏都算进去（字可能被错位到很远）
const FULL_MARGIN := 2200.0

## 墨的颜色、没有墨的通道显示成多亮（可选，默认是亮底深墨，和着色器的默认值一样）。暗底白字时墨换白、paper 调到接近 0
@export var ink: Color = Color(0.02, 0.03, 0.02, 1.0):
	set(value):
		ink = value
		(material as ShaderMaterial).set_shader_parameter(&"ink", ink)
@export_range(0.0, 1.0) var paper: float = 0.93:
	set(value):
		paper = value
		(material as ShaderMaterial).set_shader_parameter(&"paper", paper)


func _init() -> void:
	fit_margin = FULL_MARGIN
	clear_margin = FULL_MARGIN
	var recipe := ShaderMaterial.new()
	recipe.shader = GLITCH_SHADER
	material = recipe


## 种子、行错位、三通道错开、拖影、竖向糊（px）
func apply(seed_value: float, slice_px: float, split_px: float, smear_px: float, soft_px: float = 0.0) -> void:
	var recipe := material as ShaderMaterial
	recipe.set_shader_parameter(&"glitch_seed", seed_value)
	recipe.set_shader_parameter(&"glitch_slice_px", slice_px)
	recipe.set_shader_parameter(&"glitch_split_px", split_px)
	recipe.set_shader_parameter(&"glitch_smear_px", smear_px)
	recipe.set_shader_parameter(&"soft_px", soft_px)
