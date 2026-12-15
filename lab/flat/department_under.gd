extends VtFlatLayer
## 科室档案卡片下面的那层平面（docs/lab-notes/R4-departments.md）：底、蜂窝、竖轨、左栏、状态行。画在一张 2D 视口里，经 VtScreenPlate 铺到 3D 最后面，所以卡片能挡住它们，玻璃也能透出它们。数据在 lab/departments/。

const STATUS_IDLE := "SELECTING FILES"
const COLUMN_TAGS: Array[String] = ["RHINE LAB LLC DATABASE", "COMMAND ENTERED"]
const MICRO_COLOR_STYLE := VtTokens.STYLE_MICRO

## 底色（115.0s 量的 8 列 5 行，空底的时候）
const BACKDROP := [
	[Color("#E7E2DF"), Color("#E8E5E2"), Color("#EBE9E5"), Color("#EDEBE7"), Color("#EEECE8"), Color("#EDEBE7"), Color("#ECEAE6"), Color("#EBE9E5")],
	[Color("#E6E2DE"), Color("#E8E6E2"), Color("#ECEAE7"), Color("#EFEDEB"), Color("#F2F0ED"), Color("#F0EEEC"), Color("#ECEAE6"), Color("#ECEAE6")],
	[Color("#E6E2DE"), Color("#E8E6E2"), Color("#ECEAE6"), Color("#EEECEA"), Color("#F0EEEC"), Color("#F0EEEC"), Color("#ECEAE6"), Color("#ECEAE6")],
	[Color("#E5E1DD"), Color("#E7E3DF"), Color("#EBE9E4"), Color("#ECEAE6"), Color("#EDEBE7"), Color("#ECEAE6"), Color("#EBE9E5"), Color("#EBE9E5")],
	[Color("#E3DED9"), Color("#E4E0DB"), Color("#E8E6E2"), Color("#E8E6E2"), Color("#E8E6E2"), Color("#E7E5E1"), Color("#E8E5E1"), Color("#E9E7E3")],
]
## 上一幕的底（88.44s 量的）：88.4–88.52 还是它，右边那条偏暖、左边偏灰
const BACKDROP_INTRO := [
	[Color("#E2DDD8"), Color("#E5E1DE"), Color("#E9E6E2"), Color("#EBEAE5"), Color("#ECEBE6"), Color("#EBE9E5"), Color("#EFEDE8"), Color("#F1ECE5")],
	[Color("#DFDBD6"), Color("#E3E0DC"), Color("#E9E7E3"), Color("#EDEBE9"), Color("#EEECEA"), Color("#EDEBE7"), Color("#EFEDE8"), Color("#F1ECE5")],
	[Color("#DDD8D3"), Color("#E2E0DC"), Color("#E8E6E2"), Color("#EDEBE7"), Color("#EEECEA"), Color("#ECEAE6"), Color("#EFEDE8"), Color("#F1ECE5")],
	[Color("#DDD8D3"), Color("#E1DDDA"), Color("#E6E4E0"), Color("#E9E7E3"), Color("#EBE9E5"), Color("#E8E7E2"), Color("#ECEAE5"), Color("#F0EBE4")],
	[Color("#DCD7D2"), Color("#DFDAD5"), Color("#E3DED9"), Color("#E6E3DF"), Color("#E6E3DF"), Color("#E4E2DE"), Color("#EBE8E1"), Color("#F0EBE3")],
]
const T_INTRO_OUT := 88.52

# ---- 版面进场（只在第一科开头）----
## 状态行连黑块从屏幕外滑进来
const T_STATUS_SLIDE := 88.52
const STATUS_SLIDE_SEC := 0.68
const STATUS_SLIDE_FROM := -190.0
## 左栏小字比控制台字淡得多
const MICRO_OPACITY := 0.6
const T_RAIL_KEYS := [[88.64, 0.0], [88.72, 60.0], [88.8, 320.0], [89.0, 560.0], [89.2, 1080.0]]
const T_BAR_IN := 89.0
const BAR_IN_SEC := 0.4
const T_DASH_IN := 89.2
const T_TAGS_IN := 89.36
const T_COLUMN_IN := 88.52
const T_RAIL_IN := 88.64
## 退场时状态行退格的速度
const STATUS_ERASE_CHARS_PER_SEC := 62.0
## 黑条连闪两下时，上面那段小字清掉，闪完从头重打，一行比一行晚这么多（和数据里首次打字的间隔相同）
const MICRO_RETYPE_STAGGER := 0.4

var _intro: Control
var _column_root: Control
var _column: VtConsoleColumn
var _rail: VtSideRail
var _status_rig: Control
var _status: VtFlatText
var _micro_top: Control
var _micro_bottom: Control
var _micro_top_lines: Array[VtFlatText] = []
var _micro_bottom_lines: Array[VtFlatText] = []


func _compose() -> void:
	var backdrop := VtGradientBackdrop.new()
	backdrop.size = VtTokens.STAGE_SIZE
	backdrop.grid = _color_grid(BACKDROP)
	add_child(backdrop)
	var hex := VtHexField.new()
	hex.size = VtTokens.STAGE_SIZE
	hex.cell = PvLayout.BACKDROP_HEX_CELL
	hex.line_width = PvLayout.BACKDROP_HEX_LINE
	hex.color = VtTokens.COLOR_HEX_LINE
	hex.fade_x = PvLayout.BACKDROP_HEX_FADE
	add_child(hex)
	_intro = VtGradientBackdrop.new()
	_intro.size = VtTokens.STAGE_SIZE
	(_intro as VtGradientBackdrop).grid = _color_grid(BACKDROP_INTRO)
	add_child(_intro)

	_column_root = Control.new()
	_column_root.visible = false
	add_child(_column_root)
	_rail = VtSideRail.new()
	_rail.position = Vector2(PvLayout.RAIL_X, 0.0)
	_rail.length = 0.0
	_rail.indicator_opacity = 0.0
	_column_root.add_child(_rail)
	_column = VtConsoleColumn.new()
	_column.tag_texts = PackedStringArray(COLUMN_TAGS)
	_column_root.add_child(_column)
	_micro_top = Control.new()
	_column_root.add_child(_micro_top)
	_micro_bottom = Control.new()
	_column_root.add_child(_micro_bottom)

	_status_rig = Control.new()
	_status_rig.draw.connect(_draw_status_block)
	add_child(_status_rig)
	_status = VtFlatText.new()
	_status.text = STATUS_IDLE
	_status.style = VtTokens.STYLE_STATUS
	_status.position = PvLayout.STATUS_ANCHOR
	_status_rig.add_child(_status)

	for spec: Dictionary in DepartmentAct.load_all():
		_add_micro(_micro_top, spec["micro_top"], _micro_top_lines)
		_add_micro(_micro_bottom, spec["micro_bottom"], _micro_bottom_lines)


func _add_micro(parent: Control, rows: Array, lines: Array[VtFlatText]) -> void:
	for row: Array in rows:
		var line := VtFlatText.new()
		line.text = row[0]
		line.style = MICRO_COLOR_STYLE
		line.position = Vector2(row[1], row[2])
		line.reveal = 0.0
		line.modulate.a = MICRO_OPACITY
		parent.add_child(line)
		lines.append(line)


func _draw_status_block() -> void:
	_status_rig.draw_rect(PvLayout.STATUS_BLOCK, VtTokens.COLOR_INK_DEEP)


func _choreograph(motion: VtChoreography) -> void:
	motion.set_at(_intro, T_INTRO_OUT, {"visible": false})
	motion.set_at(_column_root, T_COLUMN_IN, {"visible": true})
	_status_rig.position.x = STATUS_SLIDE_FROM
	motion.ramp(_status_rig, ^"position:x", T_STATUS_SLIDE, STATUS_SLIDE_SEC, STATUS_SLIDE_FROM, 0.0)
	motion.keys(_rail, ^"length", T_RAIL_KEYS)
	_column.bar_open = 0.0
	motion.ramp(_column, ^"bar_open", T_BAR_IN, BAR_IN_SEC, 0.0, 1.0, VtChoreography.Ease.OUT_CUBIC)
	_column.dash_opacity = 0.0
	motion.set_at(_column, T_DASH_IN, {"dash_opacity": 1.0})
	_column.tag_opacity = 0.0
	motion.flicker(_column, T_TAGS_IN, VtTokens.FLICKER_IN, ^"tag_opacity")

	var line_at := 0
	var bottom_at := 0
	var blink_jobs: Array[Array] = []
	for spec: Dictionary in DepartmentAct.load_all():
		var rail_keys: Array = spec["rail_keys"]
		motion.set_at(_rail, rail_keys[0][0], {"indicator_opacity": 1.0})
		motion.keys(_rail, ^"indicator_y", rail_keys)

		# 状态行：旧字退格擦掉，新字打出来；退场时再擦掉，打回 SELECTING FILES
		var t_erase: float = spec["t_status_erase"]
		motion.ramp(_status, ^"reveal", t_erase, spec["t_status_type"] - t_erase, 1.0, 0.0)
		motion.switch_text(_status, spec["t_status_type"], spec["status"])
		var t_out: float = spec["t_status_out"]
		var status_text: String = spec["status"]
		motion.ramp(_status, ^"reveal", t_out, status_text.length() / STATUS_ERASE_CHARS_PER_SEC, 1.0, 0.0)
		motion.switch_text(_status, spec["t_status_idle"], STATUS_IDLE)

		motion.keys(_micro_top, ^"position:y", spec["micro_top_keys"])
		motion.keys(_micro_bottom, ^"position:y", spec["micro_bottom_keys"])
		var t_micro_out: float = spec["t_micro_out"]
		var top_lines: Array[VtFlatText] = []
		var top_durations := PackedFloat32Array()
		for row: Array in spec["micro_top"]:
			_animate_micro(motion, _micro_top_lines[line_at], row, t_micro_out)
			top_lines.append(_micro_top_lines[line_at])
			top_durations.append(row[4])
			line_at += 1
		blink_jobs.append([spec.get("column_blinks", []), top_lines, top_durations])
		for row: Array in spec["micro_bottom"]:
			_animate_micro(motion, _micro_bottom_lines[bottom_at], row, t_micro_out)
			bottom_at += 1

	# 黑条连闪两下，同时上面那段小字清掉重打。清掉哪几行要看别的轨道，所以放在最后
	var blink_sec := VtTokens.FLICKER_BLINK_TWICE.size() * VtTokens.BLINK_FLIP_SEC
	for job: Array in blink_jobs:
		for start: float in job[0]:
			motion.blink(_column, start, ^"head_tag_body_opacity")
			motion.wipe_retype(job[1], start, start + blink_sec, MICRO_RETYPE_STAGGER, job[2])


## 一行小字：到点打出来，到点清掉。row[5] 可选，这一行提前清掉（一科里滚完一轮、从头再打时用）
func _animate_micro(motion: VtChoreography, line: VtFlatText, row: Array, t_out: float) -> void:
	motion.ramp(line, ^"reveal", row[3], row[4], 0.0, 1.0)
	motion.set_at(line, row[5] if row.size() > 5 else t_out, {"visible": false})


## 带类型的常量数组不会转内层（R3 踩到的），这里转一下
func _color_grid(rows: Array) -> Array[PackedColorArray]:
	var grid: Array[PackedColorArray] = []
	for row: Array in rows:
		grid.append(PackedColorArray(row))
	return grid
