class_name VtGridField
extends Node2D
## 背景上的网格和十字星：等距的亮线，几个十字星。节点位置是网格的原点（线会穿过它），向四周画够 extent，所以可以跟着镜头缩放、旋转。

## 网格周期、线宽（px）
@export var pitch: float = 90.7:
	set(value):
		pitch = value
		queue_redraw()
@export var line_width: float = 2.0:
	set(value):
		line_width = value
		queue_redraw()
## 向四周画多远（px）
@export var extent: Vector2 = Vector2(2600.0, 1600.0):
	set(value):
		extent = value
		queue_redraw()
@export var line_color: Color = VtTokens.COLOR_GRID_LINE:
	set(value):
		line_color = value
		queue_redraw()
## 十字星：每项 Vector3(x, y, 臂长)，相对节点。线细、往两头淡
var crosses: Array[Vector3] = []:
	set(value):
		crosses = value
		queue_redraw()
## 十字星中心的颜色（可选，默认 CROSS_COLOR），往两头淡到透明
@export var cross_color: Color = CROSS_COLOR:
	set(value):
		cross_color = value
		queue_redraw()

## 十字星的线宽，中心默认的颜色
const CROSS_WIDTH := 2.0
const CROSS_COLOR := Color(1.0, 1.0, 1.0, 0.75)


func _draw() -> void:
	var from := -ceilf(extent.x / pitch)
	var to := ceilf(extent.x / pitch)
	for i in range(int(from), int(to) + 1):
		draw_rect(Rect2(i * pitch - line_width * 0.5, -extent.y, line_width, extent.y * 2.0), line_color)
	var rows := ceilf(extent.y / pitch)
	for i in range(int(-rows), int(rows) + 1):
		draw_rect(Rect2(-extent.x, i * pitch - line_width * 0.5, extent.x * 2.0, line_width), line_color)
	for cross in crosses:
		_draw_arm(Vector2(cross.x, cross.y), Vector2(cross.z, 0.0))
		_draw_arm(Vector2(cross.x, cross.y), Vector2(0.0, cross.z))


func _draw_arm(center: Vector2, arm: Vector2) -> void:
	var clear := Color(cross_color, 0.0)
	var side := Vector2(arm.y, arm.x).normalized() * CROSS_WIDTH * 0.5
	var points := PackedVector2Array([center - arm - side, center - arm + side, center + side, center - side])
	draw_polygon(points, PackedColorArray([clear, clear, cross_color, cross_color]))
	points = PackedVector2Array([center + arm - side, center + arm + side, center + side, center - side])
	draw_polygon(points, PackedColorArray([clear, clear, cross_color, cross_color]))
