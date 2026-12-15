class_name VtPrintBox
extends Control
## 方框：实心或描边，里面可以有一行或几行字。open_x、open_y 控制展开到多少（字一起被切），标签条展开、收起都走它。reveal 是逐字输入。节点位置是展开完的左上角。颜色、字都外部传入。

## 展开完的尺寸（px）
@export var box_size: Vector2 = Vector2(100.0, 20.0):
	set(value):
		box_size = value
		_layout()
@export var fill: Color = VtTokens.COLOR_TILE_INK:
	set(value):
		fill = value
		_repaint()
## 描边线宽，0 是实心
@export var outline_width: float = 0.0:
	set(value):
		outline_width = value
		_repaint()
## 字，可以用换行分成多行
@export_multiline var text: String = "":
	set(value):
		text = value
		_repaint()
## 字体从字样来，字号这里给（0 用字样的字号）
@export var style: StringName = VtTokens.STYLE_ROLE:
	set(value):
		style = value
		_repaint()
@export var font_px: int = 0:
	set(value):
		font_px = value
		_repaint()
@export var text_color: Color = VtTokens.COLOR_INK_CONSOLE:
	set(value):
		text_color = value
		_repaint()
## 第一行基线的位置（相对框的左上角）、行距
@export var text_origin: Vector2 = Vector2.ZERO:
	set(value):
		text_origin = value
		_repaint()
@export var line_gap: float = 0.0:
	set(value):
		line_gap = value
		_repaint()
## 字形水平拉伸（占位字体比原片窄时用）
@export var text_stretch: float = 1.0:
	set(value):
		text_stretch = value
		_repaint()
## 字水平居中（text_origin.x 是中点）
@export var center_text: bool = false:
	set(value):
		center_text = value
		_repaint()
## 逐字输入的进度
@export_range(0.0, 1.0) var reveal: float = 1.0:
	set(value):
		reveal = value
		_repaint()
## 横向展开到多少
@export_range(0.0, 1.0) var open_x: float = 1.0:
	set(value):
		open_x = value
		_layout()
## 纵向展开到多少（从中线往两边）
@export_range(0.0, 1.0) var open_y: float = 1.0:
	set(value):
		open_y = value
		_layout()
## 从右往左展开（默认从左往右）
@export var from_right: bool = false:
	set(value):
		from_right = value
		_layout()

const REVEAL_EPSILON := 0.0001

var _clip: Control


func _ready() -> void:
	_clip = Control.new()
	_clip.clip_contents = true
	_clip.draw.connect(_paint)
	add_child(_clip)
	_layout()


func _layout() -> void:
	if _clip == null:
		return
	var shown := box_size * Vector2(open_x, open_y)
	_clip.position = Vector2(box_size.x - shown.x if from_right else 0.0, (box_size.y - shown.y) * 0.5)
	_clip.size = shown
	# 没在展开、收起的时候不切：字可以比框高（小字贴着细条）
	_clip.clip_contents = open_x < 1.0 or open_y < 1.0
	_clip.visible = shown.x > 0.0 and shown.y > 0.0
	_clip.queue_redraw()


func _repaint() -> void:
	if _clip != null:
		_clip.queue_redraw()


func _paint() -> void:
	var origin := -_clip.position
	if outline_width > 0.0:
		_clip.draw_rect(Rect2(origin + Vector2.ONE * outline_width * 0.5, box_size - Vector2.ONE * outline_width), fill, false, outline_width)
	elif fill.a > 0.0:
		_clip.draw_rect(Rect2(origin, box_size), fill)
	if text.is_empty():
		return
	var font := VtTokens.text_font(style)
	var font_size := font_px if font_px > 0 else VtTokens.text_size(style)
	var remaining := ceili(text.length() * reveal - REVEAL_EPSILON)
	var lines := text.split("\n")
	for i in lines.size():
		var line: String = lines[i]
		if remaining <= 0:
			return
		var shown := line.left(remaining)
		remaining -= line.length() + 1
		var at := origin + text_origin + Vector2(0.0, line_gap * i)
		if center_text:
			at.x -= font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x * 0.5 * text_stretch
		_clip.draw_set_transform(at, 0.0, Vector2(text_stretch, 1.0))
		_clip.draw_string(font, Vector2.ZERO, shown, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, text_color)
	_clip.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
