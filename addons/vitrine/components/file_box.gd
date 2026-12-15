class_name VtFileBox
extends Node2D
## 文件框：左边一条粗的实心竖条，右边一个细描边框，框往右打开。节点位置是竖条的左上角。框里的字由外面放（VtFlatText），和框分开，逐字才好写。
## bar_height 从 0 到 1 是竖条从中点往上下长出来，open 从 0 到 1 是框打开。

## 外沿尺寸、左边粗条的宽、描边（默认值是 4:17 量的）
@export var box_size: Vector2 = Vector2(416.0, 110.0):
	set(value):
		box_size = value
		queue_redraw()
@export var bar_width: float = 18.0:
	set(value):
		bar_width = value
		queue_redraw()
@export var outline_width: float = 1.5:
	set(value):
		outline_width = value
		queue_redraw()
@export var color: Color = VtTokens.COLOR_DARK_INK:
	set(value):
		color = value
		queue_redraw()
## 竖条的高度占比
@export_range(0.0, 1.0) var bar_height: float = 1.0:
	set(value):
		bar_height = value
		queue_redraw()
## 框打开的进度（可以略超过 1：框先开过头再收回来）
@export var open: float = 1.0:
	set(value):
		open = value
		queue_redraw()


func _draw() -> void:
	var tall := box_size.y * bar_height
	draw_rect(Rect2(0.0, (box_size.y - tall) * 0.5, bar_width, tall), color)
	if open > 0.0:
		var width := box_size.x * open
		draw_rect(Rect2(bar_width, 0.0, maxf(width - bar_width, 0.0), box_size.y), color, false, outline_width)
