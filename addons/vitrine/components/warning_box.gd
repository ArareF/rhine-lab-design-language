class_name VtWarningBox
extends Node2D
## 警告框：细描边框、两头各一块粗的实心端块，框里一行居中的字，框上方一个感叹号三角。节点位置是框的中心，文案、字样外面给。
## box_width 走动画就是框收拢，reveal 是字的逐字进度，icon_opacity 让三角单独闪。

@export var text: String = "":
	set(value):
		text = value
		queue_redraw()
@export var style: StringName = VtTokens.STYLE_DARK_WARNING:
	set(value):
		style = value
		queue_redraw()
## 框的外沿尺寸（默认值是 5:06 量的）
@export var box_width: float = 449.0:
	set(value):
		box_width = value
		queue_redraw()
@export var box_height: float = 60.0:
	set(value):
		box_height = value
		queue_redraw()
@export var color: Color = VtTokens.COLOR_DARK_ORANGE:
	set(value):
		color = value
		queue_redraw()
@export_range(0.0, 1.0) var reveal: float = 1.0:
	set(value):
		reveal = value
		queue_redraw()
@export_range(0.0, 1.0) var icon_opacity: float = 1.0:
	set(value):
		icon_opacity = value
		queue_redraw()

# 默认值是 5:06 量的
@export_group("版面")
## 端块宽、描边
@export var cap_width: float = 16.0:
	set(value):
		cap_width = value
		queue_redraw()
@export var outline_width: float = 1.5:
	set(value):
		outline_width = value
		queue_redraw()
## 字的基线相对框中心（字号的比例）
@export var baseline_ratio: float = 0.36:
	set(value):
		baseline_ratio = value
		queue_redraw()
## 三角：中心相对框中心的位置、尺寸、线宽
@export var icon_offset: Vector2 = Vector2(-8.0, -84.0):
	set(value):
		icon_offset = value
		queue_redraw()
@export var icon_size: Vector2 = Vector2(58.0, 48.0):
	set(value):
		icon_size = value
		queue_redraw()
@export var icon_line_width: float = 1.8:
	set(value):
		icon_line_width = value
		queue_redraw()

## 浮点误差：进度正好落在字的边界上时不多出一个字
const REVEAL_EPSILON := 0.0001


func _draw() -> void:
	var half := Vector2(box_width, box_height) * 0.5
	draw_rect(Rect2(-half, half * 2.0), color, false, outline_width)
	var cap := cap_width
	draw_rect(Rect2(-half.x, -half.y, cap, box_height), color)
	draw_rect(Rect2(half.x - cap, -half.y, cap, box_height), color)
	_draw_text()
	_draw_icon()


func _draw_text() -> void:
	var count := ceili(text.length() * reveal - REVEAL_EPSILON)
	if count <= 0:
		return
	var font := VtTokens.text_font(style)
	var font_size := VtTokens.text_size(style)
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x
	var baseline := font_size * baseline_ratio
	draw_string(font, Vector2(-width * 0.5, baseline), text.left(count), HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, VtTokens.text_color(style))


func _draw_icon() -> void:
	if icon_opacity <= 0.0:
		return
	var ink := Color(color, color.a * icon_opacity)
	var center := icon_offset
	var half_width := icon_size.x * 0.5
	var height := icon_size.y
	var corners := PackedVector2Array([center + Vector2(0.0, -height * 0.5), center + Vector2(half_width, height * 0.5), center + Vector2(-half_width, height * 0.5), center + Vector2(0.0, -height * 0.5)])
	draw_polyline(corners, ink, icon_line_width, true)
	# 感叹号：一条竖线，下面留一点空
	var mark_top := center + Vector2(0.0, -height * 0.2)
	draw_line(mark_top, mark_top + Vector2(0.0, height * 0.32), ink, icon_line_width, true)
