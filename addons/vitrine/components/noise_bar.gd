class_name VtNoiseBar
extends ColorRect
## 噪点条：一块灰色的雪花噪点，把后面的字盖掉一截，版面上的"信号坏了"。节点的 position、size 就是条的范围。

const NOISE_SHADER := preload("res://addons/vitrine/shaders/noise_bar.gdshader")

## 雪花换帧用的种子：每格换一个数，定格时不变
@export var seed_value: float = 0.0:
	set(value):
		seed_value = value
		_push(&"seed_value", seed_value)
@export var ink: Color = VtTokens.COLOR_NOISE_BAR:
	set(value):
		ink = value
		_push(&"ink", ink)


func _init() -> void:
	color = Color.WHITE
	var recipe := ShaderMaterial.new()
	recipe.shader = NOISE_SHADER
	material = recipe
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_push(&"ink", ink)


func _push(parameter: StringName, value: Variant) -> void:
	(material as ShaderMaterial).set_shader_parameter(parameter, value)
