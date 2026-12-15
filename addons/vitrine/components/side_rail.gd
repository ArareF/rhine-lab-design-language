class_name VtSideRail
extends Control
## 左侧竖轨和黄绿指示块：一条贯穿的竖线，指示块骑在线上，指示块的位置可以动。节点位置是线的中心 x、线顶。

## 竖线长度（px）
@export var length: float = VtTokens.STAGE_SIZE.y:
	set(value):
		length = maxf(value, 0.0)
		queue_redraw()
## 指示块中心离线顶多远（px）
@export var indicator_y: float = 0.0:
	set(value):
		indicator_y = value
		queue_redraw()
## 指示块的不透明度，0 就是不显示
@export_range(0.0, 1.0) var indicator_opacity: float = 1.0:
	set(value):
		indicator_opacity = value
		queue_redraw()
## 竖线线宽（默认值是 1:38 量的，两列实色 + 两侧半透）
@export var line_width: float = 3.0:
	set(value):
		line_width = value
		queue_redraw()
## 指示块的尺寸
@export var indicator_size: Vector2 = Vector2(36.0, 23.0):
	set(value):
		indicator_size = value
		queue_redraw()
## 竖线、指示块的颜色（可选，默认亮底的灰线和黄绿块）
@export var line_color: Color = VtTokens.COLOR_RAIL:
	set(value):
		line_color = value
		queue_redraw()
@export var indicator_color: Color = VtTokens.COLOR_ACCENT:
	set(value):
		indicator_color = value
		queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(-line_width * 0.5, 0.0, line_width, length), line_color)
	var color := indicator_color
	color.a *= indicator_opacity
	var block := indicator_size
	draw_rect(Rect2(Vector2(-block.x * 0.5, indicator_y - block.y * 0.5), block), color)
