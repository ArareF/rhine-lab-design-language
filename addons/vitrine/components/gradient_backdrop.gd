class_name VtGradientBackdrop
extends Control
## 平面的底色：铺满 size，按一张颜色网格插值（低频的渐变，几乎看不出来，但比一块纯色像相纸）。颜色外部传入。

## 从上到下的行，每行从左到右。空的时候用 VtTokens.COLOR_BACKDROP
var grid: Array[PackedColorArray] = []:
	set(value):
		grid = value
		queue_redraw()


func _draw() -> void:
	if grid.size() < 2:
		draw_rect(Rect2(Vector2.ZERO, size), VtTokens.COLOR_BACKDROP)
		return
	var cols := grid[0].size()
	var cell := size / Vector2(cols - 1.0, grid.size() - 1.0)
	for row in grid.size() - 1:
		for col in cols - 1:
			var corner := Vector2(col, row) * cell
			draw_polygon(
				PackedVector2Array([corner, corner + Vector2(cell.x, 0.0), corner + cell, corner + Vector2(0.0, cell.y)]),
				PackedColorArray([grid[row][col], grid[row][col + 1], grid[row + 1][col + 1], grid[row + 1][col]]))
