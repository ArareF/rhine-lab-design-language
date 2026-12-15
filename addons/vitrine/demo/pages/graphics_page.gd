extends VtDemoPage
## 平面元件 · 图形与底纹：三种底纹（网格、蜂窝、双螺旋）、浮动方块、斜线块、底色、笔画、圆弧、图像槽。
## 底纹本来就是若有若无的东西，各放在一块比页面深一点的底色样张上才看得出来。

const COLUMNS: Array[float] = [500.0, 960.0, 1420.0]
const ROWS: Array[float] = [284.0, 520.0, 740.0]
## 一格展品的宽，第一行底纹样张的高
const CELL_WIDTH := 400.0
const PANEL_HEIGHT := 170.0

## 底纹样张的底色（上一行、下一行，从左到右）
const PANEL_LIGHT: Array[Array] = [["#DAD5D0", "#D5CFC9"], ["#D3CDC6", "#CCC5BD"]]
const PANEL_DARK: Array[Array] = [["#151514", "#111110"], ["#0F0F0E", "#0B0B0A"]]
## 暗底上的底纹线：比底亮一点点
const DARK_PATTERN_LINE := Color(1.0, 1.0, 1.0, 0.07)

const GRID_PITCH := 42.0
const GRID_CROSSES: Array[Vector3] = [Vector3(-84.0, -42.0, 26.0), Vector3(126.0, 42.0, 26.0)]
const HEX_CELL := 30.0
const HEX_FADE := Vector2(0.05, 0.7)
## 双螺旋：[脊线, 振幅, 一圈长度, 线宽]
const HELICES: Array[Array] = [
	[[Vector2(-20.0, 120.0), Vector2(130.0, 96.0), Vector2(270.0, 60.0), Vector2(420.0, 34.0)], 30.0, 170.0, 6.0],
	[[Vector2(300.0, 190.0), Vector2(360.0, 120.0), Vector2(420.0, 90.0)], 16.0, 110.0, 4.0],
]

## 浮动方块：边长、三个方块的中心（相对这一格的左上角）
const TILE_SIDE := 104.0
const TILE_CENTERS: Array[Vector2] = [Vector2(62.0, 86.0), Vector2(200.0, 86.0), Vector2(338.0, 86.0)]
const TILE_HALO := 10.0
const TILE_INNER := 40.0
const TILE_BORDER := 3.0
const TILE_TAB_TEXT := "SECT."
const TILE_TAB := Rect2(-52.0, -82.0, 88.0, 30.0)
const TILE_DOT := Vector2(38.0, -38.0)
const TILE_DOT_RADIUS := 4.0
const TILE_BAND := 12.0
## 暗色页的卡：顶上的标签只比底亮一点
const TILE_DARK_TAB := Color(1.0, 1.0, 1.0, 0.14)

const HATCH_SIZE := Vector2(190.0, 128.0)
const HATCH_GAP := 20.0
const HATCH_FINE_SPACING := 12.0
const HATCH_FINE_WIDTH := 3.0

const SWATCH_SIZE := Vector2(400.0, 128.0)
const SWATCH_LIGHT: Array[Array] = [["#F3EFEB", "#E7E1DB", "#D9D2CA"], ["#EAE5E0", "#DDD6CF", "#CEC6BD"]]
const SWATCH_DARK: Array[Array] = [["#020202", "#0A0A0A", "#161615"], ["#060606", "#101010", "#1E1E1C"]]

## 笔画：一条带缺口的折线、一条起伏的线
const STROKE_PATH: Array[Vector2] = [Vector2(0.0, 44.0), Vector2(70.0, 44.0), Vector2(110.0, 8.0), Vector2(230.0, 8.0), Vector2(270.0, 44.0), Vector2(400.0, 44.0)]
const STROKE_GAP := Vector2(0.44, 0.56)
const STROKE_WIDTH := 3.0
const WAVE_PATH: Array[Vector2] = [Vector2(0.0, 96.0), Vector2(400.0, 96.0)]
const WAVE_AMPLITUDE := 10.0
const WAVE_LENGTH := 80.0

## 圆弧：圆心（相对这一格）、外弧、内弧、轨道点
const RING_CENTER := Vector2(64.0, 62.0)
const RING_OUTER := 56.0
const RING_OUTER_ANGLES := Vector2(-205.0, 50.0)
const RING_INNER := 40.0
const RING_INNER_ANGLES := Vector2(95.0, 250.0)
const RING_INNER_THICKNESS := 5.0
const RING_HEAD_DOT := 5.0
const RING_ORBIT_ANGLE := 110.0
## 第二组：一圈整环加圆心的点
const RING_B_CENTER := Vector2(230.0, 62.0)
const RING_B_RADIUS := 34.0
const RING_B_DOT := 7.0

const SLOT_SIZE := Vector2(190.0, 124.0)
const SLOT_GAP := 20.0


func _compose() -> void:
	add_backdrop()
	add_chrome()
	_compose_grid(_cell(0, 0))
	_compose_hex(_cell(1, 0))
	_compose_helix(_cell(2, 0))
	_compose_tiles(_cell(0, 1))
	_compose_hatch(_cell(1, 1))
	_compose_swatch(_cell(2, 1))
	_compose_strokes(_cell(0, 2))
	_compose_rings(_cell(1, 2))
	_compose_slots(_cell(2, 2))


func _cell(column: int, row: int) -> Vector2:
	return Vector2(COLUMNS[column], ROWS[row])


## 一块裁剪好的底色样张，底纹放进返回的节点里
func _panel(at: Vector2, class_label: String) -> Control:
	var extent := Vector2(CELL_WIDTH, PANEL_HEIGHT)
	var clip := Control.new()
	clip.position = at
	clip.size = extent
	clip.clip_contents = true
	add_child(clip)
	var swatch := VtGradientBackdrop.new()
	swatch.size = extent
	swatch.grid = _color_grid(PANEL_DARK if dark else PANEL_LIGHT)
	clip.add_child(swatch)
	label_above(class_label, Rect2(at, extent))
	return clip


func _color_grid(table: Array[Array]) -> Array[PackedColorArray]:
	var grid: Array[PackedColorArray] = []
	for row: Array in table:
		var colors := PackedColorArray()
		for code: String in row:
			colors.append(Color(code))
		grid.append(colors)
	return grid


func _compose_grid(at: Vector2) -> void:
	var panel := _panel(at, "VtGridField")
	var grid := VtGridField.new()
	grid.pitch = GRID_PITCH
	grid.extent = Vector2(CELL_WIDTH, PANEL_HEIGHT)
	grid.line_color = VtTokens.COLOR_DARK_GRID_LINE if dark else VtTokens.COLOR_GRID_LINE
	grid.crosses = GRID_CROSSES
	if dark:
		grid.cross_color = Color(VtTokens.COLOR_DARK_DIM, VtGridField.CROSS_COLOR.a)
	grid.position = Vector2(CELL_WIDTH, PANEL_HEIGHT) * 0.5
	panel.add_child(grid)


func _compose_hex(at: Vector2) -> void:
	var panel := _panel(at, "VtHexField")
	var hex := VtHexField.new()
	hex.size = Vector2(CELL_WIDTH, PANEL_HEIGHT)
	hex.cell = HEX_CELL
	hex.color = DARK_PATTERN_LINE if dark else VtTokens.COLOR_HEX_LINE
	hex.strength = 1.0
	hex.fade_x = HEX_FADE
	panel.add_child(hex)


func _compose_helix(at: Vector2) -> void:
	var panel := _panel(at, "VtHelixWatermark")
	var watermark := VtHelixWatermark.new()
	if dark:
		watermark.color = DARK_PATTERN_LINE
	var helices: Array[Dictionary] = []
	for entry: Array in HELICES:
		var spine := PackedVector2Array()
		for point: Vector2 in entry[0]:
			spine.append(point)
		helices.append(VtHelixWatermark.helix(spine, entry[1], entry[2], entry[3]))
	watermark.helices = helices
	panel.add_child(watermark)


func _compose_tiles(at: Vector2) -> void:
	# 浅色方块：外圈的晕、内块
	var light := VtFloatTile.new()
	light.tile_size = Vector2.ONE * TILE_SIDE
	light.halo_width = TILE_HALO
	light.inner_size = Vector2.ONE * TILE_INNER
	light.position = at + TILE_CENTERS[0]
	add_child(light)
	# 深色的卡：描边、顶上的标签、角上的点
	var card_tile := VtFloatTile.new()
	card_tile.tile_size = Vector2.ONE * TILE_SIDE
	card_tile.fill_color = VtTokens.COLOR_TILE_INK
	card_tile.border_width = TILE_BORDER
	card_tile.tab_text = TILE_TAB_TEXT
	card_tile.tab_rect = TILE_TAB
	card_tile.dot_position = TILE_DOT
	card_tile.dot_radius = TILE_DOT_RADIUS
	if dark:
		# 白描边的深色卡：标签压暗、字换白，角上的点是这一格唯一的橙
		card_tile.fill_color = VtTokens.COLOR_DARK_TILE
		card_tile.border_color = ink()
		card_tile.tab_color = TILE_DARK_TAB
		card_tile.tab_text_color_override = ink_soft()
		card_tile.dot_color = VtTokens.COLOR_DARK_ORANGE
	card_tile.position = at + TILE_CENTERS[1]
	add_child(card_tile)
	# 强调色方块：上下两条带
	var signal_tile := VtFloatTile.new()
	signal_tile.tile_size = Vector2.ONE * TILE_SIDE
	signal_tile.fill_color = VtTokens.COLOR_SIGNAL_ORANGE
	signal_tile.band_height = TILE_BAND
	signal_tile.position = at + TILE_CENTERS[2]
	add_child(signal_tile)
	label_above("VtFloatTile", Rect2(at, Vector2.ZERO))


func _compose_hatch(at: Vector2) -> void:
	var bold := VtHatchBlock.new()
	bold.box_size = HATCH_SIZE
	if dark:
		bold.color = VtTokens.COLOR_DARK_ORANGE
	bold.position = at
	add_child(bold)
	var fine := VtHatchBlock.new()
	fine.box_size = HATCH_SIZE
	fine.spacing = HATCH_FINE_SPACING
	fine.line_width = HATCH_FINE_WIDTH
	fine.color = ink_soft()
	fine.position = at + Vector2(HATCH_SIZE.x + HATCH_GAP, 0.0)
	add_child(fine)
	label_above("VtHatchBlock", Rect2(at, HATCH_SIZE))


func _compose_swatch(at: Vector2) -> void:
	var swatch := VtGradientBackdrop.new()
	swatch.size = SWATCH_SIZE
	swatch.grid = _color_grid(SWATCH_DARK if dark else SWATCH_LIGHT)
	swatch.position = at
	add_child(swatch)
	label_above("VtGradientBackdrop", Rect2(at, SWATCH_SIZE))


func _compose_strokes(at: Vector2) -> void:
	var broken := VtStrokeMark.new()
	broken.path = PackedVector2Array(STROKE_PATH)
	broken.width = STROKE_WIDTH
	broken.color = ink()
	broken.gap_from = STROKE_GAP.x
	broken.gap_to = STROKE_GAP.y
	broken.position = at
	add_child(broken)
	var wave := VtStrokeMark.new()
	wave.path = PackedVector2Array(WAVE_PATH)
	wave.width = STROKE_WIDTH
	wave.color = ink()
	wave.wave_amplitude = WAVE_AMPLITUDE
	wave.wave_length = WAVE_LENGTH
	wave.position = at
	add_child(wave)
	label_above("VtStrokeMark", Rect2(at, Vector2.ZERO))


func _compose_rings(at: Vector2) -> void:
	var center := at + RING_CENTER
	var outer := _arc(center, RING_OUTER, RING_OUTER_ANGLES, ink())
	outer.head_radius = RING_HEAD_DOT
	var inner := _arc(center, RING_INNER, RING_INNER_ANGLES, ink())
	inner.thickness = RING_INNER_THICKNESS
	# 弧长是 0：只剩一个绕圆心的点
	var orbit := _arc(center, RING_OUTER, Vector2(RING_ORBIT_ANGLE, RING_ORBIT_ANGLE), VtTokens.COLOR_ORBIT_ORANGE)
	orbit.head_radius = RING_HEAD_DOT
	var second := at + RING_B_CENTER
	_arc(second, RING_B_RADIUS, Vector2(0.0, 360.0), ink_soft())
	var dot := _arc(second, 0.0, Vector2.ZERO, VtTokens.COLOR_ORBIT_ORANGE)
	dot.head_radius = RING_B_DOT
	label_above("VtRingArc", Rect2(at, Vector2.ZERO))


## angles：x 线尾、y 线头（度）
func _arc(center: Vector2, radius: float, angles: Vector2, color: Color) -> VtRingArc:
	var arc := VtRingArc.new()
	arc.radius = radius
	arc.tail_angle = angles.x
	arc.head_angle = angles.y
	arc.color = color
	arc.position = center
	add_child(arc)
	return arc


func _compose_slots(at: Vector2) -> void:
	var slot := VtImageSlot.new()
	slot.pivot_ratio = Vector2.ZERO
	slot.image_size = SLOT_SIZE
	slot.position = at
	add_child(slot)
	label_above("VtImageSlot", Rect2(at, SLOT_SIZE))
	# 没给目录：和缺帧时一样画占位框
	var sequence := VtImageSequence.new()
	sequence.pivot_ratio = Vector2.ZERO
	sequence.image_size = SLOT_SIZE
	sequence.position = at + Vector2(SLOT_SIZE.x + SLOT_GAP, 0.0)
	add_child(sequence)
	label_above("VtImageSequence", Rect2(sequence.position, SLOT_SIZE))
