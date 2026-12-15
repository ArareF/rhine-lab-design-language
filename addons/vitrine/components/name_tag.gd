class_name VtNameTag
extends Node2D
## 人物名牌：左边墨色方块放标（占位槽）和一行小字，右边身份、大名字、学位，大名字下面一条长线一直伸到屏幕外。节点位置是方块的左上角。文案和标都外部传入。

@export var role: String = "":
	set(value):
		role = value
		queue_redraw()
@export var person: String = "":
	set(value):
		person = value
		queue_redraw()
## 学位行：粗的一段、细的一段
@export var degree_bold: String = "":
	set(value):
		degree_bold = value
		queue_redraw()
@export var degree: String = "":
	set(value):
		degree = value
		queue_redraw()
## 方块里的标（白色）、标下面的小字
@export var mark_texture: Texture2D:
	set(value):
		mark_texture = value
		queue_redraw()
@export var mark_caption: String = "":
	set(value):
		mark_caption = value
		queue_redraw()
## 长线往右伸多远（px，从方块左边算）
@export var rule_length: float = 1000.0:
	set(value):
		rule_length = value
		queue_redraw()

## 颜色（都可选，默认是亮底的样子）：方块、长线的颜色；四段字的颜色覆盖，没设时跟各自的字样走。
## 暗色模式：方块换成比底亮一点的深色，长线和三行字换白；标和标下的小字本来就是浅色的，不用动
@export var box_color: Color = VtTokens.COLOR_INK_DEEP:
	set(value):
		box_color = value
		queue_redraw()
@export var rule_color: Color = VtTokens.COLOR_INK_DEEP:
	set(value):
		rule_color = value
		queue_redraw()
@export var caption_color_override: Color = VtTokens.COLOR_FROM_STYLE:
	set(value):
		caption_color_override = value
		queue_redraw()
@export var role_color_override: Color = VtTokens.COLOR_FROM_STYLE:
	set(value):
		role_color_override = value
		queue_redraw()
@export var person_color_override: Color = VtTokens.COLOR_FROM_STYLE:
	set(value):
		person_color_override = value
		queue_redraw()
## 学位行粗细两段共用
@export var degree_color_override: Color = VtTokens.COLOR_FROM_STYLE:
	set(value):
		degree_color_override = value
		queue_redraw()

# 默认值是 1:18 量的，位置都相对方块左上角
@export_group("版面")
## 方块的尺寸
@export var box_size: Vector2 = Vector2(115.0, 79.0):
	set(value):
		box_size = value
		queue_redraw()
## 标的尺寸（在方块里水平居中）、上边的位置
@export var mark_size: Vector2 = Vector2(112.0, 56.0):
	set(value):
		mark_size = value
		queue_redraw()
@export var mark_top: float = 8.0:
	set(value):
		mark_top = value
		queue_redraw()
## 标下的小字：左边缩进、基线
@export var caption_inset: float = 14.0:
	set(value):
		caption_inset = value
		queue_redraw()
@export var caption_baseline: float = 73.0:
	set(value):
		caption_baseline = value
		queue_redraw()
## 长线上边的 y
@export var rule_y: float = 77.0:
	set(value):
		rule_y = value
		queue_redraw()
## 右边三行字：左端的 x，身份、大名字、学位的基线，学位行粗细两段之间的间隔
@export var text_x: float = 129.0:
	set(value):
		text_x = value
		queue_redraw()
@export var role_baseline: float = 19.0:
	set(value):
		role_baseline = value
		queue_redraw()
@export var person_baseline: float = 68.0:
	set(value):
		person_baseline = value
		queue_redraw()
@export var degree_baseline: float = 104.0:
	set(value):
		degree_baseline = value
		queue_redraw()
@export var degree_gap: float = 7.0:
	set(value):
		degree_gap = value
		queue_redraw()


func _draw() -> void:
	var box := box_size
	draw_rect(Rect2(Vector2.ZERO, box), box_color)
	if mark_texture != null:
		var extent := mark_size
		draw_texture_rect(mark_texture, Rect2((box.x - extent.x) * 0.5, mark_top, extent.x, extent.y), false)
	_text(mark_caption, VtTokens.STYLE_MARK_MICRO, Vector2(caption_inset, caption_baseline), caption_color_override)
	draw_rect(Rect2(0.0, rule_y, rule_length, VtTokens.LINE_WIDTH_LEAD), rule_color)
	var left := text_x
	_text(role, VtTokens.STYLE_TAG_ROLE, Vector2(left, role_baseline), role_color_override)
	_text(person, VtTokens.STYLE_TAG_NAME, Vector2(left, person_baseline), person_color_override)
	var bold_end := _text(degree_bold, VtTokens.STYLE_DEGREE_BOLD, Vector2(left, degree_baseline), degree_color_override)
	_text(degree, VtTokens.STYLE_DEGREE, Vector2(left + bold_end + degree_gap, degree_baseline), degree_color_override)


func _text(value: String, style: StringName, at: Vector2, color_override: Color) -> float:
	var font := VtTokens.text_font(style)
	var font_size := VtTokens.text_size(style)
	draw_string(font, at, value, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, VtTokens.text_color_or(style, color_override))
	return font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x
