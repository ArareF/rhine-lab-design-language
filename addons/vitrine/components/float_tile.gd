class_name VtFloatTile
extends Node2D
## 浮动方块、科室卡：节点位置是方块中心，绕中心缩放、旋转。可以有外圈半透明的晕、内块、上下两条带、描边、照片底、字标占位槽、顶上的标签、角上的点。
## 字标、照片都是外部传入的贴图（占位槽，库里不带）；没传字标时什么都不画。颜色默认走 VtTokens。

## 方块尺寸（px）
@export var tile_size: Vector2 = Vector2(190.0, 190.0):
	set(value):
		tile_size = value
		queue_redraw()
@export var fill_color: Color = VtTokens.COLOR_TILE_LIGHT:
	set(value):
		fill_color = value
		queue_redraw()
## 照片底的下面先铺一层这个颜色（透明就不铺）：fill_color 的 alpha 小于 1 时照片压在它上面，方块就没那么黑、反差也小
@export var under_color: Color = Color(0.0, 0.0, 0.0, 0.0):
	set(value):
		under_color = value
		queue_redraw()
## 照片底（深色方块的颗粒和划痕），和 fill_color 相乘。留空就是纯色
@export var fill_texture: Texture2D:
	set(value):
		fill_texture = value
		queue_redraw()
## 外圈半透明的晕：宽度（px）、不透明度
@export var halo_width: float = 0.0:
	set(value):
		halo_width = value
		queue_redraw()
@export var halo_opacity: float = 0.5:
	set(value):
		halo_opacity = value
		queue_redraw()
## 描边宽度（px）、颜色
@export var border_width: float = 0.0:
	set(value):
		border_width = value
		queue_redraw()
@export var border_color: Color = VtTokens.COLOR_TILE_BORDER:
	set(value):
		border_color = value
		queue_redraw()
## 内块：尺寸（0 不画）、颜色、不透明度（字标出来以后可以退掉）
@export var inner_size: Vector2 = Vector2.ZERO:
	set(value):
		inner_size = value
		queue_redraw()
@export var inner_color: Color = VtTokens.COLOR_TILE_INNER:
	set(value):
		inner_color = value
		queue_redraw()
@export_range(0.0, 1.0) var inner_opacity: float = 1.0:
	set(value):
		inner_opacity = value
		queue_redraw()
## 上下两条带的高度（px，0 不画），带用 band_texture 或 band_color
@export var band_height: float = 0.0:
	set(value):
		band_height = value
		queue_redraw()
@export var band_color: Color = VtTokens.COLOR_TILE_INK:
	set(value):
		band_color = value
		queue_redraw()
@export var band_texture: Texture2D:
	set(value):
		band_texture = value
		queue_redraw()
## 字标占位槽：贴图、1 倍时的尺寸（px）、相对中心的偏移
@export var mark_texture: Texture2D:
	set(value):
		mark_texture = value
		queue_redraw()
@export var mark_size: Vector2 = Vector2.ZERO:
	set(value):
		mark_size = value
		queue_redraw()
@export var mark_offset: Vector2 = Vector2.ZERO:
	set(value):
		mark_offset = value
		queue_redraw()
## 字标的缩放、不透明度（弹出动画走这两个）
@export var mark_scale: float = 1.0:
	set(value):
		mark_scale = value
		queue_redraw()
@export_range(0.0, 1.0) var mark_opacity: float = 1.0:
	set(value):
		mark_opacity = value
		queue_redraw()
## 顶上的标签：文案（空不画）、矩形（相对中心）。字居中，字样 VtTokens.STYLE_TAB
@export var tab_text: String = "":
	set(value):
		tab_text = value
		queue_redraw()
@export var tab_rect: Rect2 = Rect2():
	set(value):
		tab_rect = value
		queue_redraw()
## 标签里字的基线相对标签中心（字号的比例）
@export var tab_baseline_ratio: float = 0.35:
	set(value):
		tab_baseline_ratio = value
		queue_redraw()
## 标签的底色；标签里字的颜色覆盖（可选，默认没设：颜色跟字样走）
@export var tab_color: Color = VtTokens.COLOR_TAB_FILL:
	set(value):
		tab_color = value
		queue_redraw()
@export var tab_text_color_override: Color = VtTokens.COLOR_FROM_STYLE:
	set(value):
		tab_text_color_override = value
		queue_redraw()
## 角上的点：相对中心的位置、半径（0 不画）、颜色
@export var dot_position: Vector2 = Vector2.ZERO:
	set(value):
		dot_position = value
		queue_redraw()
@export var dot_radius: float = 0.0:
	set(value):
		dot_radius = value
		queue_redraw()
@export var dot_color: Color = VtTokens.COLOR_CARD_DOT:
	set(value):
		dot_color = value
		queue_redraw()


func _draw() -> void:
	var half := tile_size * 0.5
	if halo_width > 0.0:
		var halo := fill_color
		halo.a *= halo_opacity
		draw_rect(Rect2(-half - Vector2.ONE * halo_width, tile_size + Vector2.ONE * halo_width * 2.0), halo)
	if border_width > 0.0:
		draw_rect(Rect2(-half - Vector2.ONE * border_width, tile_size + Vector2.ONE * border_width * 2.0), border_color)
	var body := Rect2(-half, tile_size)
	if under_color.a > 0.0:
		draw_rect(body, under_color)
	if fill_texture != null:
		draw_texture_rect(fill_texture, body, false, fill_color)
	else:
		draw_rect(body, fill_color)
	if band_height > 0.0:
		_draw_band(Rect2(-half, Vector2(tile_size.x, band_height)))
		_draw_band(Rect2(Vector2(-half.x, half.y - band_height), Vector2(tile_size.x, band_height)))
	if inner_size != Vector2.ZERO and inner_opacity > 0.0:
		var inner := inner_color
		inner.a *= inner_opacity
		draw_rect(Rect2(-inner_size * 0.5, inner_size), inner)
	if not tab_text.is_empty():
		draw_rect(tab_rect, tab_color)
		var font := VtTokens.text_font(VtTokens.STYLE_TAB)
		var font_size := VtTokens.text_size(VtTokens.STYLE_TAB)
		var width := font.get_string_size(tab_text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x
		var baseline := tab_rect.get_center().y + font_size * tab_baseline_ratio
		draw_string(font, Vector2(tab_rect.get_center().x - width * 0.5, baseline), tab_text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, VtTokens.text_color_or(VtTokens.STYLE_TAB, tab_text_color_override))
	if dot_radius > 0.0:
		draw_circle(dot_position, dot_radius, dot_color)
	if mark_texture != null and mark_opacity > 0.0:
		var mark_extent := mark_size * mark_scale
		draw_texture_rect(mark_texture, Rect2(mark_offset - mark_extent * 0.5, mark_extent), false, Color(1.0, 1.0, 1.0, mark_opacity))


func _draw_band(rect: Rect2) -> void:
	if band_texture != null:
		# 取贴图上比例相同的一段，不压扁
		var source_size := Vector2(band_texture.get_width(), band_texture.get_width() * rect.size.y / rect.size.x)
		draw_texture_rect_region(band_texture, rect, Rect2(Vector2.ZERO, source_size), band_color)
	else:
		draw_rect(rect, band_color)
