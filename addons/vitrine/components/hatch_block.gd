class_name VtHatchBlock
extends Control
## 斜线方块（警示块、橙色斜纹）：一组 45° 的平行线，切在方块里。节点位置是左上角。颜色外部传入。

@export var box_size: Vector2 = Vector2(100.0, 100.0):
	set(value):
		box_size = value
		size = value
		queue_redraw()
@export var color: Color = VtTokens.COLOR_SIGNAL_ORANGE:
	set(value):
		color = value
		queue_redraw()
## 线的间距、线宽（沿水平方向量，px）
@export var spacing: float = 20.0:
	set(value):
		spacing = maxf(value, 1.0)
		queue_redraw()
@export var line_width: float = 10.0:
	set(value):
		line_width = value
		queue_redraw()
## 整块的底色，透明就不铺
@export var background: Color = Color(0.0, 0.0, 0.0, 0.0):
	set(value):
		background = value
		queue_redraw()


func _init() -> void:
	clip_contents = true


func _draw() -> void:
	if background.a > 0.0:
		draw_rect(Rect2(Vector2.ZERO, box_size), background)
	var x := -box_size.y
	while x < box_size.x:
		draw_colored_polygon(PackedVector2Array([
			Vector2(x + box_size.y, 0.0), Vector2(x + box_size.y + line_width, 0.0),
			Vector2(x + line_width, box_size.y), Vector2(x, box_size.y),
		]), color)
		x += spacing
