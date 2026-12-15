class_name VtHexField
extends Control
## 六边形细线底纹（底上若有若无的蜂窝）：铺满 size，平顶六边形，每个格子强弱随机，从一边往另一边渐隐。比底色略亮，颜色外部可换。

## 外接圆半径（px）
@export var cell: float = 60.0:
	set(value):
		cell = maxf(value, 4.0)
		queue_redraw()
@export var line_width: float = 2.0:
	set(value):
		line_width = value
		queue_redraw()
@export var color: Color = VtTokens.COLOR_GRID_LINE:
	set(value):
		color = value
		queue_redraw()
## 整体不透明度
@export_range(0.0, 1.0) var strength: float = 1.0:
	set(value):
		strength = value
		queue_redraw()
## 水平方向上不透明度从 0 到 1 的区间（占 size.x 的比例）
@export var fade_x: Vector2 = Vector2(0.0, 0.0):
	set(value):
		fade_x = value
		queue_redraw()
## 每个格子的强弱随机程度
@export_range(0.0, 1.0) var variation: float = 0.8:
	set(value):
		variation = value
		queue_redraw()

const SQRT3 := 1.7320508


func _draw() -> void:
	var column_step := cell * 1.5
	var row_step := cell * SQRT3
	var columns := ceili(size.x / column_step) + 2
	var rows := ceili(size.y / row_step) + 2
	for column in columns:
		for row in rows:
			var center := Vector2(column * column_step, row * row_step + (cell * SQRT3 * 0.5 if column % 2 == 1 else 0.0))
			var weight := _weight(column, row) * _fade(center.x)
			if weight <= 0.001:
				continue
			var tint := color
			tint.a *= weight * strength
			var points := PackedVector2Array()
			for corner in 7:
				var angle := TAU * corner / 6.0
				points.append(center + Vector2(cos(angle), sin(angle)) * cell)
			draw_polyline(points, tint, line_width, true)


func _weight(column: int, row: int) -> float:
	var hashed := fposmod(sin(column * 12.9898 + row * 78.233) * 43758.5453, 1.0)
	return lerpf(1.0, hashed, variation)


func _fade(x: float) -> float:
	if fade_x.y <= fade_x.x:
		return 1.0
	return smoothstep(fade_x.x * size.x, fade_x.y * size.x, x)
