class_name VtDefocusGroup
extends CanvasGroup
## 子节点作为一整块虚焦、偏色。blur 是模糊半径（px），tint、tint_amount 把黑的部分往一个颜色带（虚焦时墨色发青）。都是 0 时和没包一样。

const DEFOCUS_SHADER := preload("res://addons/vitrine/shaders/canvas_defocus.gdshader")

@export var blur: float = 0.0:
	set(value):
		blur = value
		_push(&"blur_px", blur)
## 定向运动模糊（px，可选）：沿这个向量拖一下。和 blur 同时给时只走这个
@export var streak: Vector2 = Vector2.ZERO:
	set(value):
		streak = value
		_push(&"streak_px", streak)
@export var tint: Color = Color.BLACK:
	set(value):
		tint = value
		_push(&"tint", tint)
@export_range(0.0, 1.0) var tint_amount: float = 0.0:
	set(value):
		tint_amount = value
		_push(&"tint_amount", tint_amount)


func _init() -> void:
	use_mipmaps = true
	fit_margin = 40.0
	clear_margin = 40.0
	var recipe := ShaderMaterial.new()
	recipe.shader = DEFOCUS_SHADER
	material = recipe


func _push(parameter: StringName, value: Variant) -> void:
	(material as ShaderMaterial).set_shader_parameter(parameter, value)
