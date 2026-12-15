class_name VtConsoleColumn
extends Control
## 左栏的方块部分：上下短线、贴屏幕边的黑条、两个小标签、一列小点、下面的长线。标签文案外部传入。
## 节点铺满整个舞台，「版面」一组属性是各部分在舞台上的位置和尺寸（px），默认值是 1:18 量的。

## 上、下两个小标签的文案
@export var tag_texts: PackedStringArray = PackedStringArray()
## 黑条展开到多少（从上往下）
@export_range(0.0, 1.0) var bar_open: float = 1.0:
	set(value):
		bar_open = value
		queue_redraw()
## 上面的短线不透明度
@export_range(0.0, 1.0) var dash_opacity: float = 1.0:
	set(value):
		dash_opacity = value
		queue_redraw()
## 两个小标签的不透明度
@export_range(0.0, 1.0) var tag_opacity: float = 1.0:
	set(value):
		tag_opacity = value
		for tag in _tags:
			tag.modulate.a = tag_opacity
## 上面那个小标签主体（黑条连字）的不透明度，前面的小块不变。连闪两下用 VtChoreography.blink 走它
@export_range(0.0, 1.0) var head_tag_body_opacity: float = 1.0:
	set(value):
		head_tag_body_opacity = value
		if not _tags.is_empty():
			_tags[0].body_opacity = head_tag_body_opacity

## 颜色（都可选，默认是亮底的样子）：短线、黑条、长线、小点的墨色；两个小标签的颜色（前面的小块和条）；小标签里字的颜色覆盖，没设时跟字样走。
## 小标签是子节点，这三个属性改了它们跟着变。暗色模式：墨色和小标签换白，小标签里的字换深色
@export var ink_color: Color = VtTokens.COLOR_INK_DEEP:
	set(value):
		ink_color = value
		queue_redraw()
@export var tag_color: Color = VtTokens.COLOR_INK_CONSOLE:
	set(value):
		tag_color = value
		_tint_tags()
@export var tag_text_color_override: Color = VtTokens.COLOR_FROM_STYLE:
	set(value):
		tag_text_color_override = value
		_tint_tags()

@export_group("版面")
## 上下短线、贴屏幕边的黑条、下面的长线
@export var dash_top_rect: Rect2 = Rect2(45.0, 369.0, 15.0, 3.0):
	set(value):
		dash_top_rect = value
		queue_redraw()
@export var bar_rect: Rect2 = Rect2(0.0, 408.0, 13.0, 290.0):
	set(value):
		bar_rect = value
		queue_redraw()
@export var dash_bottom_rect: Rect2 = Rect2(45.0, 814.0, 13.0, 2.0):
	set(value):
		dash_bottom_rect = value
		queue_redraw()
@export var line_rect: Rect2 = Rect2(69.0, 814.0, 190.0, 1.0):
	set(value):
		line_rect = value
		queue_redraw()
## 两个小标签：位置（和 tag_texts 一一对应）、前面小块、主体、间隔、字离主体左边多远
@export var tag_positions: Array[Vector2] = [Vector2(45.0, 406.0), Vector2(45.0, 718.0)]:
	set(value):
		tag_positions = value
		_place_tags()
@export var tag_lead_size: Vector2 = Vector2(3.0, 8.0):
	set(value):
		tag_lead_size = value
		_place_tags()
@export var tag_body_size: Vector2 = Vector2(113.0, 8.0):
	set(value):
		tag_body_size = value
		_place_tags()
@export var tag_lead_gap: float = 2.0:
	set(value):
		tag_lead_gap = value
		_place_tags()
@export var tag_text_inset: float = 7.0:
	set(value):
		tag_text_inset = value
		_place_tags()
## 一列小点：第一个点的左上角、间距、个数、边长
@export var dots_origin: Vector2 = Vector2(45.0, 741.0):
	set(value):
		dots_origin = value
		queue_redraw()
@export var dots_step: float = 10.0:
	set(value):
		dots_step = value
		queue_redraw()
@export var dots_count: int = 7:
	set(value):
		dots_count = value
		queue_redraw()
@export var dot_size: float = 2.0:
	set(value):
		dot_size = value
		queue_redraw()

var _tags: Array[VtTagChip] = []


func _ready() -> void:
	size = VtTokens.STAGE_SIZE
	for i in tag_texts.size():
		var tag := VtTagChip.new()
		tag.kind = VtTagChip.Kind.FILL
		tag.text = tag_texts[i]
		tag.style = VtTokens.STYLE_CHIP_MICRO
		_place_tag(tag, i)
		_tint_tag(tag)
		tag.modulate.a = tag_opacity
		if i == 0:
			tag.body_opacity = head_tag_body_opacity
		add_child(tag)
		_tags.append(tag)


func _draw() -> void:
	var ink := ink_color
	var dash := ink
	dash.a *= dash_opacity
	draw_rect(dash_top_rect, dash)
	var bar := bar_rect
	bar.size.y *= bar_open
	draw_rect(bar, ink)
	draw_rect(dash_bottom_rect, ink)
	draw_rect(line_rect, ink)
	for i in dots_count:
		draw_rect(Rect2(dots_origin + Vector2(0.0, i * dots_step), Vector2.ONE * dot_size), ink)


## 版面属性改了以后，把已经建好的小标签重新摆一遍
func _place_tags() -> void:
	for i in _tags.size():
		_place_tag(_tags[i], i)


func _place_tag(tag: VtTagChip, index: int) -> void:
	tag.position = tag_positions[index]
	tag.lead_size = tag_lead_size
	tag.lead_gap = tag_lead_gap
	tag.body_size = tag_body_size
	tag.text_inset = tag_text_inset


## 颜色属性改了以后，把已经建好的小标签重新上一遍色
func _tint_tags() -> void:
	for tag in _tags:
		_tint_tag(tag)


func _tint_tag(tag: VtTagChip) -> void:
	tag.color = tag_color
	tag.text_color_override = tag_text_color_override
