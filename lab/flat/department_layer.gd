extends VtFlatLayer
## 科室档案最上面那层平面（docs/lab-notes/R4-departments.md）：字标、页脚、科室方块、字幕。锐利，不进后期。数据在 lab/departments/。

const BRAND_TITLE := "RHINE LAB"
const BRAND_LINE := "SYNTHESIZE INFORMATION"
const BRAND_SUB := "ANALYSIS"
const BRAND_SUB_MARK := "OS"
const FOOTER_PREFIX := "POWERED BY"
const FOOTER_MARK := "RHINE LAB"
## 方块滑动的运动模糊：相当于快门开多久（秒）
const TILE_SHUTTER_SEC := 0.04
## 算速度用的时间差的一半
const TILE_SPEED_STEP := 0.02
## 右缘的小图标（1:48 量的）：四个朝右的实心三角，排成菱形。节点原点是左边那个三角左边缘的中点；每个三角 [左边缘中点相对原点的位置]，宽、高
const ARROW_TRIANGLES: Array[Vector2] = [Vector2(0.0, 0.0), Vector2(11.5, -6.0), Vector2(11.5, 6.0), Vector2(23.0, 0.0)]
const ARROW_TRIANGLE_SIZE := Vector2(12.0, 12.0)
## 闪进来以后一直往右下漂（四科量的平均，每秒 px）
const ARROW_DRIFT_PER_SEC := Vector2(8.6, 3.4)

var _tiles: Array[VtFloatTile] = []
var _tile_groups: Array[VtDefocusGroup] = []
var _tile_keys: Array[Array] = []
var _arrows: Array[Array] = []


func _compose() -> void:
	for spec: Dictionary in DepartmentAct.load_all():
		var group := VtDefocusGroup.new()
		group.fit_margin = PvLayout.SECTION_TILE_SIZE.x
		group.clear_margin = PvLayout.SECTION_TILE_SIZE.x
		add_child(group)
		var tile := VtFloatTile.new()
		tile.tile_size = PvLayout.SECTION_TILE_SIZE
		tile.fill_color = Color.WHITE
		tile.fill_texture = VtImageSlot.load_texture(DepartmentAct.ASSETS + spec["tile_image"])
		tile.position = Vector2(VtTokens.STAGE_SIZE.x * 2.0, PvLayout.SECTION_TILE_Y)
		group.add_child(tile)
		_tiles.append(tile)
		_tile_groups.append(group)
		_tile_keys.append(spec["tile_keys"])
		for entry: Array in spec["captions"]:
			var caption := VtFlatText.new()
			caption.text = entry[0]
			caption.style = VtTokens.STYLE_CAPTION
			caption.align = HORIZONTAL_ALIGNMENT_CENTER
			caption.position = PvLayout.CAPTION_ANCHOR
			caption.modulate.a = 0.0
			add_child(caption)
			_captions.append([caption, entry[1], entry[2]])
		if spec.has("arrow"):
			var arrow := Node2D.new()
			arrow.draw.connect(_draw_arrow.bind(arrow))
			arrow.modulate.a = 0.0
			add_child(arrow)
			_arrows.append([arrow, spec["arrow"], spec["t_end"]])
	var wordmark := VtWordmark.new()
	wordmark.position = PvLayout.WORDMARK_ORIGIN
	wordmark.lines = [
		VtWordmark.line(PvLayout.WORDMARK_BASELINES[0], BRAND_TITLE, VtTokens.STYLE_WORDMARK_TITLE, "", &"", PvLayout.WORDMARK_TITLE_NUDGE),
		VtWordmark.line(PvLayout.WORDMARK_BASELINES[1], BRAND_LINE, VtTokens.STYLE_WORDMARK_LINE),
		VtWordmark.line(PvLayout.WORDMARK_BASELINES[2], BRAND_SUB, VtTokens.STYLE_WORDMARK_SUB, BRAND_SUB_MARK, VtTokens.STYLE_WORDMARK_SUB_BOLD),
	]
	add_child(wordmark)
	var footer := VtFooterMark.new()
	footer.prefix = FOOTER_PREFIX
	footer.mark = FOOTER_MARK
	footer.position = PvLayout.FOOTER_ANCHOR
	add_child(footer)


var _captions: Array = []


func _choreograph(motion: VtChoreography) -> void:
	for entry: Array in _captions:
		motion.set_at(entry[0], entry[1], {"modulate:a": 1.0})
		motion.set_at(entry[0], entry[2], {"modulate:a": 0.0})
	# 右缘小图标：闪进来，往右下漂，可选连闪两下，这一科结束时没了
	for entry: Array in _arrows:
		var arrow: Node2D = entry[0]
		var spec: Dictionary = entry[1]
		var t_in: float = spec["in"]
		var t_end: float = entry[2]
		var at: Vector2 = spec["at"]
		arrow.position = at
		motion.ramp(arrow, ^"position", t_in, t_end - t_in, at, at + ARROW_DRIFT_PER_SEC * (t_end - t_in))
		motion.flicker(arrow, t_in, VtTokens.FLICKER_ICON_IN)
		for start: float in spec.get("blink", []):
			motion.blink(arrow, start)
		motion.set_at(arrow, t_end, {"modulate:a": 0.0})


func _draw_arrow(arrow: Node2D) -> void:
	var half := ARROW_TRIANGLE_SIZE.y * 0.5
	for corner in ARROW_TRIANGLES:
		arrow.draw_colored_polygon(PackedVector2Array([corner + Vector2(0.0, -half), corner + Vector2(ARROW_TRIANGLE_SIZE.x, 0.0), corner + Vector2(0.0, half)]), VtTokens.COLOR_INK_DEEP)


## 方块的位置、运动模糊都由量到的左边缘算出来
func seek(time: float) -> void:
	super.seek(time)
	for i in _tiles.size():
		var keys: Array = _tile_keys[i]
		var x := _left_edge(keys, time)
		_tiles[i].position.x = x + PvLayout.SECTION_TILE_SIZE.x * 0.5
		var first: float = keys[0][0]
		var last: float = keys[keys.size() - 1][0]
		var ahead := clampf(time + TILE_SPEED_STEP, first, last)
		var behind := clampf(time - TILE_SPEED_STEP, first, last)
		var speed := (_left_edge(keys, ahead) - _left_edge(keys, behind)) / (2.0 * TILE_SPEED_STEP)
		_tile_groups[i].streak = Vector2(speed * TILE_SHUTTER_SEC, 0.0)


## 量到的关键帧线性插值。第一个关键帧之前、最后一个之后都在屏幕外
func _left_edge(keys: Array, time: float) -> float:
	if time < keys[0][0] or time > keys[keys.size() - 1][0]:
		return VtTokens.STAGE_SIZE.x * 2.0
	for i in range(1, keys.size()):
		if time <= keys[i][0]:
			return lerpf(keys[i - 1][1], keys[i][1], inverse_lerp(keys[i - 1][0], keys[i][0], time))
	return VtTokens.STAGE_SIZE.x * 2.0
