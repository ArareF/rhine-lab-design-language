extends RefCounted
## 第五科 SCIEN 的全部数据（182.08–202.84s，docs/lab-notes/R4-scien.md）。写法和 nrg.gd 一样：时间是原片秒数，印刷的位置是原片屏幕像素，在 ref 那一刻量的。没有主任卡，不写 pane_*。
## 201.1 起原片叠化到无限环，这里不做叠化：面板、方块、卡片一直留到 202.84，串联时盖上去。

const REF := 192.2
const INK := Color("#1D2422")
const WHITE := Color(0.98, 0.98, 0.97, 1.0)
const PALE := Color(0.97, 0.97, 0.96, 0.75)
const SOFT_WHITE := Color(0.99, 0.99, 0.985, 0.92)
const GRAY_TEXT := Color("#3E3F3D")
const FAINT_TEXT := Color(0.6, 0.61, 0.6, 0.9)
const SHADOW := Color(0.2, 0.18, 0.16, 0.26)
const CLEAR := Color(0.0, 0.0, 0.0, 0.0)
const GHOST := Color(0.6, 0.6, 0.58, 0.42)
const ORANGE_DOT := Color(0.98, 0.76, 0.5, 0.5)
const LINE_INK := Color("#2A2C2C")
const BAR_LINE := Color("#5C5E5C")
const BAR_FILL := Color("#545654")

const SHADOW_FLOAT := {"offset": Vector2(8.0, 12.0), "blur": 12.0, "color": SHADOW}

## 地面坐标四角：188.0s 网格的屏幕点（左上、右上、右下、左下），物体的 z
const GROUND_Z := 0.75

## 标题闪两下才定（量的）
const TITLE_FLICK := [[185.44, 0.0], [185.48, 1.0], [185.92, 1.0], [185.96, 0.0], [186.28, 0.0], [186.32, 1.0]]
## 标题慢慢转、横向收：绕下面很远的一个点（屏幕 1319,1549），每秒转 0.648°、横向缩 1.05%（拟合 185.6–200.8 的两个角，残差约 2 px）
const TITLE_ROTATION := [[185.3, 0.0780], [202.84, -0.1203]]
const TITLE_SCALE := [[185.3, Vector2(1.0726, 1.0)], [202.84, Vector2(0.888, 1.0)]]

const DATA := {
	"id": "scien",
	"t_start": 182.08,
	"t_end": 202.84,
	# 面板的推近：192.2 是 1 倍（右边缘 185s 1866、193s 1885、201s 1901，每秒 2.19 px）
	"drift_ref": REF,
	"drift_per_sec": 0.0022,

	# ---- 科室方块：左边缘的 x（量的）----
	"tile_image": "tile_scien.png",
	"tile_keys": [
		[182.08, 1930.0], [182.12, 1790.0], [182.16, 1641.0], [182.2, 1545.0], [182.24, 1481.0], [182.28, 1436.0], [182.32, 1405.0], [182.36, 1385.0], [182.4, 1372.0], [182.44, 1366.0], [182.48, 1365.0], [183.04, 1365.0],
		[183.08, 1261.0], [183.12, 979.0], [183.16, 754.0], [183.2, 617.0], [183.24, 526.0], [183.28, 460.0], [183.32, 413.0], [183.36, 381.0], [183.4, 361.0], [183.44, 351.0], [183.48, 348.0], [201.32, 261.0], [202.84, 253.6],
	],

	# ---- 左栏 ----
	"status": "SCIENTIFIC INVESTIGATION SECTION",
	"t_status_erase": 183.2,
	"t_status_type": 183.3,
	"t_status_out": 202.84,
	"t_status_idle": 202.88,
	# 第一个关键帧写上一科结束时的值（从原片量的 182.04 约 697，串三科时核对）。走到方块、卡片后面的几段是按前后速度插的
	"rail_keys": [
		[182.04, 697.0], [182.4, 704.0], [182.8, 708.0], [183.2, 712.0], [183.6, 712.0], [184.4, 702.0], [186.8, 394.0], [187.2, 360.0], [187.6, 326.0], [188.0, 298.0], [188.4, 274.0], [188.8, 254.0], [189.2, 238.0], [189.6, 224.0], [190.0, 216.0], [190.4, 208.0], [190.8, 206.0], [191.2, 204.0], [191.6, 226.0], [192.0, 270.0], [192.4, 324.0], [192.8, 382.0], [194.6, 620.0], [196.4, 696.0], [196.8, 704.0], [197.2, 708.0], [198.0, 712.0], [198.8, 700.0], [199.6, 606.0], [200.0, 554.0], [201.6, 396.0], [202.84, 290.0],
	],
	# [字, x, 这段里的 y 偏移, 打字的时刻, 时长, 提前清掉的时刻（可选）]。一段滚到上面，186.9 从头再打
	"micro_top": [
		["COLOMBIA'S LARGEST DIGITAL COLLECTION OF CLINICAL RECORDS,", 63.0, 0.0, 182.08, 0.3, 186.88],
		["BIOLOGICAL INFORMATION AND UP-TO-DATE RESEARCH PROJECTS", 63.0, 7.0, 182.1, 0.3, 186.88],
		["ALL VISUALIZED THROUGH INTERACTIVE TOOLS", 63.0, 14.0, 182.12, 0.3, 186.88],
		["COLOMBIA'S LARGEST DIGITAL COLLECTION OF CLINICAL RECORDS,", 63.0, 0.0, 186.9, 0.8],
		["BIOLOGICAL INFORMATION AND UP-TO-DATE RESEARCH PROJECTS", 63.0, 7.0, 187.5, 0.8],
		["ALL VISUALIZED THROUGH INTERACTIVE TOOLS", 63.0, 14.0, 188.1, 0.6],
		["COLOMBIA'S LARGEST DIGITAL COLLECTION OF CLINICAL RECORDS,", 63.0, 38.0, 194.5, 1.0],
		["BIOLOGICAL INFORMATION AND UP-TO-DATE RESEARCH PROJECTS", 63.0, 45.0, 195.4, 1.0],
	],
	"micro_top_keys": [[182.08, 520.0], [186.88, 436.0], [186.92, 562.0], [193.0, 457.0], [195.0, 440.0], [202.84, 430.0]],
	"micro_bottom": [
		["SEARCHING", 60.0, 0.0, 182.08, 0.3],
		["READING [RHINE LAB SCIENTIFIC RESEARCH SECTIONS]", 60.0, 7.0, 182.4, 1.0],
		["VISUALIZING, PLEASE WAIT", 60.0, 14.0, 183.6, 0.6],
		["WELCOME TO [COMPONENTS CONTROL SECTION]", 60.0, 21.0, 190.5, 0.8],
		["PLEASE NOTE THAT ONLY GENERAL ACCESS", 60.0, 28.0, 198.0, 0.8],
	],
	"micro_bottom_keys": [[182.08, 737.0], [190.0, 737.0], [198.0, 750.0], [202.84, 750.0]],
	"t_micro_out": 202.88,
	# 左栏上面那个黑条连闪两下的时刻（原片逐帧量的，相位都是 灭 亮 灭 亮、每 0.12s 翻一次），同时下面的小字清掉重打
	"column_blinks": [184.92, 188.88, 190.0, 195.36, 199.52],

	# ---- 卡片：这一科不传送（187.6、192.2、197.4 的卡片差不到 1.3 级，只有姿势来回）----
	"chain_waves": [[183.2, 1.2, 1.0], [185.2, 1.2, 0.0], [188.7, 1.3, 1.0], [190.5, 1.4, 0.0], [193.5, 1.2, 1.0], [195.3, 1.4, 0.0], [198.5, 1.2, 1.0], [200.5, 1.2, 0.0]],
	"chain_scroll": [[182.04, 73.0], [202.84, 73.0]],

	# ---- 面板 ----
	"t_stack_in": 183.6,
	"stack_in_sec": 0.72,
	# 没有退场：叠化留给串联，时间到了才藏
	"t_stack_out": 202.84,
	"stack_out_sec": 0.04,
	"t_object_out": 202.84,
	"object_out_sec": 0.04,

	# ---- 物体：地形图 ----
	"object_script": "res://lab/departments/object_scien.gd",
	"object_ref": 188.0,
	"object_config": {
		"priority": 2,
		"screen_points": {
			"corner_tl": [Vector2(1117.0, 537.0), GROUND_Z],
			"corner_tr": [Vector2(1610.0, 552.0), GROUND_Z],
			"corner_br": [Vector2(1599.0, 815.0), GROUND_Z],
			"corner_bl": [Vector2(1085.0, 775.0), GROUND_Z],
			# 切面走的高度：只用 y
			"reveal_top": [Vector2(1360.0, 500.0), GROUND_Z],
			"reveal_bottom": [Vector2(1360.0, 860.0), GROUND_Z],
		},
		# 切面上方发白的一段（局部单位，约 84 px）
		"band_height": 1.0,
		# 本地图集（从原片抠的，tools/r4_scien_stain.py 生成）。没有这个文件就走着色器里的程序噪声
		"atlas": "res://assets/local/departments/stain_scien.png",
		"atlas_keys": 7,
		"atlas_reach": 1.1,
		# 针的大小（世界单位）：屏幕上约 50×66 px
		"pin_size": Vector2(0.6, 0.78),
	},
	"t_object_reveal": 184.76,
	"object_reveal_sec": 0.42,
	# 地面转角：每秒一格矫正后量的。188 以后每秒 17.6°，很匀；前面快一点
	"object_spin_keys": [[184.7, 64.0], [185.4, 50.0], [186.0, 37.0], [187.0, 17.0], [188.0, -0.5], [201.0, -229.0], [202.84, -261.4]],
	"object_keys": {
		# 图集每一格对应的时刻（见 tools/r4_scien_stain.py 的 KEY_TIMES）
		"key_pos": [[185.6, 0.0], [187.2, 1.0], [189.0, 2.0], [191.5, 3.0], [194.0, 4.0], [197.0, 5.0], [199.6, 6.0]],
		"ring_main_open": [[186.2, 0.0], [186.24, 0.35], [186.28, 0.61], [186.32, 0.74], [186.4, 0.84], [186.52, 0.93], [186.7, 0.98], [187.0, 1.0]],
		"ring_rest_open": [[186.7, 0.0], [186.85, 0.6], [187.0, 0.85], [187.3, 1.0]],
		"pin_opacity": [[194.2, 0.0], [194.4, 0.25], [194.6, 0.48], [194.96, 0.72], [195.24, 1.0]],
		"ripple_open": [[194.5, 0.0], [194.76, 0.7], [195.2, 1.0]],
		"tone": [[185.3, 0.55], [188.0, 0.62], [190.0, 0.9], [191.5, 1.0]],
		"flash": [[184.76, 1.0], [185.0, 0.95], [185.08, 0.6], [185.2, 0.12], [185.32, 0.0]],
		# 针尖在地面坐标里的位置（量的，相对地面还在滑）
		"pin_ground": [[194.2, Vector2(0.3, -0.12)], [195.2, Vector2(0.264, -0.096)], [197.0, Vector2(0.243, 0.0)], [198.2, Vector2(0.19, 0.027)], [199.4, Vector2(0.108, 0.0)], [200.6, Vector2(0.049, -0.043)], [202.84, Vector2(-0.04, -0.1)]],
	},

	# ---- 字幕 ----
	"captions": [
		["科學考察科", 182.12, 184.56],
		["萊茵生命擴大其認知版圖的觸角", 184.56, 188.08],
		["熱愛冒險的考察科成員穿越文明邊界", 188.36, 191.24],
		["將更多未知的自然知識烙入泰拉社會", 191.24, 194.36],
		["目前, 考察科已在薩米北方的冰原等設有固定科考站", 194.64, 199.92],
		["除以上五大科研科", 200.6, 202.84],
	],

	# ---- 印刷 ----
	"prints": [
		# 玻璃板上的螺丝孔，左上还有一圈错开的白影
		{"kind": "rings", "sheet": "front", "group": "always", "at": Vector2(897.0, 212.0), "radius": 13.0, "line": 4.0, "count": 1, "spacing": 0.0, "color": Color(0.62, 0.62, 0.6, 0.6), "dim": Color(0.62, 0.62, 0.6, 0.6)},
		{"kind": "rings", "sheet": "front", "group": "always", "at": Vector2(881.0, 196.0), "radius": 12.0, "line": 3.0, "count": 1, "spacing": 0.0, "color": Color(1.0, 1.0, 1.0, 0.55), "dim": Color(1.0, 1.0, 1.0, 0.3)},

		# 面板上几个模糊的橙点、地形图左下模糊的灰条
		{"kind": "box", "sheet": "front", "group": "object", "from": Vector2(1686.0, 172.0), "to": Vector2(1704.0, 188.0), "fill": ORANGE_DOT, "blur": 5.0, "fade": [185.3, 0.3]},
		{"kind": "box", "sheet": "front", "group": "object", "from": Vector2(909.0, 367.0), "to": Vector2(925.0, 383.0), "fill": ORANGE_DOT, "blur": 5.0, "fade": [185.3, 0.3]},
		{"kind": "box", "sheet": "front", "group": "object", "from": Vector2(1786.0, 555.0), "to": Vector2(1804.0, 571.0), "fill": ORANGE_DOT, "blur": 5.0, "fade": [185.3, 0.3]},
		{"kind": "box", "sheet": "front", "group": "object", "from": Vector2(1038.0, 872.0), "to": Vector2(1054.0, 892.0), "fill": ORANGE_DOT, "blur": 4.0, "fade": [185.3, 0.3]},
		{"kind": "box", "sheet": "front", "group": "object", "from": Vector2(1005.0, 758.0), "to": Vector2(1128.0, 768.0), "h": 30.0, "fill": GHOST, "blur": 5.0, "fade": [185.12, 0.3]},

		# 后面模糊的大字（橙）
		{"kind": "box", "sheet": "front", "group": "object", "from": Vector2(1232.0, 322.0), "to": Vector2(1592.0, 305.0), "h": 62.0, "fill": Color(0.99, 0.84, 0.66, 0.5), "text": "EVOLUTION", "style": &"name", "font": 65.0, "text_at": Vector2(26.0, 52.0), "color": Color(0.99, 0.91, 0.8, 0.4), "blur": 5.0, "show": 185.32},

		# 标题：斜放的 NORTHERN SAMI、黑白斜纹条（原片抠的，整块是一张图）
		{"kind": "group", "sheet": "front", "group": "object", "at": REF, "pivot": Vector2(1319.0, 1549.0), "keys": {"modulate:a": TITLE_FLICK, "rotation": TITLE_ROTATION, "scale": TITLE_SCALE}, "children": [
			{"kind": "image", "from": Vector2(955.0, 330.0), "to": Vector2(1305.0, 540.0), "image": "title_scien.png"},
		]},

		# 右上角两条

		# SECTION PROFILE
		{"kind": "box", "sheet": "front", "group": "object", "from": Vector2(865.0, 270.0), "to": Vector2(1178.0, 270.0), "h": 27.0, "fill": SOFT_WHITE, "text": "SECTION  PROFILE", "style": &"role", "font": 15.0, "text_at": Vector2(35.0, 13.0), "color": GRAY_TEXT, "open_x": [[186.2, 0.6, 0.0, 1.0]], "type": [186.2, 0.3], "shadow": SHADOW_FLOAT},

		# 括号从中间张开，中间的斜纹块从一个小点长大

		# 左下一摞小条，从右边飞进来
		{"kind": "box", "sheet": "front", "group": "object", "from": Vector2(952.0, 673.0), "to": Vector2(992.0, 678.0), "h": 10.0, "fill": GHOST, "blur": 2.5, "fade": [187.8, 0.3]},
		{"kind": "box", "sheet": "front", "group": "object", "from": Vector2(952.0, 692.0), "to": Vector2(966.0, 694.0), "h": 10.0, "fill": GHOST, "blur": 2.5, "fade": [187.8, 0.3]},
		{"kind": "box", "sheet": "front", "group": "object", "from": Vector2(952.0, 730.0), "to": Vector2(992.0, 734.0), "h": 11.0, "fill": GHOST, "blur": 2.5, "fade": [187.8, 0.3]},
		{"kind": "box", "sheet": "front", "group": "object", "from": Vector2(869.0, 633.0), "to": Vector2(950.0, 638.0), "h": 12.0, "fill": WHITE, "text": "DATA", "style": &"role", "font": 10.0, "text_at": Vector2(4.0, 10.0), "color": FAINT_TEXT, "slide": [187.52, 0.36, Vector2(240.0, 0.0)]},
		{"kind": "box", "sheet": "front", "group": "object", "from": Vector2(882.0, 652.0), "to": Vector2(896.0, 653.0), "h": 11.0, "fill": GHOST, "slide": [187.56, 0.36, Vector2(240.0, 0.0)]},
		{"kind": "box", "sheet": "front", "group": "object", "from": Vector2(897.0, 653.0), "to": Vector2(978.0, 658.0), "h": 11.0, "fill": PALE, "slide": [187.56, 0.36, Vector2(240.0, 0.0)]},
		{"kind": "box", "sheet": "front", "group": "object", "from": Vector2(869.0, 668.0), "to": Vector2(950.0, 673.0), "h": 12.0, "fill": WHITE, "text": "DATA", "style": &"role", "font": 10.0, "text_at": Vector2(4.0, 10.0), "color": FAINT_TEXT, "slide": [187.6, 0.36, Vector2(240.0, 0.0)]},
		{"kind": "box", "sheet": "front", "group": "object", "from": Vector2(868.0, 687.0), "to": Vector2(950.0, 692.0), "h": 13.0, "fill": Color("#C6EA52"), "text": "VISUALIZED", "style": &"role", "font": 10.0, "text_at": Vector2(4.0, 10.0), "color": Color(1.0, 1.0, 1.0, 0.75), "slide": [187.64, 0.36, Vector2(240.0, 0.0)]},
		{"kind": "box", "sheet": "front", "group": "object", "from": Vector2(882.0, 706.0), "to": Vector2(896.0, 707.0), "h": 12.0, "fill": GHOST, "slide": [187.68, 0.36, Vector2(240.0, 0.0)]},
		{"kind": "box", "sheet": "front", "group": "object", "from": Vector2(897.0, 706.0), "to": Vector2(980.0, 711.0), "h": 13.0, "fill": PALE, "slide": [187.68, 0.36, Vector2(240.0, 0.0)]},
		{"kind": "box", "sheet": "front", "group": "object", "from": Vector2(868.0, 725.0), "to": Vector2(951.0, 730.0), "h": 13.0, "fill": INK, "text": "VISUALIZED", "style": &"role", "font": 10.0, "text_at": Vector2(4.0, 10.0), "color": WHITE, "slide": [187.72, 0.36, Vector2(240.0, 0.0)]},
		{"kind": "box", "sheet": "front", "group": "object", "from": Vector2(882.0, 743.0), "to": Vector2(965.0, 747.0), "h": 13.0, "fill": GHOST, "blur": 2.5, "fade": [187.9, 0.3]},

		# 下面一行小字和它模糊的影子
		{"kind": "box", "sheet": "front", "group": "object", "from": Vector2(860.0, 833.0), "to": Vector2(866.0, 840.0), "fill": INK, "flick": 187.52},
		{"kind": "box", "sheet": "front", "group": "object", "from": Vector2(869.0, 832.0), "to": Vector2(1100.0, 866.0), "fill": CLEAR, "text": "SCIENTIFIC INVESTIGATION SECTION", "style": &"name", "font": 14.5, "text_at": Vector2(0.0, 14.0), "color": INK, "type": [187.52, 0.06]},
		{"kind": "box", "sheet": "front", "group": "object", "from": Vector2(880.0, 852.0), "to": Vector2(1100.0, 885.0), "fill": CLEAR, "text": "SCIENTIFIC INVESTIGATION SECTION", "style": &"name", "font": 14.5, "text_at": Vector2(0.0, 13.0), "color": Color(0.6, 0.6, 0.6, 0.4), "blur": 1.5, "fade": [187.72, 0.3]},

		# 右下两根进度条：框从右边展开，里面的长度一直在慢慢涨（量的）
		# 右边这几块比面板放大得快：绕屏幕 (1010,540) 在面板的推近之外再每秒放大 0.5%（量的：框和进度条 192→201s 宽度涨 6.5%，左边的小条不动）
		{"kind": "group", "sheet": "front", "group": "object", "at": REF, "pivot": Vector2(1010.0, 540.0), "keys": {"scale": [[185.0, Vector2(0.964, 0.964)], [202.84, Vector2(1.0532, 1.0532)]]}, "children": [
			{"kind": "box", "from": Vector2(1581.0, 219.0), "to": Vector2(1802.0, 208.0), "h": 26.0, "fill": Color("#555755"), "outline": 2.5, "text": "THE RESEARCH CONTENTS", "style": &"name", "font": 14.0, "text_at": Vector2(19.0, 19.0), "color": Color("#5A5C5A"), "open_x": [[185.6, 0.34, 0.0, 1.0]], "from_right": true, "type": [185.72, 0.3]},
			{"kind": "box", "from": Vector2(1581.0, 261.0), "to": Vector2(1802.0, 250.0), "h": 26.0, "fill": Color("#747674"), "text": "RHINE LAB.LLC.", "style": &"name", "font": 24.0, "text_at": Vector2(17.0, 22.0), "color": WHITE, "open_x": [[185.6, 0.34, 0.0, 1.0]], "from_right": true, "type": [185.72, 0.3]},
			{"kind": "stroke", "path": [Vector2(1650.0, 337.0), Vector2(1636.0, 338.0), Vector2(1636.0, 392.0), Vector2(1650.0, 392.0)], "width": 2.6, "color": LINE_INK, "slide": [187.56, 0.36, Vector2(120.0, 0.0)]},
			{"kind": "stroke", "path": [Vector2(1782.0, 333.0), Vector2(1797.0, 332.0), Vector2(1797.0, 388.0), Vector2(1782.0, 389.0)], "width": 2.6, "color": LINE_INK, "slide": [187.56, 0.36, Vector2(-120.0, 0.0)]},
			{"kind": "box", "from": Vector2(1521.0, 794.0), "to": Vector2(1743.0, 807.0), "h": 16.0, "fill": BAR_LINE, "outline": 2.8, "open_x": [[187.56, 0.5, 0.0, 1.0]], "from_right": true},
			{"kind": "box", "from": Vector2(1521.0, 820.0), "to": Vector2(1743.0, 833.0), "h": 16.0, "fill": BAR_LINE, "outline": 2.8, "open_x": [[187.62, 0.5, 0.0, 1.0]], "from_right": true},
			{"kind": "box", "from": Vector2(1521.0, 794.0), "to": Vector2(1743.0, 807.0), "h": 16.0, "fill": BAR_FILL, "keys": {"open_x": [[187.9, 0.0], [192.0, 0.14], [198.0, 0.32], [201.0, 0.42], [202.84, 0.48]]}},
			{"kind": "box", "from": Vector2(1521.0, 820.0), "to": Vector2(1743.0, 833.0), "h": 16.0, "fill": BAR_FILL, "keys": {"open_x": [[187.9, 0.0], [192.0, 0.11], [198.0, 0.25], [201.0, 0.31], [202.84, 0.35]]}},
			{"kind": "group", "at": REF, "pivot": Vector2(1715.0, 363.0), "keys": {"scale": [[187.96, Vector2(0.2, 0.2)], [188.4, Vector2.ONE]]}, "show": 187.96, "children": [
				{"kind": "hatch", "from": Vector2(1687.0, 337.0), "to": Vector2(1743.0, 336.0), "h": 52.0, "color": Color("#1E1F1F"), "spacing": 10.5, "width": 5.0},
			]},
		]},

	],
}
