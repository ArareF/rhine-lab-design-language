extends RefCounted
## 第四科 ECO 的全部数据（161.52–182.08s，docs/lab-notes/R4-eco.md）。写法和 nrg.gd 一样：时间是原片秒数，印刷的位置是原片屏幕像素，在 ref 那一刻量的。

const REF_OBJECT := 167.0
const REF_DIRECTOR := 178.0
const INK := Color("#1D2422")
const WHITE := Color(0.98, 0.98, 0.97, 1.0)
const PALE := Color(0.97, 0.97, 0.96, 0.55)
const SOFT_WHITE := Color(0.99, 0.99, 0.985, 0.92)
const GRAY_TEXT := Color("#3E3F3D")
const FAINT_TEXT := Color(0.55, 0.56, 0.55, 0.9)
const SHADOW := Color(0.2, 0.18, 0.16, 0.26)
const CLEAR := Color(0.0, 0.0, 0.0, 0.0)
## 原片约 #FAA03C。film_finish 显示值过 0.85 就开始往白走（高光去饱和），这么亮的橙色出来是肉色，所以峰值压到 0.87（线性）
const SUN_ORANGE := Color("#F09A38")
const SUN_SHADOW := Color(0.45, 0.4, 0.34, 0.3)
const LEAD_DARK := Color("#34383A")
## 引线两头的白圈
const HALO := Color(1.0, 1.0, 1.0, 0.45)
const HALO_RING := Color(1.0, 1.0, 1.0, 0.28)
const WAVE_INK := Color("#26292A")
## 波纹符号的三根线（167.0 量的）：163.28 起整根淡进来（三根同时，快起慢收，按线的深浅逐帧量的），先是直线；164.18 起振幅长出来（0.66s 到 5.4px），之后波一直往右走。
## 三根线同相；波长 76px，每秒往右 43.3px（164.24–168.0 逐帧拟合正弦，每帧误差 0.2px 内）；167.0 时有一个波峰在 x = 1621.5
## 不透明度是按线的深浅反推的：印刷在浮层上，不透明度和画出来的深浅不是线性的（0.5 只有满深的约 15%）
const WAVE_FADE_KEYS := {"modulate:a": [[163.24, 0.0], [163.28, 0.1], [163.32, 0.56], [163.36, 0.75], [163.4, 0.81], [163.44, 0.87], [163.48, 0.93], [163.56, 0.97], [163.64, 0.98], [163.84, 1.0]]}
const WAVE := {"length": 76.0, "amp": [[164.18, 0.0], [164.72, 5.0], [164.84, 5.4]], "crest": [167.0, 1621.5], "speed": 43.3, "until": 168.44}

const SHADOW_FLOAT := {"offset": Vector2(8.0, 12.0), "blur": 12.0, "color": SHADOW}

## 面板的推近（右边缘 164s 1870、181s 1913，每秒 2.53 px）
const DRIFT_REF := 169.2
const DRIFT_PER_SEC := 0.0024

const DATA := {
	"id": "eco",
	"t_start": 161.52,
	"t_end": 182.08,
	"drift_ref": DRIFT_REF,
	"drift_per_sec": DRIFT_PER_SEC,

	# ---- 科室方块：左边缘的 x（量的；急滑的时候左边缘有拖影，按右边缘减 398）----
	"tile_image": "tile_eco.png",
	"tile_keys": [
		[161.52, 1900.0], [161.56, 1784.0], [161.6, 1640.0], [161.64, 1550.0], [161.68, 1482.0], [161.72, 1437.0], [161.76, 1406.0], [161.8, 1385.0], [161.84, 1372.0], [161.88, 1366.0], [161.92, 1365.0], [162.5, 1362.0],
		[162.52, 1275.0], [162.56, 985.0], [162.6, 759.0], [162.64, 620.0], [162.68, 527.0], [162.72, 461.0], [162.76, 415.0], [162.8, 383.0], [162.84, 363.0], [162.88, 351.0], [162.92, 348.0], [181.32, 242.0],
		[181.4, 227.0], [181.44, 170.0], [181.48, 54.0], [181.52, -150.0], [181.56, -420.0],
	],

	# ---- 左栏 ----
	"status": "ECOLOGICAL SECTION",
	"t_status_erase": 162.56,
	"t_status_type": 162.7,
	"t_status_out": 181.28,
	"t_status_idle": 181.64,
	# 第一个关键帧是上一科结束时的值（原片量的，161.2 是 280、161.6 是 334）。走到方块后面的两段（162.8–165.6、168.4–170.2）量不到，按前后的速度插
	"rail_keys": [
		[161.52, 323.0], [162.0, 390.0], [162.4, 442.0], [163.2, 548.0], [164.0, 640.0], [165.0, 690.0], [166.0, 704.0], [166.4, 708.0], [166.8, 710.0], [167.2, 712.0], [167.6, 706.0], [168.0, 698.0], [168.6, 620.0], [169.4, 510.0], [170.0, 430.0], [170.4, 400.0], [170.8, 372.0], [171.2, 340.0], [171.6, 312.0], [172.0, 288.0], [172.4, 266.0], [172.8, 248.0], [173.2, 234.0], [173.6, 224.0], [174.0, 216.0], [174.4, 210.0], [174.8, 206.0], [175.2, 204.0], [175.6, 214.0], [176.0, 242.0], [176.4, 284.0], [176.8, 328.0], [177.2, 374.0], [178.5, 540.0], [180.0, 680.0], [181.6, 686.0], [182.04, 697.0],
	],
	# [字, x, 第一次出现的时刻, 打字的时长, 提前清掉的时刻（可选）]。一段滚到上面就从头再打一遍
	"micro_top": [
		["COLOMBIA'S LARGEST DIGITAL COLLECTION OF CLINICAL RECORDS,", 63.0, 0.0, 161.6, 0.6, 170.2],
		["BIOLOGICAL INFORMATION AND UP-TO-DATE RESEARCH PROJECTS", 63.0, 7.0, 161.9, 0.6, 170.2],
		["ALL VISUALIZED THROUGH INTERACTIVE TOOLS", 63.0, 14.0, 162.2, 0.5, 170.2],
		["COLOMBIA'S LARGEST DIGITAL COLLECTION OF CLINICAL RECORDS,", 63.0, 55.0, 161.8, 1.0, 170.2],
		["BIOLOGICAL INFORMATION AND UP-TO-DATE RESEARCH PROJECTS", 63.0, 62.0, 163.4, 1.0, 170.2],
		["ALL VISUALIZED THROUGH INTERACTIVE TOOLS", 63.0, 69.0, 164.4, 0.8, 170.2],
		["COLOMBIA'S LARGEST DIGITAL COLLECTION OF CLINICAL RECORDS,", 63.0, 0.0, 170.2, 0.6],
		["BIOLOGICAL INFORMATION AND UP-TO-DATE RESEARCH PROJECTS", 63.0, 7.0, 170.7, 0.6],
		["ALL VISUALIZED THROUGH INTERACTIVE TOOLS", 63.0, 14.0, 171.2, 0.6],
		["COLOMBIA'S LARGEST DIGITAL COLLECTION OF CLINICAL RECORDS,", 63.0, 55.0, 171.8, 1.0],
		["BIOLOGICAL INFORMATION AND UP-TO-DATE RESEARCH PROJECTS", 63.0, 62.0, 172.8, 1.0],
		["ALL VISUALIZED THROUGH INTERACTIVE TOOLS", 63.0, 69.0, 173.8, 0.8],
	],
	"micro_top_keys": [[161.52, 460.0], [165.0, 438.0], [170.16, 420.0], [170.2, 540.0], [176.0, 470.0], [182.08, 420.0]],
	"micro_bottom": [
		["SEARCHING", 60.0, 0.0, 161.6, 0.3],
		["READING [RHINE LAB SCIENTIFIC RESEARCH SECTIONS]", 60.0, 7.0, 161.9, 1.0],
		["VISUALIZING, PLEASE WAIT", 60.0, 14.0, 163.2, 0.6],
		["WELCOME TO [COMPONENTS CONTROL SECTION]", 60.0, 21.0, 165.8, 0.8],
		["PLEASE NOTE THAT ONLY GENERAL ACCESS", 60.0, 28.0, 168.6, 0.8],
	],
	"micro_bottom_keys": [[161.52, 750.0], [168.0, 750.0], [176.0, 740.0], [182.08, 740.0]],
	"t_micro_out": 182.08,
	# 左栏上面那个黑条连闪两下的时刻（原片逐帧量的，相位都是 灭 亮 灭 亮、每 0.12s 翻一次），同时下面的小字清掉重打
	"column_blinks": [162.28, 168.0, 171.24, 172.24, 179.2],
	# 屏幕右缘中下的小图标（四个朝右的三角）：闪进来的时刻、左边那个三角左边缘的 x 和图标中心的 y（闪进来那一帧）、连闪两下的时刻（可选）。之后一直往右下漂，漂出屏幕
	"arrow": {"in": 173.24, "at": Vector2(1839.0, 905.0)},

	# ---- 卡片：接着上一科累加（ORIG 走到 55），走两轮、一轮 9 格，到 73。姿势接 A，第一波写到 B ----
	"chain_waves": [[162.85, 1.2, 1.0], [164.6, 1.35, 0.0], [173.2, 1.25, 1.0], [174.9, 1.4, 0.0]],
	"chain_scroll": [[161.8, 55.0], [167.2, 55.0], [167.4, 55.3], [167.8, 57.2], [168.4, 61.3], [169.0, 63.4], [169.4, 63.72], [169.8, 63.9], [170.2, 64.0], [179.1, 64.0], [179.5, 65.5], [180.1, 69.4], [180.7, 72.0], [181.1, 72.6], [181.42, 72.8], [181.7, 72.93], [181.9, 72.98], [182.04, 73.0]],

	# ---- 面板 ----
	"t_stack_in": 162.68,
	"stack_in_sec": 0.52,
	"t_stack_out": 181.4,
	"stack_out_sec": 0.44,
	"t_object_out": 168.0,
	"object_out_sec": 0.44,

	# ---- 物体 ----
	"object_script": "res://lab/departments/object_eco.gd",
	"object_ref": 166.0,
	"object_config": {
		"material": "res://addons/vitrine/materials/liquid_matte.tres",
		"priority": 2,
		"layers": 3,
		# ref 那一刻面板的放大（1 + 0.0024 × (166.0 − 169.2)）
		"ref_zoom": 0.99232,
		"size_px": Vector2(540.0, 570.0),
		"screen_points": {"center": [Vector2(1350.0, 455.0), 2.7], "echo": [Vector2(1350.0, 885.0), 2.7]},
		"echo_scale": Vector2(1.02, 0.55),
		"heat": 0.92,
		"keys": [[163.56, "water_eco_00.png"], [163.8, "water_eco_01.png"], [164.2, "water_eco_02.png"], [164.6, "water_eco_03.png"], [165.0, "water_eco_04.png"], [165.4, "water_eco_05.png"], [165.8, "water_eco_06.png"], [166.2, "water_eco_07.png"], [166.6, "water_eco_08.png"], [167.0, "water_eco_09.png"], [167.4, "water_eco_10.png"], [167.96, "water_eco_11.png"]],
	},
	"t_object_reveal": 162.78,
	"object_reveal_sec": 0.72,
	# 这里的 spin 是水花的时钟：和原片同样的秒数（object_eco.gd）
	"object_spin_keys": [[162.78, 163.56], [163.56, 163.56], [168.44, 168.44]],

	# ---- 主任卡的玻璃片（和 NRG 同侧，在右边）----
	"pane_rect": [Vector2(1280.0, 155.0), Vector2(1865.0, 778.0)],
	"pane_ref": REF_DIRECTOR,
	"pane_z": 0.5,
	"pane_print": "portrait_eco.png",
	"pane_print_rect": Vector4(0.0, 0.0, 1.0, 1.0),
	"t_pane_in": 168.84,
	"pane_path": [[168.84, 11.0, 4.0], [168.98, 7.5, 4.5], [169.08, 5.2, 4.5], [169.24, 3.0, 3.4], [169.4, 1.4, 2.1], [169.68, 0.25, 0.5], [170.08, 0.0, 0.0]],
	"pane_blur_keys": [[168.8, 0.0], [168.92, 0.02], [169.08, 0.016], [169.28, 0.006], [169.52, 0.0]],
	"t_pane_wipe": 172.0,
	"pane_wipe_sec": 0.72,

	# ---- 字幕 ----
	"captions": [
		["生態科", 161.68, 163.28],
		["研究內容為泰拉生物進化與環境之間的相互關係", 163.28, 168.48],
		["其負責人繆爾塞斯女士活潑風趣, 舉止往往不按常理出牌", 168.72, 175.88],
		["根據個人資料庫記錄", 175.88, 177.4],
		["該對象在萊茵生命內部一直是總轄的堅定支持者", 177.4, 181.12],
	],

	# ---- 印刷 ----
	"prints": [
		# 后面的板：蜂窝（屏幕上是正六边形，所以图是按透视预畸变过的，tools/r4_eco_water.py）。水花能折射到它
		{"kind": "image", "sheet": "back", "group": "always", "ref": DRIFT_REF, "from": Vector2(1043.0, 60.0), "to": Vector2(1890.0, 60.0), "h": 960.0, "image": "hex_eco.png"},
		# 后面的板下半部的细斜纹
		{"kind": "hatch", "sheet": "back", "group": "always", "ref": DRIFT_REF, "from": Vector2(1043.0, 640.0), "to": Vector2(1890.0, 640.0), "h": 90.0, "color": Color(0.45, 0.42, 0.38, 0.05), "spacing": 7.0, "width": 1.6},
		{"kind": "hatch", "sheet": "back", "group": "always", "ref": DRIFT_REF, "from": Vector2(1043.0, 730.0), "to": Vector2(1890.0, 730.0), "h": 280.0, "color": Color(0.45, 0.42, 0.38, 0.11), "spacing": 7.0, "width": 1.6},
		# 主任段：后面的板上模糊的大名字
		{"kind": "box", "sheet": "back", "group": "director", "ref": REF_DIRECTOR, "from": Vector2(1420.0, 30.0), "to": Vector2(1880.0, 150.0), "fill": CLEAR, "text": "MUELSYSE", "style": &"role", "font": 92.0, "text_at": Vector2(4.0, 90.0), "color": Color(0.97, 0.97, 0.96, 0.7), "blur": 4.0, "fade": [170.5, 0.5]},

		# 玻璃板上的螺丝孔
		{"kind": "rings", "sheet": "front", "group": "always", "at": Vector2(897.0, 212.0), "radius": 13.0, "line": 4.0, "count": 1, "spacing": 0.0, "color": Color(1.0, 1.0, 1.0, 0.8), "dim": Color(0.65, 0.65, 0.63, 0.7)},

		# SECTION PROFILE
		{"kind": "box", "sheet": "front", "group": "object", "ref": REF_OBJECT, "from": Vector2(880.0, 262.0), "to": Vector2(1195.0, 250.0), "h": 24.0, "fill": SOFT_WHITE, "text": "SECTION  PROFILE", "style": &"role", "font": 15.0, "text_at": Vector2(22.0, 16.0), "color": GRAY_TEXT, "open_x": [[162.96, 0.3, 0.0, 1.0]], "type": [163.1, 0.3], "shadow": SHADOW_FLOAT},

		# 一排小点（下面一行是虚的）
		{"kind": "group", "sheet": "front", "group": "object", "ref": REF_OBJECT, "pivot": Vector2(940.0, 405.0), "flick": 163.6, "children": [
			{"kind": "arc", "center": Vector2(892.0, 407.0), "radius": 2.0, "width": 5.0, "color": INK},
			{"kind": "arc", "center": Vector2(917.0, 406.0), "radius": 2.0, "width": 5.0, "color": INK},
			{"kind": "stroke", "path": [Vector2(917.0, 406.0), Vector2(934.0, 405.0)], "width": 2.0, "color": INK},
			{"kind": "arc", "center": Vector2(939.0, 405.0), "radius": 5.5, "width": 2.0, "color": INK},
			{"kind": "arc", "center": Vector2(963.0, 404.0), "radius": 2.0, "width": 5.0, "color": INK},
			{"kind": "arc", "center": Vector2(987.0, 403.0), "radius": 2.0, "width": 5.0, "color": INK},
		]},
		{"kind": "group", "sheet": "front", "group": "object", "ref": REF_OBJECT, "pivot": Vector2(950.0, 423.0), "flick": 163.72, "children": [
			{"kind": "arc", "center": Vector2(903.0, 425.0), "radius": 2.0, "width": 4.0, "color": Color(0.6, 0.6, 0.58, 0.4)},
			{"kind": "stroke", "path": [Vector2(925.0, 424.0), Vector2(945.0, 423.0)], "width": 2.0, "color": Color(0.6, 0.6, 0.58, 0.4)},
			{"kind": "arc", "center": Vector2(950.0, 423.0), "radius": 5.0, "width": 2.0, "color": Color(0.6, 0.6, 0.58, 0.4)},
			{"kind": "arc", "center": Vector2(974.0, 422.0), "radius": 2.0, "width": 4.0, "color": Color(0.6, 0.6, 0.58, 0.4)},
			{"kind": "arc", "center": Vector2(998.0, 421.0), "radius": 2.0, "width": 4.0, "color": Color(0.6, 0.6, 0.58, 0.4)},
		]},

		# 太阳圈：四段橙色、中间白，有点虚，下面一个软影子。整组放大进来
		{"kind": "group", "sheet": "front", "group": "object", "ref": REF_OBJECT, "pivot": Vector2(1035.0, 520.0), "scale_in": [163.44, 0.36, 0.2], "show": 163.44, "children": [
			{"kind": "arc", "center": Vector2(1043.0, 532.0), "radius": 34.0, "width": 44.0, "color": SUN_SHADOW, "blur": 8.0},
			{"kind": "arc", "center": Vector2(1035.0, 520.0), "radius": 4.0, "width": 8.0, "color": Color(0.8, 0.84, 0.86, 0.6), "blur": 3.0},
			{"kind": "arc", "center": Vector2(1035.0, 520.0), "radius": 38.0, "from_deg": 4.0, "to_deg": 86.0, "width": 38.0, "color": SUN_ORANGE, "blur": 3.5},
			{"kind": "arc", "center": Vector2(1035.0, 520.0), "radius": 38.0, "from_deg": 94.0, "to_deg": 176.0, "width": 38.0, "color": SUN_ORANGE, "blur": 3.5},
			{"kind": "arc", "center": Vector2(1035.0, 520.0), "radius": 38.0, "from_deg": 184.0, "to_deg": 266.0, "width": 38.0, "color": SUN_ORANGE, "blur": 3.5},
			{"kind": "arc", "center": Vector2(1035.0, 520.0), "radius": 38.0, "from_deg": 274.0, "to_deg": 356.0, "width": 38.0, "color": SUN_ORANGE, "blur": 3.5},
		]},
		# 从太阳圈连到 001 的虚引线
		{"kind": "stroke", "sheet": "front", "group": "object", "ref": REF_OBJECT, "path": [Vector2(1092.0, 476.0), Vector2(1166.0, 402.0)], "width": 5.0, "color": Color(0.62, 0.63, 0.63, 0.55), "blur": 3.0, "fade": [163.5, 0.2]},
		{"kind": "arc", "sheet": "front", "group": "object", "ref": REF_OBJECT, "center": Vector2(1165.0, 400.0), "radius": 3.0, "width": 8.0, "color": Color(0.5, 0.5, 0.5, 0.7), "blur": 2.0, "fade": [163.5, 0.2]},
		{"kind": "box", "sheet": "front", "group": "object", "ref": REF_OBJECT, "from": Vector2(1178.0, 388.0), "to": Vector2(1240.0, 412.0), "fill": CLEAR, "text": "001", "style": &"name", "font": 20.0, "text_at": Vector2(0.0, 20.0), "color": Color(0.5, 0.5, 0.5, 0.75), "blur": 2.5, "fade": [163.56, 0.2]},

		# 引线：连 EVOLUTION、ENVIRONMENT，两头白圈
		{"kind": "group", "sheet": "front", "group": "object", "ref": REF_OBJECT, "pivot": Vector2(1475.0, 425.0), "scale_in": [164.64, 0.4, 0.4], "fade": [164.64, 0.3], "children": [
			{"kind": "arc", "center": Vector2(1475.0, 425.0), "radius": 16.0, "width": 32.0, "color": HALO},
			{"kind": "arc", "center": Vector2(1475.0, 425.0), "radius": 45.0, "width": 4.0, "color": HALO_RING},
		]},
		{"kind": "group", "sheet": "front", "group": "object", "ref": REF_OBJECT, "pivot": Vector2(1185.0, 655.0), "scale_in": [164.64, 0.4, 0.4], "fade": [164.64, 0.3], "children": [
			{"kind": "arc", "center": Vector2(1185.0, 655.0), "radius": 16.0, "width": 32.0, "color": HALO},
			{"kind": "arc", "center": Vector2(1185.0, 655.0), "radius": 45.0, "width": 4.0, "color": HALO_RING},
		]},
		{"kind": "stroke", "sheet": "front", "group": "object", "ref": REF_OBJECT, "path": [Vector2(1185.0, 655.0), Vector2(1475.0, 425.0)], "width": 3.0, "color": LEAD_DARK, "grow": [163.44, 0.8], "show": 163.44},
		{"kind": "arc", "sheet": "front", "group": "object", "ref": REF_OBJECT, "center": Vector2(1475.0, 425.0), "radius": 3.0, "width": 7.0, "color": LEAD_DARK, "flick": 164.2},
		{"kind": "arc", "sheet": "front", "group": "object", "ref": REF_OBJECT, "center": Vector2(1185.0, 655.0), "radius": 3.0, "width": 7.0, "color": LEAD_DARK, "flick": 164.2},

		# EVOLUTION：黑条从右边放大进来，下面的进度条长出来
		{"kind": "group", "sheet": "front", "group": "object", "ref": REF_OBJECT, "pivot": Vector2(1620.0, 425.0), "scale_in": [163.4, 0.3, 0.45], "show": 163.4, "children": [
			{"kind": "box", "from": Vector2(1500.0, 400.0), "to": Vector2(1737.0, 390.0), "h": 58.0, "fill": Color("#111615"), "text": "EVOLUTION", "style": &"name", "font": 37.0, "text_at": Vector2(12.0, 44.0), "color": WHITE},
		]},
		{"kind": "box", "sheet": "front", "group": "object", "ref": REF_OBJECT, "from": Vector2(1521.0, 462.0), "to": Vector2(1722.0, 460.0), "h": 12.0, "fill": Color("#2A2C2B"), "outline": 2.0, "open_x": [[163.6, 0.5, 0.0, 1.0]]},
		{"kind": "box", "sheet": "front", "group": "object", "ref": REF_OBJECT, "from": Vector2(1522.0, 463.0), "to": Vector2(1555.0, 461.0), "h": 10.0, "fill": Color("#171B1A"), "open_x": [[163.7, 0.4, 0.0, 1.0]]},

		# ENVIRONMENT：下面一个虚的影子先淡进来
		{"kind": "box", "sheet": "front", "group": "object", "ref": REF_OBJECT, "from": Vector2(880.0, 648.0), "to": Vector2(1180.0, 630.0), "h": 36.0, "fill": CLEAR, "text": "ENVIRONMENT", "style": &"name", "font": 37.0, "stretch": 1.22, "text_at": Vector2(0.0, 31.0), "color": Color(0.6, 0.6, 0.59, 0.35), "blur": 3.0, "fade": [163.88, 0.3]},
		{"kind": "box", "sheet": "front", "group": "object", "ref": REF_OBJECT, "from": Vector2(875.0, 628.0), "to": Vector2(1175.0, 610.0), "h": 36.0, "fill": CLEAR, "text": "ENVIRONMENT", "style": &"name", "font": 37.0, "stretch": 1.22, "text_at": Vector2(0.0, 31.0), "color": INK, "fade": [163.96, 0.2]},

		# 下面一摞小条，从右边飞进来
		{"kind": "box", "sheet": "front", "group": "object", "ref": REF_OBJECT, "from": Vector2(880.0, 678.0), "to": Vector2(974.0, 680.0), "h": 11.0, "fill": PALE, "slide": [164.0, 0.36, Vector2(200.0, 0.0)]},
		{"kind": "box", "sheet": "front", "group": "object", "ref": REF_OBJECT, "from": Vector2(880.0, 696.0), "to": Vector2(952.0, 698.0), "h": 11.0, "fill": WHITE, "slide": [164.04, 0.36, Vector2(200.0, 0.0)]},
		{"kind": "box", "sheet": "front", "group": "object", "ref": REF_OBJECT, "from": Vector2(878.0, 712.0), "to": Vector2(952.0, 714.0), "h": 12.0, "fill": Color("#C6EA52"), "text": "VISUALIZED", "style": &"role", "font": 10.0, "text_at": Vector2(4.0, 10.0), "color": Color(1.0, 1.0, 1.0, 0.75), "slide": [164.08, 0.36, Vector2(200.0, 0.0)]},
		{"kind": "box", "sheet": "front", "group": "object", "ref": REF_OBJECT, "from": Vector2(880.0, 730.0), "to": Vector2(952.0, 732.0), "h": 11.0, "fill": PALE, "slide": [164.12, 0.36, Vector2(200.0, 0.0)]},
		{"kind": "box", "sheet": "front", "group": "object", "ref": REF_OBJECT, "from": Vector2(878.0, 746.0), "to": Vector2(952.0, 748.0), "h": 12.0, "fill": INK, "text": "VISUALIZED", "style": &"role", "font": 10.0, "text_at": Vector2(4.0, 10.0), "color": WHITE, "slide": [164.16, 0.36, Vector2(200.0, 0.0)]},

		# 左下角的小字
		{"kind": "box", "sheet": "front", "group": "object", "ref": REF_OBJECT, "from": Vector2(861.0, 826.0), "to": Vector2(867.0, 832.0), "fill": INK, "flick": 163.0},
		{"kind": "box", "sheet": "front", "group": "object", "ref": REF_OBJECT, "from": Vector2(872.0, 824.0), "to": Vector2(1000.0, 844.0), "fill": CLEAR, "text": "ECOLOGICAL SECTION", "style": &"name", "font": 14.0, "text_at": Vector2(0.0, 14.0), "color": INK, "type": [163.08, 0.5]},
		{"kind": "box", "sheet": "front", "group": "object", "ref": REF_OBJECT, "from": Vector2(884.0, 845.0), "to": Vector2(1010.0, 865.0), "fill": CLEAR, "text": "ECOLOGICAL SECTION", "style": &"role", "font": 15.0, "text_at": Vector2(0.0, 13.0), "color": Color(0.6, 0.6, 0.6, 0.45), "blur": 1.5, "fade": [163.4, 0.3]},

		# 右上角两条（和 STRU 同一个位置）
		{"kind": "box", "sheet": "front", "group": "object", "ref": REF_OBJECT, "from": Vector2(1580.0, 225.0), "to": Vector2(1800.0, 212.0), "h": 21.0, "fill": Color("#5A5C5A"), "outline": 2.5, "text": "GENERAL ACCESS CONTENT", "style": &"role", "font": 13.0, "text_at": Vector2(14.0, 15.0), "color": GRAY_TEXT, "open_x": [[163.44, 0.56, 0.0, 1.0]], "from_right": true, "type": [164.2, 0.5]},
		{"kind": "box", "sheet": "front", "group": "object", "ref": REF_OBJECT, "from": Vector2(1580.0, 258.0), "to": Vector2(1802.0, 250.0), "h": 26.0, "fill": Color("#7B7C7A"), "text": "RHINE LAB.LLC.", "style": &"name", "font": 24.0, "text_at": Vector2(16.0, 22.0), "color": WHITE, "open_x": [[163.92, 0.4, 0.0, 1.0]], "from_right": true, "type": [164.4, 0.4]},

		# 波纹符号：三根线，下面一块米色小格
		{"kind": "box", "sheet": "front", "group": "object", "ref": REF_OBJECT, "from": Vector2(1508.0, 766.0), "to": Vector2(1718.0, 770.0), "h": 28.0, "fill": Color(0.87, 0.83, 0.74, 0.7), "fade": [163.32, 0.2]},
		{"kind": "hatch", "sheet": "front", "group": "object", "ref": REF_OBJECT, "from": Vector2(1508.0, 766.0), "to": Vector2(1718.0, 770.0), "h": 28.0, "color": Color(0.72, 0.69, 0.61, 0.3), "spacing": 7.0, "width": 1.2, "fade": [163.32, 0.2]},
		{"kind": "stroke", "sheet": "front", "group": "object", "ref": REF_OBJECT, "width": 3.0, "color": WAVE_INK, "keys": WAVE_FADE_KEYS, "wave": WAVE, "path": [Vector2(1508.0, 715.5), Vector2(1718.0, 724.8)]},
		{"kind": "stroke", "sheet": "front", "group": "object", "ref": REF_OBJECT, "width": 3.0, "color": WAVE_INK, "keys": WAVE_FADE_KEYS, "wave": WAVE, "path": [Vector2(1508.0, 735.0), Vector2(1718.0, 745.3)]},
		{"kind": "stroke", "sheet": "front", "group": "object", "ref": REF_OBJECT, "width": 3.0, "color": WAVE_INK, "keys": WAVE_FADE_KEYS, "wave": WAVE, "path": [Vector2(1508.0, 755.4), Vector2(1718.0, 766.7)]},
		{"kind": "box", "sheet": "front", "group": "object", "ref": REF_OBJECT, "from": Vector2(1753.0, 825.0), "to": Vector2(1767.0, 838.0), "fill": Color("#7C7C7A"), "flick": 163.3},

		# 主任卡那一段：名牌在左，玻璃片、立绘在右。∞ 那块板压在名牌下面
		{"kind": "group", "sheet": "front", "group": "director", "ref": REF_DIRECTOR, "pivot": Vector2(1187.0, 500.0), "scale_in": [170.4, 0.7, 0.2], "show": 170.4, "children": [
			{"kind": "box", "from": Vector2(1117.0, 440.0), "to": Vector2(1257.0, 446.0), "h": 120.0, "fill": Color(0.97, 0.97, 0.96, 0.88), "shadow": SHADOW_FLOAT},
			{"kind": "image", "from": Vector2(1130.0, 447.0), "to": Vector2(1244.0, 512.0), "image": "infinity_eco.png"},
		]},
		{"kind": "group", "sheet": "front", "group": "director", "ref": REF_DIRECTOR, "pivot": Vector2(1200.0, 340.0), "scale_in": [170.66, 0.6, 0.25], "show": 170.66, "children": [
			{"kind": "box", "from": Vector2(978.0, 360.0), "to": Vector2(1425.0, 335.0), "h": 100.0, "fill": Color(0.985, 0.985, 0.975, 0.97), "shadow": SHADOW_FLOAT},
			{"kind": "box", "from": Vector2(978.0, 300.0), "to": Vector2(1425.0, 265.0), "h": 60.0, "fill": INK, "text": "MUELSYSE", "style": &"role", "font": 46.0, "stretch": 1.2, "text_at": Vector2(154.0, 48.0), "color": WHITE},
			{"kind": "image", "from": Vector2(1002.0, 378.0), "to": Vector2(1110.0, 437.0), "image": "mark_dark_eco.png"},
		]},
		{"kind": "box", "sheet": "front", "group": "director", "ref": REF_DIRECTOR, "from": Vector2(1138.0, 382.0), "to": Vector2(1410.0, 396.0), "fill": CLEAR, "text": "PERSONAL INFORMATION LOADED  ■", "style": &"role", "font": 16.0, "text_at": Vector2(0.0, 15.0), "color": GRAY_TEXT, "type": [172.36, 0.72]},
		{"kind": "box", "sheet": "front", "group": "director", "ref": REF_DIRECTOR, "from": Vector2(1257.0, 222.0), "to": Vector2(1427.0, 207.0), "h": 28.0, "fill": INK, "text": "DIRECTOR", "style": &"role", "font": 25.0, "text_at": Vector2(25.0, 25.0), "color": WHITE, "slide": [170.36, 0.5, Vector2(620.0, -40.0)], "blink": [176.32]},
		{"kind": "box", "sheet": "front", "group": "director", "ref": REF_DIRECTOR, "from": Vector2(965.0, 522.0), "to": Vector2(1100.0, 542.0), "fill": CLEAR, "text": "■ ECO–001", "style": &"name", "font": 24.0, "stretch": 1.1, "text_at": Vector2(0.0, 15.0), "color": Color("#3A3C3A"), "type": [171.0, 0.26]},
		{"kind": "box", "sheet": "front", "group": "director", "ref": REF_DIRECTOR, "from": Vector2(975.0, 543.0), "to": Vector2(1100.0, 563.0), "fill": CLEAR, "text": "■ ECO–001", "style": &"name", "font": 24.0, "stretch": 1.1, "text_at": Vector2(0.0, 15.0), "color": Color(0.6, 0.6, 0.6, 0.4), "blur": 1.5, "fade": [171.3, 0.3]},
		{"kind": "box", "sheet": "front", "group": "director", "ref": REF_DIRECTOR, "from": Vector2(890.0, 585.0), "to": Vector2(1345.0, 590.0), "h": 225.0, "fill": Color(0.985, 0.985, 0.975, 0.42), "slide": [172.8, 1.4, Vector2(800.0, 0.0)]},
		{"kind": "box", "sheet": "front", "group": "director", "ref": REF_DIRECTOR, "from": Vector2(926.0, 640.0), "to": Vector2(1120.0, 725.0), "fill": CLEAR, "text": "INFO", "style": &"name", "font": 84.0, "text_at": Vector2(4.0, 72.0), "color": Color(1.0, 1.0, 1.0, 0.9), "blur": 2.5, "fade": [173.4, 0.3]},
		{"kind": "rings", "sheet": "front", "group": "director", "at": Vector2(1013.0, 742.0), "ref": REF_DIRECTOR, "radius": 12.0, "line": 4.0, "count": 3, "spacing": 38.0, "fade": [173.96, 0.3]},
		{"kind": "box", "sheet": "front", "group": "director", "ref": REF_DIRECTOR, "from": Vector2(1125.0, 632.0), "to": Vector2(1288.0, 637.0), "h": 146.0, "fill": Color(1.0, 1.0, 1.0, 0.98), "open_y": [[173.72, 0.36, 0.02, 1.0]], "show": 173.72},
		{"kind": "box", "sheet": "front", "group": "director", "ref": REF_DIRECTOR, "from": Vector2(1130.0, 641.0), "to": Vector2(1282.0, 645.0), "h": 17.0, "fill": INK, "text": "PROFILE", "style": &"role", "font": 12.0, "text_at": Vector2(4.0, 13.0), "color": WHITE, "open_x": [[173.88, 0.3, 0.0, 1.0]]},
		{"kind": "box", "sheet": "front", "group": "director", "ref": REF_DIRECTOR, "from": Vector2(1133.0, 665.0), "to": Vector2(1188.0, 685.0), "fill": CLEAR, "text": "RACE", "style": &"role", "font": 17.0, "text_at": Vector2(0.0, 15.0), "color": GRAY_TEXT, "type": [174.3, 0.2]},
		{"kind": "box", "sheet": "front", "group": "director", "ref": REF_DIRECTOR, "from": Vector2(1190.0, 665.0), "to": Vector2(1286.0, 687.0), "fill": CLEAR, "text": "■■■■■■■", "style": &"role", "font": 11.0, "text_at": Vector2(0.0, 16.0), "color": Color("#2A2C2A"), "type": [174.5, 0.5]},
		{"kind": "box", "sheet": "front", "group": "director", "ref": REF_DIRECTOR, "from": Vector2(1133.0, 691.0), "to": Vector2(1188.0, 711.0), "fill": CLEAR, "text": "HEIGHT", "style": &"role", "font": 17.0, "text_at": Vector2(0.0, 15.0), "color": GRAY_TEXT, "type": [175.0, 0.24]},
		{"kind": "box", "sheet": "front", "group": "director", "ref": REF_DIRECTOR, "from": Vector2(1190.0, 689.0), "to": Vector2(1286.0, 715.0), "fill": CLEAR, "text": "169CM", "style": &"role", "font": 20.0, "text_at": Vector2(0.0, 20.0), "color": Color("#2A2C2A"), "type": [175.3, 0.6]},
		{"kind": "box", "sheet": "front", "group": "director", "ref": REF_DIRECTOR, "from": Vector2(1133.0, 716.0), "to": Vector2(1188.0, 736.0), "fill": CLEAR, "text": "POB", "style": &"role", "font": 17.0, "text_at": Vector2(0.0, 15.0), "color": GRAY_TEXT, "type": [175.9, 0.2]},
		{"kind": "box", "sheet": "front", "group": "director", "ref": REF_DIRECTOR, "from": Vector2(1190.0, 717.0), "to": Vector2(1286.0, 739.0), "fill": CLEAR, "text": "■■■■■■■", "style": &"role", "font": 11.0, "text_at": Vector2(0.0, 16.0), "color": Color("#2A2C2A"), "type": [176.2, 0.5]},
		{"kind": "box", "sheet": "front", "group": "director", "ref": REF_DIRECTOR, "from": Vector2(1130.0, 746.0), "to": Vector2(1284.0, 750.0), "fill": INK, "open_x": [[174.0, 0.4, 0.0, 1.0]], "thin": 2.5},
		{"kind": "box", "sheet": "front", "group": "director", "ref": REF_DIRECTOR, "from": Vector2(1190.0, 754.0), "to": Vector2(1286.0, 774.0), "fill": CLEAR, "text": "RHINE LAB LLC.", "style": &"role", "font": 14.0, "text_at": Vector2(0.0, 14.0), "color": Color(0.62, 0.62, 0.61, 1.0), "flick": 174.1},
		{"kind": "box", "sheet": "front", "group": "director", "ref": REF_DIRECTOR, "from": Vector2(1565.0, 743.0), "to": Vector2(1820.0, 757.0), "h": 20.0, "fill": Color("#141716"), "open_x": [[174.7, 0.56, 0.0, 1.0]]},
	],
}
