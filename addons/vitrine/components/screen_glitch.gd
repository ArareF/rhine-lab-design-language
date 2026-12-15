class_name VtScreenGlitch
extends ColorRect
## 全屏故障层：读它下面已经画好的画面（3D + 平面层）再画回去，切条错位、拖影、RGB 分离、扭曲、反相闪、收成一条横带。放在要受影响的元件之后，全是默认值时藏起来，不花钱。
## 所有参数只看时间，VtChoreography 每帧硬切就是原片的逐格故障。同一层有两个时用 add_to 建：前面带 BackBufferCopy，读到的才是最新的画面。

const GLITCH_SHADER := preload("res://addons/vitrine/shaders/screen_glitch.gdshader")
const PARAMETERS: Array[StringName] = [&"invert", &"gain", &"lift", &"flatten", &"slice_px", &"slice_seed", &"rgb_px", &"smear", &"warp", &"blocks", &"band"]

## 1 反相（底变白、白字变黑）
@export var invert: float = 0.0:
	set(value):
		invert = value
		_refresh()
## 反相之后乘，闪一下的灰度
@export var gain: float = 1.0:
	set(value):
		gain = value
		_refresh()
## 整屏抬亮
@export var lift: float = 0.0:
	set(value):
		lift = value
		_refresh()
## 1 时内容没了，整屏只剩 lift 的灰
@export var flatten: float = 0.0:
	set(value):
		flatten = value
		_refresh()
## 切条错位的最大位移（px）
@export var slice_px: float = 0.0:
	set(value):
		slice_px = value
		_refresh()
## 切条的种子：每格换一个数
@export var slice_seed: float = 0.0:
	set(value):
		slice_seed = value
		_refresh()
## RGB 分离（px）
@export var rgb_px: float = 0.0:
	set(value):
		rgb_px = value
		_refresh()
## 拖影（px，x 横着、y 竖着）
@export var smear: Vector2 = Vector2.ZERO:
	set(value):
		smear = value
		_refresh()
## 液化扭曲（px）
@export var warp: float = 0.0:
	set(value):
		warp = value
		_refresh()
## 亮块和扫描线的不透明度
@export var blocks: float = 0.0:
	set(value):
		blocks = value
		_refresh()
## 只留中间这么高的一条横带（占屏幕高的比例，1 是整屏）：屏幕收成一条线
@export var band: float = 1.0:
	set(value):
		band = value
		_refresh()


func _init() -> void:
	color = Color.WHITE
	size = VtTokens.STAGE_SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var recipe := ShaderMaterial.new()
	recipe.shader = GLITCH_SHADER
	material = recipe
	_refresh()


## 建一个放进 parent
static func add_to(parent: Node) -> VtScreenGlitch:
	var copy := BackBufferCopy.new()
	copy.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	parent.add_child(copy)
	var glitch := VtScreenGlitch.new()
	parent.add_child(glitch)
	return glitch


func _refresh() -> void:
	var recipe := material as ShaderMaterial
	if recipe == null:
		return
	for parameter in PARAMETERS:
		recipe.set_shader_parameter(parameter, get(parameter))
	visible = invert != 0.0 or gain != 1.0 or lift != 0.0 or flatten != 0.0 or slice_px != 0.0 or rgb_px != 0.0 or smear != Vector2.ZERO or warp != 0.0 or blocks != 0.0 or band != 1.0
