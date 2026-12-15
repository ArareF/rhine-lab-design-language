class_name OpeningLogo
extends Control
## 开场的 Logo：一笔画的路径、加号减号、下面一行字母。图形数据只在本地（assets/local/opening/logo.json，make_logo.py 写的），文件没有时画一个占位圆环。节点位置是图形中心。
## head、tail、plus_scale、plus_turn、minus_half、letters_reveal 给时间表写。

const LOGO_FILE := "res://assets/local/opening/logo.json"
## 占位圆环的半径、线宽、点数
const PLACEHOLDER_RADIUS := 60.0
const PLACEHOLDER_WIDTH := 20.0
const PLACEHOLDER_POINTS := 64

var head: float = 1.0:
	set(value):
		head = value
		if _stroke != null:
			_stroke.head = value
var tail: float = 0.0:
	set(value):
		tail = value
		if _stroke != null:
			_stroke.tail = value
## 加号的大小（0–1）、转了几度
var plus_scale: float = 1.0:
	set(value):
		plus_scale = value
		queue_redraw()
var plus_turn: float = 0.0:
	set(value):
		plus_turn = value
		queue_redraw()
## 减号的半长（0 时按数据里的长度）。长出来之前是一个方点
var minus_half: float = 0.0:
	set(value):
		minus_half = value
		queue_redraw()
var minus_scale: float = 1.0:
	set(value):
		minus_scale = value
		queue_redraw()
## 笔画上的缺口（沿路径的进度，见 VtStrokeMark.gap_from / gap_to）
var gap_from: float = 0.0:
	set(value):
		gap_from = value
		if _stroke != null:
			_stroke.gap_from = value
var gap_to: float = 0.0:
	set(value):
		gap_to = value
		if _stroke != null:
			_stroke.gap_to = value
var letters_reveal: float = 1.0:
	set(value):
		letters_reveal = value
		if _letters != null:
			_letters.reveal = value

var _stroke: VtStrokeMark = null
var _letters: VtFlatText = null
var _plus: Dictionary = {}
var _minus: Dictionary = {}


func _ready() -> void:
	_stroke = VtStrokeMark.new()
	_letters = VtFlatText.new()
	_letters.style = VtTokens.STYLE_MARK_CAPTION
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(LOGO_FILE))
	if parsed is Dictionary:
		var data: Dictionary = parsed
		var points := PackedVector2Array()
		for point: Array in data["path"]:
			points.append(Vector2(point[0], point[1]))
		_stroke.path = points
		_stroke.width = data["width"]
		_plus = data["plus"]
		_minus = data["minus"]
		var letters: Dictionary = data["letters"]
		_letters.text = letters["text"]
		_letters.position = Vector2(letters["at"][0], letters["at"][1])
	else:
		push_warning("没有本地 Logo（%s），画占位圆环" % LOGO_FILE)
		var circle := PackedVector2Array()
		for i in PLACEHOLDER_POINTS + 1:
			circle.append(Vector2.from_angle(TAU * i / PLACEHOLDER_POINTS) * PLACEHOLDER_RADIUS)
		_stroke.path = circle
		_stroke.width = PLACEHOLDER_WIDTH
	add_child(_stroke)
	add_child(_letters)
	_stroke.head = head
	_stroke.tail = tail
	_stroke.gap_from = gap_from
	_stroke.gap_to = gap_to
	_letters.reveal = letters_reveal


func _draw() -> void:
	if _plus.is_empty():
		return
	var ink := VtTokens.COLOR_INK_DEEP
	var center := Vector2(_plus["center"][0], _plus["center"][1])
	var arm: float = _plus["arm"] * plus_scale
	var thick: float = _plus["thick"] * plus_scale
	if arm > 0.0:
		draw_set_transform(center, deg_to_rad(plus_turn))
		draw_rect(Rect2(-arm, -thick * 0.5, arm * 2.0, thick), ink)
		draw_rect(Rect2(-thick * 0.5, -arm, thick, arm * 2.0), ink)
		draw_set_transform(Vector2.ZERO)
	var minus_center := Vector2(_minus["center"][0], _minus["center"][1])
	var half: float = (minus_half if minus_half > 0.0 else float(_minus["half"])) * minus_scale
	var minus_thick: float = _minus["thick"] * minus_scale
	if half > 0.0:
		draw_rect(Rect2(minus_center.x - half, minus_center.y - minus_thick * 0.5, half * 2.0, minus_thick), ink)
