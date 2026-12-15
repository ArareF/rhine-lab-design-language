class_name VtSweepLabel
extends Control
## 被黑条扫过的一行字：字画在 text_position（基线），bar_rect 是黑条全开时的范围，head、tail（0–1）决定现在盖到哪一段，盖住的那段字反白。文案外部传入。

@export var text: String = "":
	set(value):
		text = value
		_redraw_all()
@export var style: StringName = VtTokens.STYLE_CONSOLE:
	set(value):
		style = value
		_redraw_all()
## 字的基线左端（相对节点）
@export var text_position: Vector2 = Vector2.ZERO:
	set(value):
		text_position = value
		_redraw_all()
## 黑条全开时的范围（相对节点）
@export var bar_rect: Rect2 = Rect2():
	set(value):
		bar_rect = value
		_apply_bar()
@export var bar_color: Color = VtTokens.COLOR_INK_DEEP:
	set(value):
		bar_color = value
		_redraw_all()
@export var inverse_color: Color = VtTokens.COLOR_CAPTION:
	set(value):
		inverse_color = value
		_redraw_all()
## 线头的位置（0–1）
@export_range(0.0, 1.0) var head: float = 0.0:
	set(value):
		head = value
		_apply_bar()
## 线尾的位置（0–1）
@export_range(0.0, 1.0) var tail: float = 0.0:
	set(value):
		tail = value
		_apply_bar()

var _bar: Control = null


func _ready() -> void:
	_bar = Control.new()
	_bar.clip_contents = true
	_bar.draw.connect(_draw_bar)
	add_child(_bar)
	_apply_bar()


func _draw() -> void:
	draw_string(VtTokens.text_font(style), text_position, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, VtTokens.text_size(style), VtTokens.text_color(style))


func _draw_bar() -> void:
	_bar.draw_rect(Rect2(Vector2.ZERO, _bar.size), bar_color)
	_bar.draw_string(VtTokens.text_font(style), text_position - _bar.position, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, VtTokens.text_size(style), inverse_color)


func _apply_bar() -> void:
	if _bar == null:
		return
	_bar.position = bar_rect.position + Vector2(bar_rect.size.x * tail, 0.0)
	_bar.size = Vector2(bar_rect.size.x * maxf(head - tail, 0.0), bar_rect.size.y)
	_bar.queue_redraw()


func _redraw_all() -> void:
	queue_redraw()
	if _bar != null:
		_bar.queue_redraw()
