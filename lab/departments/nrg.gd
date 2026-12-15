extends RefCounted
## 第二科 NRG 的全部数据（115.36–139.52s，docs/lab-notes/R4-departments.md）。写法和 stru.gd 一样：时间是原片秒数，印刷的位置是原片屏幕像素，在 ref 那一刻量的。

const REF_OBJECT := 124.0
const REF_DIRECTOR := 138.0
const INK := Color("#1D2422")
const WHITE := Color(0.98, 0.98, 0.97, 1.0)
const PALE := Color(0.97, 0.97, 0.96, 0.55)
const SOFT_WHITE := Color(0.99, 0.99, 0.985, 0.92)
const GRAY_TEXT := Color("#3E3F3D")
const FAINT_TEXT := Color(0.55, 0.56, 0.55, 0.9)
const SHADOW := Color(0.2, 0.18, 0.16, 0.26)
const CLEAR := Color(0.0, 0.0, 0.0, 0.0)
## 十字线、瞄准圈的白
const CROSS_WHITE := Color(1.0, 1.0, 1.0, 0.92)
const CROSS_DARK := Color(0.2, 0.21, 0.21, 0.9)

const SHADOW_FLOAT := {"offset": Vector2(8.0, 12.0), "blur": 12.0, "color": SHADOW}

## 大字一个词的来去：词收起来、换词、再展开。时刻都是量的
const WORDS_OPEN := [[117.48, 0.14, 0.0, 1.0], [118.68, 0.2, 1.0, 0.0], [118.96, 0.14, 0.0, 1.0], [119.56, 0.16, 1.0, 0.0], [119.8, 0.14, 0.0, 1.0], [120.6, 0.2, 1.0, 0.0], [120.92, 0.14, 0.0, 1.0], [121.64, 0.2, 1.0, 0.0], [122.04, 0.16, 0.0, 1.0]]

const DATA := {
	"id": "nrg",
	"t_start": 115.36,
	"t_end": 139.52,
	# 面板的推近：124.0 是 1 倍。这一科比 STRU 快一点（118→138s，右边缘每秒 2.25 px，STRU 是 1.91）
	"drift_ref": 124.0,
	"drift_per_sec": 0.00235,

	# ---- 科室方块：左边缘的 x（量的）----
	"tile_image": "tile_nrg.png",
	"tile_keys": [
		[115.36, 1872.0], [115.4, 1800.0], [115.48, 1640.0], [115.56, 1530.0], [115.6, 1496.0], [115.64, 1468.0], [115.68, 1444.0], [115.72, 1425.0], [115.76, 1409.0], [115.8, 1396.0], [115.84, 1386.0], [115.88, 1378.0], [115.92, 1372.0], [115.96, 1368.0], [116.0, 1366.0], [116.04, 1365.0], [117.16, 1360.0],
		[117.2, 1262.0], [117.24, 1075.0], [117.28, 900.0], [117.32, 768.0], [117.36, 672.0], [117.4, 597.0], [117.44, 539.0], [117.48, 492.0], [117.52, 455.0], [117.56, 426.0], [117.6, 402.0], [117.64, 384.0], [117.68, 370.0], [117.72, 360.0], [117.76, 353.0], [117.8, 349.0], [117.84, 348.0], [138.76, 242.0],
		[138.84, 229.0], [138.88, 192.0], [138.92, 123.0], [138.96, 39.0], [139.0, -115.0], [139.04, -341.0],
	],

	# ---- 左栏 ----
	"status": "ENERGY SECTION",
	"t_status_erase": 117.32,
	"t_status_type": 117.46,
	"t_status_out": 139.16,
	"t_status_idle": 139.48,
	"rail_keys": [
		[115.32, 208.0], [115.8, 204.0], [116.2, 206.0], [116.6, 232.0], [117.0, 274.0], [117.4, 324.0], [117.8, 376.0], [118.5, 470.0], [120.0, 690.0], [123.4, 710.0], [123.8, 712.0], [124.2, 702.0], [126.6, 384.0], [127.0, 344.0], [127.4, 312.0], [127.8, 284.0], [128.2, 260.0], [128.6, 242.0], [129.0, 228.0], [129.4, 216.0], [129.8, 210.0], [130.2, 206.0], [130.6, 204.0], [131.0, 224.0], [131.4, 268.0], [131.8, 322.0], [132.2, 378.0], [134.0, 620.0], [135.8, 696.0], [136.2, 702.0], [136.6, 708.0], [137.0, 714.0], [137.4, 706.0], [138.2, 700.0], [139.0, 606.0], [139.4, 554.0], [139.52, 540.0],
	],
	# [字, x, 第一次出现的时刻, 打字的时长, 提前清掉的时刻（可选）]。一段滚到上面就从头再打一遍（126.44）
	"micro_top": [
		["COLOMBIA'S LARGEST DIGITAL COLLECTION OF CLINICAL RECORDS,", 63.0, 0.0, 116.12, 1.0, 126.44],
		["BIOLOGICAL INFORMATION AND UP-TO-DATE RESEARCH PROJECTS", 63.0, 7.0, 117.2, 1.0, 126.44],
		["ALL VISUALIZED THROUGH INTERACTIVE TOOLS", 63.0, 14.0, 118.2, 0.8, 126.44],
		["COLOMBIA'S LARGEST DIGITAL COLLECTION OF CLINICAL RECORDS,", 63.0, 55.0, 117.0, 1.0, 126.44],
		["BIOLOGICAL INFORMATION AND UP-TO-DATE RESEARCH PROJECTS", 63.0, 62.0, 118.1, 1.0, 126.44],
		["ALL VISUALIZED THROUGH INTERACTIVE TOOLS", 63.0, 69.0, 119.1, 0.8, 126.44],
		["COLOMBIA'S LARGEST DIGITAL COLLECTION OF CLINICAL RECORDS,", 63.0, 0.0, 126.44, 0.6],
		["BIOLOGICAL INFORMATION AND UP-TO-DATE RESEARCH PROJECTS", 63.0, 7.0, 126.9, 0.6],
		["ALL VISUALIZED THROUGH INTERACTIVE TOOLS", 63.0, 14.0, 127.4, 0.6],
		["COLOMBIA'S LARGEST DIGITAL COLLECTION OF CLINICAL RECORDS,", 63.0, 70.0, 130.6, 1.0],
		["BIOLOGICAL INFORMATION AND UP-TO-DATE RESEARCH PROJECTS", 63.0, 77.0, 131.6, 1.0],
		["ALL VISUALIZED THROUGH INTERACTIVE TOOLS", 63.0, 84.0, 132.6, 0.8],
	],
	"micro_top_keys": [[116.12, 550.0], [120.0, 491.0], [123.0, 440.0], [126.4, 416.0], [126.44, 538.0], [136.0, 438.0], [139.52, 428.0]],
	"micro_bottom": [
		["SEARCHING", 60.0, 0.0, 116.2, 0.3],
		["READING [RHINE LAB SCIENTIFIC RESEARCH SECTIONS]", 60.0, 7.0, 116.6, 1.0],
		["VISUALIZING, PLEASE WAIT", 60.0, 14.0, 118.0, 0.6],
		["WELCOME TO [COMPONENTS CONTROL SECTION]", 60.0, 21.0, 128.0, 0.8],
		["PLEASE NOTE THAT ONLY GENERAL ACCESS", 60.0, 28.0, 129.0, 0.8],
	],
	"micro_bottom_keys": [[116.2, 737.0], [128.0, 737.0], [136.0, 755.0], [139.52, 755.0]],
	"t_micro_out": 139.52,
	# 左栏上面那个黑条连闪两下的时刻（原片逐帧量的，相位都是 灭 亮 灭 亮、每 0.12s 翻一次），同时下面的小字清掉重打
	"column_blinks": [116.6, 122.32, 125.56, 126.56, 133.52],
	# 屏幕右缘中下的小图标（四个朝右的三角）：闪进来的时刻、左边那个三角左边缘的 x 和图标中心的 y（闪进来那一帧）、连闪两下的时刻（可选）。之后一直往右下漂，漂出屏幕
	"arrow": {"in": 133.28, "at": Vector2(1874.0, 919.0), "blink": [137.32]},

	# ---- 卡片：接着上一科累加（STRU 走到 18.8）----
	"chain_waves": [[120.2, 1.25, 1.0], [121.8, 1.55, 0.0], [131.7, 1.25, 1.0], [133.4, 1.5, 0.0]],
	"chain_scroll": [[115.32, 18.8], [115.6, 18.93], [115.8, 18.98], [116.2, 19.0], [124.2, 19.0], [124.4, 19.3], [124.8, 21.2], [125.4, 25.3], [126.0, 27.4], [126.4, 27.72], [126.8, 27.9], [127.2, 28.0], [136.5, 28.0], [136.9, 29.5], [137.5, 33.4], [138.1, 36.0], [138.5, 36.6], [138.82, 36.8], [139.1, 36.93], [139.3, 36.98], [139.7, 37.0]],

	# ---- 面板 ----
	"t_stack_in": 116.8,
	"stack_in_sec": 0.6,
	"t_stack_out": 138.8,
	"stack_out_sec": 0.36,
	"t_object_out": 128.24,
	"object_out_sec": 0.4,

	# ---- 物体 ----
	"object_script": "res://lab/departments/object_sun.gd",
	"object_ref": REF_OBJECT,
	"object_config": {
		"material": "res://addons/vitrine/materials/vein_shell.tres",
		"priority": 2,
		"layers": 3,
		"radius": 2.27,
		"screen_points": {"center": [Vector2(1382.0, 510.0), 2.7], "echo": [Vector2(1367.0, 870.0), 0.6]},
		"echo_scale": Vector3(0.98, 0.62, 0.98),
	},
	"t_object_reveal": 117.36,
	"object_reveal_sec": 0.52,
	"object_spin_keys": [[117.36, -22.0], [124.0, 0.0], [128.64, 16.0]],

	# ---- 主任卡的玻璃片（这一科在右边）----
	"pane_rect": [Vector2(1260.0, 160.0), Vector2(1832.0, 778.0)],
	"pane_ref": 132.6,
	"pane_z": 0.5,
	"pane_print": "portrait_nrg.png",
	"pane_print_rect": Vector4(0.0, 0.0, 1.0, 1.0),
	"t_pane_in": 128.76,
	"pane_path": [[128.76, 11.0, 4.0], [128.9, 7.5, 4.5], [129.0, 5.2, 4.5], [129.16, 3.0, 3.4], [129.32, 1.4, 2.1], [129.6, 0.25, 0.5], [130.0, 0.0, 0.0]],
	"pane_blur_keys": [[128.72, 0.0], [128.84, 0.02], [129.0, 0.016], [129.2, 0.006], [129.44, 0.0]],
	"t_pane_wipe": 131.37,
	"pane_wipe_sec": 0.45,
	# 面板飞走以后留下的一块玻璃片（139.0–139.4 逐帧量的）：[时刻, 屏幕中心, 看上去多大（1 = 主任卡玻璃片原位那么大）]。139.08 从飞走的面板后面露出来（之前被面板挡着，我们的退场模糊盖满全屏，提前出来会是一大片），139.12 还在原位附近，之后往右边远处缩成一个点，139.4 没了
	"trail_pane": {"show": 139.08, "hide": 139.4, "keys": [[139.12, Vector2(1560.0, 532.0), 1.02], [139.16, Vector2(1690.0, 543.0), 0.7], [139.2, Vector2(1745.0, 537.0), 0.46], [139.24, Vector2(1798.0, 538.0), 0.29], [139.28, Vector2(1836.0, 540.0), 0.175], [139.32, Vector2(1859.0, 540.0), 0.09], [139.36, Vector2(1864.0, 540.0), 0.02]]},

	# ---- 字幕 ----
	"captions": [
		["能量科", 115.16, 116.28],
		["研究內容為源石、日光、地熱、生物等種種已知熱源的利用", 116.28, 123.28],
		["以及能量的各種儲存和應用方式", 123.68, 128.6],
		["負責人斐爾迪南·克魯尼先生十分自信且富有進取心", 128.84, 133.72],
		["多年來為萊茵生命爭取了豐富的資源支持", 133.72, 136.2],
		["極大程度推進了各科研究進展", 136.44, 138.92],
	],

	# ---- 印刷 ----
	"prints": [
		# 玻璃板上的螺丝孔
		{"kind": "rings", "sheet": "front", "group": "always", "at": Vector2(897.0, 212.0), "radius": 13.0, "line": 4.0, "count": 1, "spacing": 0.0, "color": Color(1.0, 1.0, 1.0, 0.8), "dim": Color(0.65, 0.65, 0.63, 0.7)},

		# 物体那一段：斜纹、右下角模糊的橙块（压在球后面的感觉，放在最前面）
		{"kind": "hatch", "sheet": "front", "group": "object", "from": Vector2(1090.0, 312.0), "to": Vector2(1228.0, 312.0), "h": 150.0, "color": Color(0.68, 0.68, 0.67, 0.42), "spacing": 19.0, "width": 8.5, "flick": 117.6},
		{"kind": "box", "sheet": "front", "group": "object", "from": Vector2(1708.0, 655.0), "to": Vector2(1802.0, 662.0), "h": 88.0, "fill": Color(0.96, 0.75, 0.5, 0.8), "blur": 5.0, "fade": [117.6, 0.2]},

		# 十字线：从屏幕上下贯穿，转正、停在瞄准圈上。整组一起转
		{"kind": "group", "sheet": "front", "group": "object", "at": REF_OBJECT, "pivot": Vector2(1331.0, 517.0), "rotate_in": [117.36, 1.2, 8.0], "show": 117.36, "children": [
			{"kind": "stroke", "path": [Vector2(1328.0, -30.0), Vector2(1329.0, 438.0)], "width": 3.0, "color": CROSS_WHITE},
			{"kind": "stroke", "path": [Vector2(1331.0, 596.0), Vector2(1333.0, 1072.0)], "width": 3.0, "color": CROSS_WHITE},
			{"kind": "stroke", "path": [Vector2(835.0, 521.0), Vector2(1251.0, 523.0)], "width": 3.0, "color": CROSS_WHITE},
			{"kind": "stroke", "path": [Vector2(1411.0, 514.0), Vector2(1912.0, 513.0)], "width": 3.0, "color": CROSS_WHITE},
			# 瞄准圈：四段白弧，中间一个细黑圈
			{"kind": "arc", "center": Vector2(1331.0, 517.0), "radius": 79.0, "from_deg": 3.0, "to_deg": 87.0, "width": 3.0, "color": CROSS_WHITE},
			{"kind": "arc", "center": Vector2(1331.0, 517.0), "radius": 79.0, "from_deg": 93.0, "to_deg": 177.0, "width": 3.0, "color": CROSS_WHITE},
			{"kind": "arc", "center": Vector2(1331.0, 517.0), "radius": 79.0, "from_deg": 183.0, "to_deg": 267.0, "width": 3.0, "color": CROSS_WHITE},
			{"kind": "arc", "center": Vector2(1331.0, 517.0), "radius": 79.0, "from_deg": 273.0, "to_deg": 357.0, "width": 3.0, "color": CROSS_WHITE},
			{"kind": "arc", "center": Vector2(1331.0, 517.0), "radius": 28.0, "width": 1.6, "color": CROSS_DARK},
		]},
		# 球上两个黑点
		{"kind": "arc", "sheet": "front", "group": "object", "center": Vector2(1443.0, 357.0), "radius": 3.0, "width": 7.5, "color": Color("#1A1C1B"), "flick": 118.2},
		{"kind": "arc", "sheet": "front", "group": "object", "center": Vector2(1358.0, 625.0), "radius": 3.0, "width": 7.5, "color": Color("#1A1C1B"), "flick": 118.2},

		# 引线
		{"kind": "callout", "sheet": "front", "group": "object", "at": REF_OBJECT, "anchor": Vector2(1221.0, 537.0), "line_end": Vector2(1060.0, 428.0), "line": [118.16, 0.34], "dot": [118.3, 0.2]},

		# SECTION PROFILE 和左下的小字
		{"kind": "box", "sheet": "front", "group": "object", "from": Vector2(865.0, 270.0), "to": Vector2(1178.0, 270.0), "h": 27.0, "fill": SOFT_WHITE, "text": "SECTION  PROFILE", "style": &"role", "font": 15.0, "text_at": Vector2(35.0, 13.0), "color": GRAY_TEXT, "open_x": [[117.48, 0.36, 0.0, 1.0]], "type": [117.6, 0.3], "shadow": SHADOW_FLOAT},
		{"kind": "box", "sheet": "front", "group": "object", "from": Vector2(860.0, 835.0), "to": Vector2(866.0, 841.0), "fill": INK, "flick": 117.6},
		{"kind": "box", "sheet": "front", "group": "object", "from": Vector2(872.0, 833.0), "to": Vector2(1000.0, 853.0), "fill": CLEAR, "text": "ENERGY SECTION", "style": &"name", "font": 15.0, "text_at": Vector2(0.0, 14.0), "color": INK, "type": [117.68, 0.5]},
		{"kind": "box", "sheet": "front", "group": "object", "from": Vector2(884.0, 855.0), "to": Vector2(1000.0, 875.0), "fill": CLEAR, "text": "ENERGY SECTION", "style": &"role", "font": 15.0, "text_at": Vector2(0.0, 13.0), "color": Color(0.6, 0.6, 0.6, 0.45), "blur": 1.5, "fade": [118.0, 0.3]},

		# 右上角两条（和 STRU 同一个位置）
		{"kind": "box", "sheet": "front", "group": "object", "from": Vector2(1585.0, 225.0), "to": Vector2(1807.0, 230.0), "h": 21.0, "fill": Color("#5A5C5A"), "outline": 2.5, "text": "GENERAL ACCESS CONTENT", "style": &"role", "font": 13.0, "text_at": Vector2(14.0, 15.0), "color": GRAY_TEXT, "open_x": [[119.12, 0.56, 0.0, 1.0]], "from_right": true, "type": [119.7, 0.5]},
		{"kind": "box", "sheet": "front", "group": "object", "from": Vector2(1584.0, 262.0), "to": Vector2(1808.0, 270.0), "h": 22.0, "fill": Color("#7B7C7A"), "text": "RHINE LAB.LLC.", "style": &"name", "font": 24.0, "text_at": Vector2(16.0, 20.0), "color": WHITE, "open_x": [[119.6, 0.4, 0.0, 1.0]], "from_right": true, "type": [120.0, 0.4]},

		# 右边：标题和三根进度条
		{"kind": "box", "sheet": "front", "group": "object", "from": Vector2(1490.0, 464.0), "to": Vector2(1700.0, 490.0), "fill": CLEAR, "text": "THERMAL RESOURCES", "style": &"name", "font": 22.0, "text_at": Vector2(0.0, 20.0), "color": Color("#3A3C3B"), "type": [120.3, 0.3]},
		{"kind": "box", "sheet": "front", "group": "object", "from": Vector2(1497.0, 561.0), "to": Vector2(1698.0, 565.0), "h": 18.0, "fill": Color("#8B8D8C"), "outline": 2.0, "open_x": [[119.36, 0.4, 0.0, 1.0]]},
		{"kind": "box", "sheet": "front", "group": "object", "from": Vector2(1498.0, 562.0), "to": Vector2(1561.0, 565.0), "h": 16.0, "fill": Color(0.62, 0.63, 0.62, 0.8), "open_x": [[119.5, 0.4, 0.0, 1.0]]},
		{"kind": "box", "sheet": "front", "group": "object", "from": Vector2(1497.0, 584.0), "to": Vector2(1698.0, 588.0), "h": 18.0, "fill": Color("#8B8D8C"), "outline": 2.0, "open_x": [[119.44, 0.4, 0.0, 1.0]]},
		{"kind": "box", "sheet": "front", "group": "object", "from": Vector2(1498.0, 585.0), "to": Vector2(1582.0, 588.0), "h": 16.0, "fill": Color(0.62, 0.63, 0.62, 0.8), "open_x": [[119.6, 0.4, 0.0, 1.0]]},
		{"kind": "box", "sheet": "front", "group": "object", "from": Vector2(1497.0, 607.0), "to": Vector2(1698.0, 611.0), "h": 18.0, "fill": Color("#8B8D8C"), "outline": 2.0, "open_x": [[119.52, 0.4, 0.0, 1.0]]},
		{"kind": "box", "sheet": "front", "group": "object", "from": Vector2(1498.0, 608.0), "to": Vector2(1640.0, 611.0), "h": 16.0, "fill": Color(0.62, 0.63, 0.62, 0.8), "open_x": [[119.7, 0.4, 0.0, 1.0]]},

		# 标签左上那一摞小条，从右边飞进来
		{"kind": "box", "sheet": "front", "group": "object", "from": Vector2(952.0, 404.0), "to": Vector2(1036.0, 410.0), "h": 11.0, "fill": WHITE, "text": "DATA", "style": &"role", "font": 10.0, "text_at": Vector2(4.0, 9.0), "color": FAINT_TEXT, "slide": [120.56, 0.36, Vector2(240.0, 0.0)]},
		{"kind": "box", "sheet": "front", "group": "object", "from": Vector2(966.0, 418.0), "to": Vector2(1064.0, 424.0), "h": 14.0, "fill": PALE, "slide": [120.6, 0.36, Vector2(240.0, 0.0)]},
		{"kind": "box", "sheet": "front", "group": "object", "from": Vector2(952.0, 441.0), "to": Vector2(1036.0, 447.0), "h": 11.0, "fill": WHITE, "text": "DATA", "style": &"role", "font": 10.0, "text_at": Vector2(4.0, 9.0), "color": FAINT_TEXT, "slide": [120.64, 0.36, Vector2(240.0, 0.0)]},
		{"kind": "box", "sheet": "front", "group": "object", "from": Vector2(952.0, 457.0), "to": Vector2(1036.0, 463.0), "h": 12.0, "fill": Color("#C6EA52"), "text": "VISUALIZED", "style": &"role", "font": 10.0, "text_at": Vector2(4.0, 10.0), "color": Color(1.0, 1.0, 1.0, 0.75), "slide": [120.68, 0.36, Vector2(240.0, 0.0)]},
		{"kind": "box", "sheet": "front", "group": "object", "from": Vector2(966.0, 479.0), "to": Vector2(1064.0, 485.0), "h": 12.0, "fill": PALE, "slide": [120.72, 0.36, Vector2(240.0, 0.0)]},
		{"kind": "box", "sheet": "front", "group": "object", "from": Vector2(952.0, 495.0), "to": Vector2(1036.0, 501.0), "h": 12.0, "fill": INK, "text": "VISUALIZED", "style": &"role", "font": 10.0, "text_at": Vector2(4.0, 10.0), "color": WHITE, "slide": [120.76, 0.36, Vector2(240.0, 0.0)]},

		# 白底的标签：白板淡入，上面一行小字，大字收起来换词
		{"kind": "box", "sheet": "front", "group": "object", "from": Vector2(895.0, 533.0), "to": Vector2(1250.0, 533.0), "h": 94.0, "fill": Color(0.985, 0.985, 0.98, 0.8), "shadow": SHADOW_FLOAT, "fade": [117.64, 0.16]},
		{"kind": "box", "sheet": "front", "group": "object", "from": Vector2(945.0, 545.0), "to": Vector2(1100.0, 545.0), "h": 20.0, "fill": CLEAR, "text": "STUDY / EXPLOIT", "style": &"name", "font": 19.0, "text_at": Vector2(0.0, 17.0), "color": Color(0.46, 0.47, 0.46, 0.95), "flick": 117.72},
		{"kind": "box", "sheet": "front", "group": "object", "from": Vector2(948.0, 565.0), "to": Vector2(1240.0, 565.0), "h": 48.0, "fill": CLEAR, "text": "ORIGINIUM", "style": &"name", "font": 56.0, "text_at": Vector2(0.0, 41.0), "color": INK,
			"open_y": WORDS_OPEN,
			"texts": [[118.92, "SUNLIGHT"], [119.76, "GEOTHERM"], [120.88, "BIOTHERM"], [122.0, "ENERGY"]]},

		# 主任卡那一段：名牌在左，玻璃片、立绘在右
		{"kind": "group", "sheet": "front", "group": "director", "at": REF_DIRECTOR, "pivot": Vector2(1190.0, 500.0), "scale_in": [130.36, 0.5, 0.25], "show": 130.36, "children": [
			{"kind": "box", "from": Vector2(1118.0, 432.0), "to": Vector2(1262.0, 440.0), "h": 130.0, "fill": Color(0.97, 0.97, 0.96, 0.88), "shadow": SHADOW_FLOAT},
		]},
		{"kind": "group", "sheet": "front", "group": "director", "at": REF_DIRECTOR, "pivot": Vector2(1100.0, 340.0), "scale_in": [130.68, 0.44, 0.3], "show": 130.6, "children": [
			{"kind": "box", "from": Vector2(826.0, 342.0), "to": Vector2(1372.0, 320.0), "h": 110.0, "fill": Color(0.985, 0.985, 0.975, 0.97), "shadow": SHADOW_FLOAT},
			{"kind": "box", "from": Vector2(826.0, 284.0), "to": Vector2(1372.0, 250.0), "h": 58.0, "fill": INK, "text": "FERDINAND CLOONEY", "style": &"role", "font": 47.0, "stretch": 1.07, "text_at": Vector2(20.0, 46.0), "color": WHITE},
			{"kind": "image", "from": Vector2(845.0, 375.0), "to": Vector2(948.0, 432.0), "image": "mark_dark_nrg.png"},
		]},
		{"kind": "group", "sheet": "front", "group": "director", "at": REF_DIRECTOR, "pivot": Vector2(1190.0, 500.0), "scale_in": [130.36, 0.5, 0.25], "show": 130.36, "children": [
			{"kind": "image", "from": Vector2(1128.0, 436.0), "to": Vector2(1252.0, 512.0), "image": "infinity_nrg.png"},
		]},
		{"kind": "box", "sheet": "front", "group": "director", "at": REF_DIRECTOR, "from": Vector2(1104.0, 362.0), "to": Vector2(1360.0, 376.0), "fill": CLEAR, "text": "PERSONAL INFORMATION LOADED  ■", "style": &"role", "font": 16.0, "text_at": Vector2(0.0, 15.0), "color": GRAY_TEXT, "type": [131.92, 0.72]},
		{"kind": "box", "sheet": "front", "group": "director", "at": REF_DIRECTOR, "from": Vector2(1205.0, 215.0), "to": Vector2(1370.0, 200.0), "h": 28.0, "fill": INK, "text": "DIRECTOR", "style": &"role", "font": 25.0, "text_at": Vector2(25.0, 25.0), "color": WHITE, "slide": [130.28, 0.5, Vector2(620.0, -40.0)], "blink": [136.36]},
		{"kind": "box", "sheet": "front", "group": "director", "at": REF_DIRECTOR, "from": Vector2(963.0, 522.0), "to": Vector2(1100.0, 542.0), "fill": CLEAR, "text": "■ NRG–001", "style": &"name", "font": 24.0, "stretch": 1.1, "text_at": Vector2(0.0, 15.0), "color": Color("#3A3C3A"), "type": [131.12, 0.36]},
		{"kind": "box", "sheet": "front", "group": "director", "at": REF_DIRECTOR, "from": Vector2(973.0, 543.0), "to": Vector2(1100.0, 563.0), "fill": CLEAR, "text": "■ NRG–001", "style": &"name", "font": 24.0, "stretch": 1.1, "text_at": Vector2(0.0, 15.0), "color": Color(0.6, 0.6, 0.6, 0.4), "blur": 1.5, "fade": [131.4, 0.3]},
		{"kind": "box", "sheet": "front", "group": "director", "at": REF_DIRECTOR, "from": Vector2(862.0, 605.0), "to": Vector2(1320.0, 610.0), "h": 240.0, "fill": Color(0.985, 0.985, 0.975, 0.42), "open_x": [[132.72, 0.56, 0.0, 1.0]], "from_right": true, "show": 132.72},
		{"kind": "box", "sheet": "front", "group": "director", "at": REF_DIRECTOR, "from": Vector2(898.0, 655.0), "to": Vector2(1100.0, 740.0), "fill": CLEAR, "text": "INFO", "style": &"name", "font": 88.0, "text_at": Vector2(4.0, 76.0), "color": Color(1.0, 1.0, 1.0, 0.9), "blur": 2.5, "fade": [133.4, 0.3]},
		{"kind": "rings", "sheet": "front", "group": "director", "at": Vector2(983.0, 755.0), "ref": REF_DIRECTOR, "radius": 13.0, "line": 4.0, "count": 3, "spacing": 38.0, "fade": [133.9, 0.3]},
		{"kind": "box", "sheet": "front", "group": "director", "at": REF_DIRECTOR, "from": Vector2(1100.0, 645.0), "to": Vector2(1258.0, 650.0), "h": 150.0, "fill": Color(1.0, 1.0, 1.0, 0.98), "open_y": [[133.68, 0.36, 0.02, 1.0]], "show": 133.68},
		{"kind": "box", "sheet": "front", "group": "director", "at": REF_DIRECTOR, "from": Vector2(1103.0, 652.0), "to": Vector2(1254.0, 656.0), "h": 17.0, "fill": INK, "text": "PROFILE", "style": &"role", "font": 12.0, "text_at": Vector2(4.0, 13.0), "color": WHITE, "open_x": [[133.84, 0.3, 0.0, 1.0]]},
		{"kind": "box", "sheet": "front", "group": "director", "at": REF_DIRECTOR, "from": Vector2(1105.0, 676.0), "to": Vector2(1160.0, 696.0), "fill": CLEAR, "text": "RACE", "style": &"role", "font": 17.0, "text_at": Vector2(0.0, 15.0), "color": GRAY_TEXT, "type": [134.9, 0.2]},
		{"kind": "box", "sheet": "front", "group": "director", "at": REF_DIRECTOR, "from": Vector2(1162.0, 674.0), "to": Vector2(1258.0, 700.0), "fill": CLEAR, "text": "FELINE", "style": &"role", "font": 20.0, "text_at": Vector2(0.0, 21.0), "color": Color("#2A2C2A"), "type": [135.12, 0.36]},
		{"kind": "box", "sheet": "front", "group": "director", "at": REF_DIRECTOR, "from": Vector2(1105.0, 704.0), "to": Vector2(1160.0, 724.0), "fill": CLEAR, "text": "HEIGHT", "style": &"role", "font": 17.0, "text_at": Vector2(0.0, 15.0), "color": GRAY_TEXT, "type": [135.56, 0.24]},
		{"kind": "box", "sheet": "front", "group": "director", "at": REF_DIRECTOR, "from": Vector2(1162.0, 702.0), "to": Vector2(1258.0, 728.0), "fill": CLEAR, "text": "182CM", "style": &"role", "font": 20.0, "text_at": Vector2(0.0, 20.0), "color": Color("#2A2C2A"), "type": [135.9, 0.6]},
		{"kind": "box", "sheet": "front", "group": "director", "at": REF_DIRECTOR, "from": Vector2(1105.0, 732.0), "to": Vector2(1160.0, 752.0), "fill": CLEAR, "text": "POB", "style": &"role", "font": 17.0, "text_at": Vector2(0.0, 15.0), "color": GRAY_TEXT, "type": [136.72, 0.2]},
		{"kind": "box", "sheet": "front", "group": "director", "at": REF_DIRECTOR, "from": Vector2(1162.0, 730.0), "to": Vector2(1262.0, 756.0), "fill": CLEAR, "text": "COLUMBIA", "style": &"role", "font": 19.0, "text_at": Vector2(0.0, 20.0), "color": Color("#2A2C2A"), "type": [137.12, 0.5]},
		{"kind": "box", "sheet": "front", "group": "director", "at": REF_DIRECTOR, "from": Vector2(1103.0, 756.0), "to": Vector2(1256.0, 770.0), "fill": INK, "open_x": [[133.96, 0.4, 0.0, 1.0]], "thin": 2.5},
		{"kind": "box", "sheet": "front", "group": "director", "at": REF_DIRECTOR, "from": Vector2(1165.0, 770.0), "to": Vector2(1258.0, 790.0), "fill": CLEAR, "text": "RHINE LAB LLC.", "style": &"role", "font": 14.0, "text_at": Vector2(0.0, 14.0), "color": Color(0.62, 0.62, 0.61, 1.0), "flick": 134.04},
		{"kind": "box", "sheet": "front", "group": "director", "at": REF_DIRECTOR, "from": Vector2(1572.0, 745.0), "to": Vector2(1828.0, 755.0), "h": 20.0, "fill": Color("#141716"), "open_x": [[135.3, 0.56, 0.0, 1.0]]},
	],
}
