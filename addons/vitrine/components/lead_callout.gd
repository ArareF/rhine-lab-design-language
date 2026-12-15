class_name VtLeadCallout
extends Node2D
## 引线标注：物体上的一个圆点，一条折线长出去变成标题下面的横线，配白色角标、黑条小标签、大标题、副文字。文案、位置外部传入。节点放在原点，坐标都是舞台像素。
## 时间表写 line_head、dot_opacity、bracket_open、chip_grow、chip_reveal、title_reveal、body_reveal，都是 0–1。

## 折线：圆点 → 拐点 → 横线的另一端
@export var anchor: Vector2 = Vector2.ZERO:
	set(value):
		anchor = value
		queue_redraw()
@export var elbow: Vector2 = Vector2.ZERO:
	set(value):
		elbow = value
		queue_redraw()
@export var line_end: Vector2 = Vector2.ZERO:
	set(value):
		line_end = value
		queue_redraw()
## 黑条的左上角，其余文字都相对它（「版面」一组属性）
@export var chip_at: Vector2 = Vector2.ZERO:
	set(value):
		chip_at = value
		queue_redraw()
@export var chip_text: String = "":
	set(value):
		chip_text = value
		queue_redraw()
## 标题，一行一个
@export var title_lines: PackedStringArray = PackedStringArray():
	set(value):
		title_lines = value
		queue_redraw()
## 副文字，一行一个
@export var body_lines: PackedStringArray = PackedStringArray():
	set(value):
		body_lines = value
		queue_redraw()

@export_range(0.0, 1.0) var line_head: float = 1.0:
	set(value):
		line_head = value
		queue_redraw()
@export_range(0.0, 1.0) var dot_opacity: float = 1.0:
	set(value):
		dot_opacity = value
		queue_redraw()
@export_range(0.0, 1.0) var bracket_open: float = 1.0:
	set(value):
		bracket_open = value
		queue_redraw()
@export_range(0.0, 1.0) var chip_grow: float = 1.0:
	set(value):
		chip_grow = value
		queue_redraw()
@export_range(0.0, 1.0) var chip_reveal: float = 1.0:
	set(value):
		chip_reveal = value
		queue_redraw()
@export_range(0.0, 1.0) var title_reveal: float = 1.0:
	set(value):
		title_reveal = value
		queue_redraw()
@export_range(0.0, 1.0) var body_reveal: float = 1.0:
	set(value):
		body_reveal = value
		queue_redraw()

## 颜色（都可选，默认是亮底的样子）：引线、圆点、角标、黑条的颜色；三段字的颜色覆盖，没设时跟各自的字样走。
## 暗色模式：线和圆点换白，角标换成比底亮一点的灰（两条边叠着画，要用不透明的颜色），黑条换白、条里的字换深色，标题和副文字换白
@export var line_color: Color = VtTokens.COLOR_CALLOUT_LINE:
	set(value):
		line_color = value
		queue_redraw()
@export var dot_color: Color = VtTokens.COLOR_INK_DEEP:
	set(value):
		dot_color = value
		queue_redraw()
@export var bracket_color: Color = VtTokens.COLOR_CALLOUT_BRACKET:
	set(value):
		bracket_color = value
		queue_redraw()
@export var chip_color: Color = VtTokens.COLOR_INK_DEEP:
	set(value):
		chip_color = value
		queue_redraw()
@export var chip_text_color_override: Color = VtTokens.COLOR_FROM_STYLE:
	set(value):
		chip_text_color_override = value
		queue_redraw()
@export var title_color_override: Color = VtTokens.COLOR_FROM_STYLE:
	set(value):
		title_color_override = value
		queue_redraw()
@export var body_color_override: Color = VtTokens.COLOR_FROM_STYLE:
	set(value):
		body_color_override = value
		queue_redraw()

# 默认值是 3:38 量的，位置都相对黑条左上角
@export_group("版面")
## 黑条的尺寸、字的基线和缩进
@export var chip_size: Vector2 = Vector2(153.0, 16.0):
	set(value):
		chip_size = value
		queue_redraw()
@export var chip_baseline: float = 12.5:
	set(value):
		chip_baseline = value
		queue_redraw()
@export var chip_inset: float = 8.0:
	set(value):
		chip_inset = value
		queue_redraw()
## 标题的基线、行距
@export var title_baseline: float = 47.0:
	set(value):
		title_baseline = value
		queue_redraw()
@export var title_line_height: float = 28.0:
	set(value):
		title_line_height = value
		queue_redraw()
## 副文字第一行的基线在横线下面多远、行距
@export var body_gap: float = 23.0:
	set(value):
		body_gap = value
		queue_redraw()
@export var body_line_height: float = 21.0:
	set(value):
		body_line_height = value
		queue_redraw()
## 白色角标：相对黑条左上角的位置、长边、粗细
@export var bracket_offset: Vector2 = Vector2(-21.0, -20.0):
	set(value):
		bracket_offset = value
		queue_redraw()
@export var bracket_arm: float = 35.0:
	set(value):
		bracket_arm = value
		queue_redraw()
@export var bracket_width: float = 11.0:
	set(value):
		bracket_width = value
		queue_redraw()
## 引线线宽、端点圆点半径
@export var line_width: float = 2.0:
	set(value):
		line_width = value
		queue_redraw()
@export var dot_radius: float = 5.0:
	set(value):
		dot_radius = value
		queue_redraw()


func _draw() -> void:
	_draw_line_part()
	if dot_opacity > 0.0:
		var dot := dot_color
		dot.a *= dot_opacity
		draw_circle(anchor, dot_radius, dot, true, -1.0, true)
	_draw_bracket()
	_draw_chip()
	_draw_title()
	_draw_body()


## 折线长到 line_head：按全长算，走完第一段再走第二段
func _draw_line_part() -> void:
	var first := anchor.distance_to(elbow)
	var second := elbow.distance_to(line_end)
	var reach := (first + second) * line_head
	if reach <= 0.0:
		return
	var points := PackedVector2Array([anchor])
	if reach <= first:
		points.append(anchor.lerp(elbow, reach / maxf(first, 0.001)))
	else:
		points.append(elbow)
		points.append(elbow.lerp(line_end, (reach - first) / maxf(second, 0.001)))
	draw_polyline(points, line_color, line_width, true)


func _draw_bracket() -> void:
	if bracket_open <= 0.0:
		return
	var corner := chip_at + bracket_offset
	var width := bracket_width
	var arm := maxf(bracket_arm * bracket_open, width)
	draw_rect(Rect2(corner, Vector2(arm, width)), bracket_color)
	draw_rect(Rect2(corner, Vector2(width, arm)), bracket_color)


func _draw_chip() -> void:
	if chip_grow <= 0.0:
		return
	var body := chip_size
	draw_rect(Rect2(chip_at, Vector2(body.x * chip_grow, body.y)), chip_color)
	var style := VtTokens.STYLE_CALLOUT_CHIP
	var shown := chip_text.left(ceili(chip_text.length() * chip_reveal))
	if not shown.is_empty():
		draw_string(VtTokens.text_font(style), chip_at + Vector2(chip_inset, chip_baseline), shown, HORIZONTAL_ALIGNMENT_LEFT, -1.0, VtTokens.text_size(style), VtTokens.text_color_or(style, chip_text_color_override))


## 逐字：几行共用一个进度，先打完上一行
func _draw_title() -> void:
	var at := chip_at + Vector2(0.0, title_baseline)
	_draw_lines(title_lines, title_reveal, VtTokens.STYLE_CALLOUT_TITLE, at, title_line_height, title_color_override)


func _draw_body() -> void:
	# 副文字在横线下面，横线的高度外部给（标题一行、两行都对）
	var at := Vector2(chip_at.x, line_end.y + body_gap)
	_draw_lines(body_lines, body_reveal, VtTokens.STYLE_CALLOUT_BODY, at, body_line_height, body_color_override)


func _draw_lines(lines: PackedStringArray, reveal: float, style: StringName, at: Vector2, step: float, color_override: Color) -> void:
	var total := 0
	for line in lines:
		total += line.length()
	var remaining := ceili(total * reveal)
	for row in lines.size():
		if remaining <= 0:
			return
		var shown := lines[row].left(remaining)
		remaining -= lines[row].length()
		draw_string(VtTokens.text_font(style), at + Vector2(0.0, step * row), shown, HORIZONTAL_ALIGNMENT_LEFT, -1.0, VtTokens.text_size(style), VtTokens.text_color_or(style, color_override))
