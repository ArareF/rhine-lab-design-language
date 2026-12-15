extends VtFlatLayer
## 53.48–88.4s 卡片上面的那层平面（docs/lab-notes/R3-index-founder.md）：字幕、科室卡、人物名牌、橙色点列。文案、位置、时间表都是这段原片量出来的，时间是原片的秒数。

const ASSETS := "res://assets/local/index_founder/"
## 最后一条字幕之前都是硬切
const CAPTIONS := [
	["萊茵生命總設十科", 53.72, 56.36],
	["以總轄構建科為首", 56.64, 61.08],
	["下設五個科研科與四個事務科", 61.08, 65.20],
	["總轄構件科, 萊茵生命的中樞科屬", 66.64, 72.20],
	["現任總轄克麗斯騰·萊特女士", 72.56, 74.24],
	["在取得特里蒙理工學院的高能物理博士學位後", 74.24, 77.08],
	["與塞雷婭女士共同創立萊茵生命", 77.08, 79.80],
	["並以其突出的才幹與執著的求知精神帶領著萊茵生命一路發展至今", 79.80, 87.08],
]

## 这几样都在慢慢漂（镜头缓慢推近）：67.0 起，时长 32s 的指数收敛，和剪影同一条曲线。[起点, 终点] 是外推的值
const T_DRIFT := 67.0
const DRIFT_SEC := 32.0

# ---- 科室卡 ----
const CARD_DRIFT_POSITION := [Vector2(570.2, 487.0), Vector2(435.2, 467.7)]
const CARD_DRIFT_SCALE := [0.755, 1.0336]
## 卡相对漂移点的偏移、尺寸、标签、点、字标
const CARD_OFFSET := Vector2(-15.5, -10.5)
const CARD_SIZE := Vector2(421.0, 301.0)
const CARD_BORDER := 2.0
const CARD_TAB_TEXT := "SECTION"
const CARD_TAB_RECT := Rect2(-160.5, -177.5, 172.0, 45.0)
const CARD_DOT_POSITION := Vector2(184.5, -128.5)
const CARD_DOT_RADIUS := 10.0
const CARD_MARK_SIZE := Vector2(341.0, 216.0)
const CARD_MARK_OFFSET := Vector2(-1.5, 10.0)
const CARD_INNER_SIZE := Vector2(100.0, 100.0)
const CARD_INNER_COLOR := Color(1.0, 1.0, 1.0, 0.1)
## 从一个小黑点长出来（S 形）
const T_CARD_IN := 69.08
const CARD_IN_SEC := 0.96
const CARD_IN_FROM := 0.03
## 字标晚一点从小长大
const T_CARD_MARK := 69.46
const CARD_MARK_SEC := 0.98
const CARD_MARK_FROM := 0.06
const T_CARD_INNER_OUT := 69.8
const CARD_INNER_OUT_SEC := 0.2
## 退场：往左放大、变虚
const T_CARD_OUT := 87.5
const CARD_OUT_SEC := 0.66
const CARD_OUT_POSITION := Vector2(-600.0, 455.0)
const CARD_OUT_SCALE := 2.0
const CARD_OUT_BLUR_KEYS := [[87.76, 0.0], [87.9, 2.5], [88.05, 8.0], [88.2, 16.0]]

# ---- 人物名牌 ----
const TAG_ROLE := "CO–FOUNDER/CONTROL"
const TAG_NAME := "KRISTEN WRIGHT"
const TAG_DEGREE_BOLD := "PHD"
const TAG_DEGREE := "IN PARTICLE PHYSICS"
const TAG_MARK_CAPTION := "RHINE-LAB"
const TAG_OFFSET := Vector2(-342.0, -49.0)
const TAG_DRIFT_POSITION := [Vector2(1574.6, 692.9), Vector2(1658.1, 714.3)]
const TAG_DRIFT_SCALE := [0.904, 1.0117]
## 进场：从右边滑进来，开头虚
const T_TAG_IN := 67.36
const TAG_IN_SEC := 0.9
const TAG_IN_FROM := 640.0
const TAG_IN_BLUR_KEYS := [[67.36, 8.0], [67.6, 4.0], [67.8, 0.0]]
## 退场
const T_TAG_OUT := 87.5
const TAG_OUT_SEC := 0.86
const TAG_OUT_POSITION := Vector2(2400.0, 830.0)
const TAG_OUT_SCALE := 1.35
const TAG_OUT_BLUR_KEYS := [[87.7, 0.0], [87.96, 3.0], [88.2, 12.0]]

# ---- 橙色点列 ----
const PAGER_OFFSET := Vector2(-62.0, 0.0)
const PAGER_DRIFT_POSITION := [Vector2(1643.7, 266.5), Vector2(1761.5, 219.4)]
const PAGER_DRIFT_SCALE := [0.862, 1.012]
const T_PAGER_IN := 68.5
const T_PAGER_OUT := 87.5
const PAGER_OUT_SEC := 0.6
const PAGER_OUT_POSITION := Vector2(2200.0, 60.0)
const PAGER_OUT_SCALE := 1.4

var _captions: Array[VtFlatText] = []
var _card_rig: Control
var _card_group: VtDefocusGroup
var _card: VtFloatTile
var _tag_rig: Control
var _tag_group: VtDefocusGroup
var _tag: VtNameTag
var _pager_rig: Control


func _compose() -> void:
	_compose_pager()
	_compose_card()
	_compose_tag()
	for entry: Array in CAPTIONS:
		var caption := VtFlatText.new()
		caption.text = entry[0]
		caption.style = VtTokens.STYLE_CAPTION
		caption.align = HORIZONTAL_ALIGNMENT_CENTER
		caption.position = PvLayout.CAPTION_ANCHOR
		caption.modulate.a = 0.0
		add_child(caption)
		_captions.append(caption)


func _compose_pager() -> void:
	_pager_rig = Control.new()
	_pager_rig.position = PAGER_DRIFT_POSITION[0]
	_pager_rig.modulate.a = 0.0
	add_child(_pager_rig)
	var pager := VtDotPager.new()
	pager.position = PAGER_OFFSET
	_pager_rig.add_child(pager)


func _compose_card() -> void:
	_card_rig = Control.new()
	_card_rig.position = CARD_DRIFT_POSITION[0]
	add_child(_card_rig)
	_card_group = VtDefocusGroup.new()
	_card_rig.add_child(_card_group)
	_card = VtFloatTile.new()
	_card.position = CARD_OFFSET
	_card.tile_size = CARD_SIZE
	_card.border_width = CARD_BORDER
	_card.fill_texture = VtImageSlot.load_texture(ASSETS + "dark_photo.png")
	_card.fill_color = Color.WHITE
	_card.inner_size = CARD_INNER_SIZE
	_card.inner_color = CARD_INNER_COLOR
	_card.tab_text = CARD_TAB_TEXT
	_card.tab_rect = CARD_TAB_RECT
	_card.dot_position = CARD_DOT_POSITION
	_card.dot_radius = CARD_DOT_RADIUS
	_card.mark_texture = VtImageSlot.load_texture(ASSETS + "mark_cmpt.png")
	_card.mark_size = CARD_MARK_SIZE
	_card.mark_offset = CARD_MARK_OFFSET
	_card.mark_scale = CARD_MARK_FROM
	_card.modulate.a = 0.0
	_card_group.add_child(_card)


func _compose_tag() -> void:
	_tag_rig = Control.new()
	_tag_rig.position = TAG_DRIFT_POSITION[0]
	add_child(_tag_rig)
	_tag_group = VtDefocusGroup.new()
	_tag_rig.add_child(_tag_group)
	_tag = VtNameTag.new()
	_tag.position = TAG_OFFSET
	_tag.role = TAG_ROLE
	_tag.person = TAG_NAME
	_tag.degree_bold = TAG_DEGREE_BOLD
	_tag.degree = TAG_DEGREE
	_tag.mark_caption = TAG_MARK_CAPTION
	_tag.mark_texture = VtImageSlot.load_texture(ASSETS + "infinity.png")
	_tag.modulate.a = 0.0
	_tag_group.add_child(_tag)


func _choreograph(motion: VtChoreography) -> void:
	for i in CAPTIONS.size():
		motion.set_at(_captions[i], CAPTIONS[i][1], {"modulate:a": 1.0})
		motion.set_at(_captions[i], CAPTIONS[i][2], {"modulate:a": 0.0})
	_drift(motion, _card_rig, CARD_DRIFT_POSITION, CARD_DRIFT_SCALE)
	_drift(motion, _tag_rig, TAG_DRIFT_POSITION, TAG_DRIFT_SCALE)
	_drift(motion, _pager_rig, PAGER_DRIFT_POSITION, PAGER_DRIFT_SCALE)

	# 科室卡
	motion.set_at(_card, T_CARD_IN, {"modulate:a": 1.0})
	motion.ramp(_card, ^"scale", T_CARD_IN, CARD_IN_SEC, Vector2.ONE * CARD_IN_FROM, Vector2.ONE, VtChoreography.Ease.IN_OUT_CUBIC)
	motion.ramp(_card, ^"mark_scale", T_CARD_MARK, CARD_MARK_SEC, CARD_MARK_FROM, 1.0, VtChoreography.Ease.IN_OUT_CUBIC)
	motion.ramp(_card, ^"inner_opacity", T_CARD_INNER_OUT, CARD_INNER_OUT_SEC, 1.0, 0.0)
	motion.ramp(_card_rig, ^"position", T_CARD_OUT, CARD_OUT_SEC, CARD_DRIFT_POSITION[1], CARD_OUT_POSITION, VtChoreography.Ease.IN_CUBIC)
	motion.ramp(_card_rig, ^"scale", T_CARD_OUT, CARD_OUT_SEC, Vector2.ONE * CARD_DRIFT_SCALE[1], Vector2.ONE * CARD_OUT_SCALE, VtChoreography.Ease.IN_CUBIC)
	motion.keys(_card_group, ^"blur", CARD_OUT_BLUR_KEYS)

	# 人物名牌
	motion.set_at(_tag, T_TAG_IN, {"modulate:a": 1.0})
	motion.ramp(_tag_group, ^"position:x", T_TAG_IN, TAG_IN_SEC, TAG_IN_FROM, 0.0, VtChoreography.Ease.OUT_EXPO)
	var blur_keys: Array = []
	blur_keys.append_array(TAG_IN_BLUR_KEYS)
	blur_keys.append_array(TAG_OUT_BLUR_KEYS)
	motion.keys(_tag_group, ^"blur", blur_keys)
	motion.ramp(_tag_rig, ^"position", T_TAG_OUT, TAG_OUT_SEC, TAG_DRIFT_POSITION[1], TAG_OUT_POSITION, VtChoreography.Ease.IN_CUBIC)
	motion.ramp(_tag_rig, ^"scale", T_TAG_OUT, TAG_OUT_SEC, Vector2.ONE * TAG_DRIFT_SCALE[1], Vector2.ONE * TAG_OUT_SCALE, VtChoreography.Ease.IN_CUBIC)

	# 点列
	motion.flicker(_pager_rig, T_PAGER_IN, VtTokens.FLICKER_IN)
	motion.ramp(_pager_rig, ^"position", T_PAGER_OUT, PAGER_OUT_SEC, PAGER_DRIFT_POSITION[1], PAGER_OUT_POSITION, VtChoreography.Ease.IN_CUBIC)
	motion.ramp(_pager_rig, ^"scale", T_PAGER_OUT, PAGER_OUT_SEC, Vector2.ONE * PAGER_DRIFT_SCALE[1], Vector2.ONE * PAGER_OUT_SCALE, VtChoreography.Ease.IN_CUBIC)


func _drift(motion: VtChoreography, rig: Control, positions: Array, scales: Array) -> void:
	motion.ramp(rig, ^"position", T_DRIFT, DRIFT_SEC, positions[0], positions[1], VtChoreography.Ease.OUT_EXPO)
	motion.ramp(rig, ^"scale", T_DRIFT, DRIFT_SEC, Vector2.ONE * float(scales[0]), Vector2.ONE * float(scales[1]), VtChoreography.Ease.OUT_EXPO)
