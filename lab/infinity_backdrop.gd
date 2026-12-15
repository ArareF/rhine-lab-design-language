extends VtGradientBackdrop
## 无限环阶段的底色（218s 量的）：中间略亮，四角偏粉，低频。比 VtTokens.COLOR_BACKDROP 白，这一段专用。

const ROWS: Array = [
	[Color8(237, 232, 229), Color8(238, 236, 232), Color8(237, 232, 229)],
	[Color8(238, 233, 230), Color8(240, 238, 234), Color8(238, 233, 230)],
	[Color8(237, 232, 229), Color8(238, 236, 232), Color8(237, 232, 229)],
]


func _ready() -> void:
	var rows: Array[PackedColorArray] = []
	for row: Array in ROWS:
		rows.append(PackedColorArray(row))
	grid = rows
