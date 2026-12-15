extends RefCounted
## 第三科 ORIG 的全部数据（139.56–161.52s，docs/lab-notes/R4-orig.md）。写法和 nrg.gd 一样：时间是原片秒数，印刷的位置是原片屏幕像素，在 ref 那一刻量的。

const REF_OBJECT := 145.0
const REF_DIRECTOR := 155.0
const INK := Color("#1D2422")
const TITLE_INK := Color("#1A201F")
const WHITE := Color(0.98, 0.98, 0.97, 1.0)
const PALE := Color(0.97, 0.97, 0.96, 0.55)
const SOFT_WHITE := Color(0.99, 0.99, 0.985, 0.92)
const GRAY_TEXT := Color("#3E3F3D")
const FAINT_TEXT := Color(0.55, 0.56, 0.55, 0.9)
const SHADOW := Color(0.2, 0.18, 0.16, 0.26)
const CLEAR := Color(0.0, 0.0, 0.0, 0.0)
const ORANGE := Color(0.965, 0.72, 0.42, 1.0)
const STRIPE_WHITE := Color(1.0, 1.0, 1.0, 0.7)

const SHADOW_FLOAT := {"offset": Vector2(8.0, 12.0), "blur": 12.0, "color": SHADOW}

const DATA := {
	"id": "orig",
	"t_start": 139.56,
	"t_end": 161.52,
	# 面板的推近：147.7 是 1 倍（右边缘 143→159s 每秒 2.19 px）
	"drift_ref": 147.7,
	"drift_per_sec": 0.0022,

	# ---- 科室方块：左边缘的 x（量的）。这一科的方块比另外几科小一点（暗区 388×278），素材按含白边裁，放大 2% ----
	"tile_image": "tile_orig.png",
	"tile_keys": [
		[139.56, 1868.0], [139.6, 1780.0], [139.64, 1670.0], [139.68, 1575.0], [139.72, 1497.0], [139.76, 1458.0], [139.8, 1429.0], [139.84, 1407.0], [139.88, 1392.0], [139.92, 1382.0], [139.96, 1377.0], [140.0, 1374.0], [140.68, 1370.0],
		[140.72, 1330.0], [140.76, 1132.0], [140.8, 900.0], [140.84, 742.0], [140.88, 633.0], [140.92, 555.0], [140.96, 496.0], [141.0, 452.0], [141.04, 419.0], [141.08, 394.0], [141.12, 377.0], [141.16, 366.0], [141.2, 360.0], [141.24, 358.0], [160.84, 251.0],
		[160.88, 225.0], [160.92, 143.0], [160.96, 18.0], [161.0, -230.0], [161.04, -480.0],
	],

	# ---- 左栏 ----
	"status": "ORIGINIUM ART SECTION",
	"t_status_erase": 141.04,
	"t_status_type": 141.14,
	"t_status_out": 160.64,
	"t_status_idle": 161.0,
	"rail_keys": [
		[139.52, 540.0], [139.8, 504.0], [140.2, 460.0], [140.6, 418.0], [141.0, 380.0], [141.4, 346.0], [141.8, 316.0], [142.2, 292.0], [142.6, 270.0], [143.0, 252.0], [143.4, 238.0], [143.8, 226.0], [144.2, 216.0], [144.6, 210.0], [145.0, 206.0], [145.6, 204.0], [145.8, 212.0], [146.0, 224.0], [146.2, 242.0], [146.6, 286.0], [147.0, 334.0], [147.4, 384.0], [147.6, 402.0], [148.4, 500.0], [149.4, 610.0], [150.4, 665.0], [151.2, 690.0], [151.6, 698.0], [151.9, 704.0], [152.4, 710.0], [154.0, 694.0], [156.2, 396.0], [156.6, 356.0], [157.0, 322.0], [157.4, 292.0], [157.8, 268.0], [158.2, 248.0], [158.6, 232.0], [159.0, 220.0], [159.4, 212.0], [159.8, 206.0], [160.2, 204.0], [160.4, 206.0], [160.6, 216.0], [161.0, 254.0], [161.4, 306.0], [161.52, 323.0],
	],
	# [字, x, 第一次出现的时刻, 打字的时长, 提前清掉的时刻（可选）]。一段滚到上面就从头再打一遍（151.44）
	"micro_top": [
		["COLOMBIA'S LARGEST DIGITAL COLLECTION OF CLINICAL RECORDS,", 63.0, 0.0, 142.4, 1.0, 151.44],
		["BIOLOGICAL INFORMATION AND UP-TO-DATE RESEARCH PROJECTS", 63.0, 7.0, 143.4, 1.0, 151.44],
		["ALL VISUALIZED THROUGH INTERACTIVE TOOLS", 63.0, 14.0, 144.4, 0.8, 151.44],
		["COLOMBIA'S LARGEST DIGITAL COLLECTION OF CLINICAL RECORDS,", 63.0, 55.0, 143.2, 1.0, 151.44],
		["BIOLOGICAL INFORMATION AND UP-TO-DATE RESEARCH PROJECTS", 63.0, 62.0, 144.3, 1.0, 151.44],
		["ALL VISUALIZED THROUGH INTERACTIVE TOOLS", 63.0, 69.0, 145.3, 0.8, 151.44],
		["COLOMBIA'S LARGEST DIGITAL COLLECTION OF CLINICAL RECORDS,", 63.0, 0.0, 151.44, 0.6],
		["BIOLOGICAL INFORMATION AND UP-TO-DATE RESEARCH PROJECTS", 63.0, 7.0, 151.9, 0.6],
		["ALL VISUALIZED THROUGH INTERACTIVE TOOLS", 63.0, 14.0, 152.4, 0.6],
		["COLOMBIA'S LARGEST DIGITAL COLLECTION OF CLINICAL RECORDS,", 63.0, 70.0, 155.6, 1.0],
		["BIOLOGICAL INFORMATION AND UP-TO-DATE RESEARCH PROJECTS", 63.0, 77.0, 156.6, 1.0],
		["ALL VISUALIZED THROUGH INTERACTIVE TOOLS", 63.0, 84.0, 157.6, 0.8],
	],
	"micro_top_keys": [[142.4, 550.0], [146.0, 491.0], [149.0, 440.0], [151.4, 416.0], [151.44, 538.0], [159.0, 438.0], [161.52, 428.0]],
	"micro_bottom": [
		["SEARCHING", 60.0, 0.0, 141.3, 0.3],
		["READING [RHINE LAB SCIENTIFIC RESEARCH SECTIONS]", 60.0, 7.0, 141.7, 1.0],
		["VISUALIZING, PLEASE WAIT", 60.0, 14.0, 143.1, 0.6],
		["WELCOME TO [COMPONENTS CONTROL SECTION]", 60.0, 21.0, 153.1, 0.8],
		["PLEASE NOTE THAT ONLY GENERAL ACCESS", 60.0, 28.0, 154.1, 0.8],
	],
	"micro_bottom_keys": [[141.3, 737.0], [153.1, 737.0], [158.0, 755.0], [161.52, 755.0]],
	"t_micro_out": 161.52,
	# 左栏上面那个黑条连闪两下的时刻（原片逐帧量的，相位都是 灭 亮 灭 亮、每 0.12s 翻一次），同时下面的小字清掉重打
	"column_blinks": [141.16, 145.12, 146.24, 151.6, 155.76],
	# 屏幕右缘中下的小图标（四个朝右的三角）：闪进来的时刻、左边那个三角左边缘的 x 和图标中心的 y（闪进来那一帧）、连闪两下的时刻（可选）。之后一直往右下漂，漂出屏幕
	"arrow": {"in": 151.04, "at": Vector2(1831.0, 901.0), "blink": [155.08]},

	# ---- 卡片：接着上一科累加（NRG 走到 37），这一科走到 55 ----
	"chain_waves": [[151.0, 1.25, 1.0], [153.0, 1.2, 0.0], [155.0, 1.25, 1.0], [156.9, 1.25, 0.0]],
	"chain_scroll": [[139.7, 37.0], [145.0, 37.0], [145.2, 37.3], [145.6, 39.2], [146.2, 43.3], [146.8, 45.4], [147.2, 45.72], [147.6, 45.9], [148.0, 46.0], [158.6, 46.0], [159.0, 47.5], [159.6, 51.4], [160.2, 54.0], [160.6, 54.6], [160.92, 54.8], [161.2, 54.93], [161.4, 54.98], [161.8, 55.0]],

	# ---- 面板 ----
	"t_stack_in": 140.76,
	"stack_in_sec": 0.52,
	"t_stack_out": 160.8,
	"stack_out_sec": 0.54,
	"t_object_out": 145.84,
	"object_out_sec": 0.4,
	# 夹在玻璃板和物体之间的一层印刷：橙条要压在源石后面，标题又压在源石前面
	"mid_sheet": {"z": 0.4, "from": Vector2(880.0, 20.0), "to": Vector2(1890.0, 1000.0), "sort": 100.0},

	# ---- 物体 ----
	"object_script": "res://lab/departments/object_orig.gd",
	"object_ref": REF_OBJECT,
	"object_config": {
		"material": "res://addons/vitrine/materials/shard_crystal.tres",
		"shadow_shader": "res://addons/vitrine/shaders/shard_shadow.gdshader",
		"glint_shader": "res://addons/vitrine/shaders/shard_glint.gdshader",
		"veil_shader": "res://addons/vitrine/shaders/shard_veil_mul.gdshader",
		"priority": 2,
		"layers": 3,
		"half_height": 3.77,
		"half_width": 1.5,
		"blades": 115,
		"chips": 60,
		"fragments": 32,
		"frame_size": 1.9,
		"bar_height": 0.5,
		"shadow_sort": 200.0,
		"glint_sort": 300.0,
		"screen_points": {"center": [Vector2(1388.0, 552.0), 1.0], "frame": [Vector2(1388.0, 478.0), 1.2], "veil_a": [Vector2(1403.0, 498.0), 1.25], "veil_b": [Vector2(1730.0, 688.0), 1.25]},
		# 标题后面的白板（显示值里混多少白）、什么时候出来（reveal 的比例）
		"veil_alpha": 0.42,
		"veil_from": 0.63,
		"veil_span": 0.13,
	},
	"t_object_reveal": 141.06,
	"object_reveal_sec": 0.98,
	# 每秒约 18°（碎片横着走的速度量的）
	"object_spin_keys": [[141.12, -70.0], [145.0, 0.0], [146.4, 25.0]],

	# ---- 主任卡的玻璃片 ----
	"pane_rect": [Vector2(920.0, 195.0), Vector2(1350.0, 690.0)],
	"pane_ref": 150.6,
	"pane_z": 0.5,
	"pane_print": "portrait_orig.png",
	"pane_print_rect": Vector4(0.0, 0.0, 1.0, 1.0),
	"t_pane_in": 146.72,
	# 量的（左边缘换算到面板横向）：沿面板滑进来，前面还有一层浅绿的影子（夹层印刷）
	"pane_path": [[146.72, 16.0, 0.0], [146.84, 12.0, 0.0], [146.96, 7.6, 0.0], [147.08, 4.3, 0.0], [147.2, 2.4, 0.0], [147.32, 1.4, 0.0], [147.44, 0.3, 0.0], [147.56, 0.2, 0.0], [147.8, 0.0, 0.0]],
	"pane_blur_keys": [[146.68, 0.0], [146.8, 0.012], [146.96, 0.008], [147.16, 0.003], [147.3, 0.0]],
	"t_pane_wipe": 149.1,
	"pane_wipe_sec": 0.5,

	# ---- 字幕 ----
	"captions": [
		["源石技藝應用科", 139.64, 141.44],
		["研究內容為源石技藝的基礎原理及應用", 141.44, 146.24],
		["其負責人多蘿西·弗蘭克斯女士與斐爾迪南·克魯尼先生恰好相反", 146.24, 152.2],
		["頗具理想主義色彩, 夢想借助技術抹平人與人之間的源石技藝天賦差異", 152.76, 160.92],
	],

	# ---- 印刷 ----
	"prints": [
		# 玻璃板上的螺丝孔
		{"kind": "rings", "sheet": "front", "group": "always", "at": Vector2(897.0, 212.0), "radius": 13.0, "line": 4.0, "count": 1, "spacing": 0.0, "color": Color(1.0, 1.0, 1.0, 0.8), "dim": Color(0.65, 0.65, 0.63, 0.7)},

		# 夹层：面板上的六边形（右半边，往左淡出）
		{"kind": "hexes", "sheet": "mid", "group": "always", "ref": REF_OBJECT, "from": Vector2(1040.0, 60.0), "to": Vector2(1880.0, 60.0), "h": 900.0, "cell": 38.0, "line": 1.6, "color": Color(1.0, 1.0, 1.0, 0.18), "fade_x": Vector2(0.38, 0.7)},

		# 夹层：橙色斜纹条、白色斜纹压在里面，源石压在它上面。从左往右长出来
		{"kind": "box", "sheet": "mid", "group": "object", "at": REF_OBJECT, "from": Vector2(1060.0, 416.0), "to": Vector2(1532.0, 395.0), "h": 84.0, "fill": ORANGE, "blur": 2.5, "open_x": [[142.16, 0.4, 0.0, 1.0]]},
		{"kind": "hatch", "sheet": "mid", "group": "object", "at": REF_OBJECT, "from": Vector2(1100.0, 432.0), "to": Vector2(1218.0, 426.0), "h": 60.0, "color": STRIPE_WHITE, "spacing": 34.0, "width": 13.0, "blur": 3.0, "fade": [142.36, 0.2]},
		{"kind": "box", "sheet": "mid", "group": "object", "at": REF_OBJECT, "from": Vector2(1215.0, 428.0), "to": Vector2(1310.0, 424.0), "h": 58.0, "fill": STRIPE_WHITE, "blur": 3.0, "fade": [142.36, 0.2]},

		# 左边模糊的 001 小牌
		{"kind": "box", "sheet": "front", "group": "object", "at": REF_OBJECT, "from": Vector2(945.0, 420.0), "to": Vector2(1042.0, 416.0), "h": 84.0, "fill": Color(0.99, 0.99, 0.98, 0.7), "blur": 4.0, "fade": [142.3, 0.3]},
		{"kind": "box", "sheet": "front", "group": "object", "at": REF_OBJECT, "from": Vector2(955.0, 428.0), "to": Vector2(1030.0, 428.0), "h": 26.0, "fill": CLEAR, "text": "001 /", "style": &"name", "font": 22.0, "text_at": Vector2(0.0, 21.0), "color": Color(0.5, 0.5, 0.49, 0.75), "blur": 3.0, "fade": [142.3, 0.3]},
		{"kind": "box", "sheet": "front", "group": "object", "at": REF_OBJECT, "from": Vector2(1024.0, 487.0), "to": Vector2(1036.0, 499.0), "fill": Color(0.98, 0.68, 0.36, 0.9), "blur": 2.0, "fade": [142.3, 0.3]},

		# 斜纹小方块：从左上角长出来
		{"kind": "group", "sheet": "front", "group": "object", "at": REF_OBJECT, "pivot": Vector2(1071.0, 378.0), "scale_in": [141.6, 0.44, 0.08], "show": 141.6, "children": [
			{"kind": "hatch", "from": Vector2(1071.0, 378.0), "to": Vector2(1153.0, 373.0), "h": 86.0, "color": Color(0.28, 0.29, 0.29, 0.95), "spacing": 20.0, "width": 9.0},
		]},

		# SECTION PROFILE 和左下的小字
		{"kind": "box", "sheet": "front", "group": "object", "at": REF_OBJECT, "from": Vector2(883.0, 270.0), "to": Vector2(1178.0, 270.0), "h": 27.0, "fill": SOFT_WHITE, "text": "SECTION  PROFILE", "style": &"role", "font": 15.0, "text_at": Vector2(18.0, 13.0), "color": GRAY_TEXT, "open_x": [[141.12, 0.4, 0.0, 1.0]], "type": [141.36, 0.3], "shadow": SHADOW_FLOAT},
		{"kind": "box", "sheet": "front", "group": "object", "at": REF_OBJECT, "from": Vector2(860.0, 827.0), "to": Vector2(866.0, 833.0), "fill": INK, "flick": 140.76},
		{"kind": "box", "sheet": "front", "group": "object", "at": REF_OBJECT, "from": Vector2(869.0, 825.0), "to": Vector2(1030.0, 845.0), "fill": CLEAR, "text": "ORIGINIUM ART SECTION", "style": &"name", "font": 14.0, "text_at": Vector2(0.0, 14.0), "color": INK, "type": [140.8, 0.5]},
		{"kind": "box", "sheet": "front", "group": "object", "at": REF_OBJECT, "from": Vector2(880.0, 849.0), "to": Vector2(1040.0, 869.0), "fill": CLEAR, "text": "ORIGINIUM ART SECTION", "style": &"role", "font": 15.0, "text_at": Vector2(0.0, 13.0), "color": Color(0.6, 0.6, 0.6, 0.45), "blur": 1.5, "fade": [141.1, 0.3]},

		# 右上角两条，从右往左展开
		{"kind": "box", "sheet": "front", "group": "object", "at": REF_OBJECT, "from": Vector2(1580.0, 225.0), "to": Vector2(1800.0, 225.0), "h": 21.0, "fill": Color("#5A5C5A"), "outline": 2.5, "text": "GENERAL ACCESS CONTENT", "style": &"role", "font": 13.0, "text_at": Vector2(14.0, 15.0), "color": Color("#4A4C4A"), "open_x": [[141.4, 0.5, 0.0, 1.0]], "from_right": true, "type": [142.2, 0.5]},
		{"kind": "box", "sheet": "front", "group": "object", "at": REF_OBJECT, "from": Vector2(1580.0, 262.0), "to": Vector2(1802.0, 262.0), "h": 22.0, "fill": Color("#7B7C7A"), "text": "RHINE LAB.LLC.", "style": &"name", "font": 24.0, "text_at": Vector2(16.0, 20.0), "color": WHITE, "open_x": [[141.84, 0.4, 0.0, 1.0]], "from_right": true, "type": [142.5, 0.4]},

		# 左边一摞小条，从右边飞进来
		{"kind": "box", "sheet": "front", "group": "object", "at": REF_OBJECT, "from": Vector2(889.0, 541.0), "to": Vector2(969.0, 541.0), "h": 12.0, "fill": WHITE, "text": "DATA", "style": &"role", "font": 10.0, "text_at": Vector2(4.0, 9.0), "color": FAINT_TEXT, "slide": [141.56, 0.36, Vector2(240.0, 0.0)]},
		{"kind": "box", "sheet": "front", "group": "object", "at": REF_OBJECT, "from": Vector2(901.0, 561.0), "to": Vector2(982.0, 561.0), "h": 12.0, "fill": PALE, "blur": 1.0, "slide": [141.6, 0.36, Vector2(240.0, 0.0)]},
		{"kind": "box", "sheet": "front", "group": "object", "at": REF_OBJECT, "from": Vector2(889.0, 578.0), "to": Vector2(969.0, 578.0), "h": 12.0, "fill": WHITE, "text": "DATA", "style": &"role", "font": 10.0, "text_at": Vector2(4.0, 9.0), "color": FAINT_TEXT, "slide": [141.64, 0.36, Vector2(240.0, 0.0)]},
		{"kind": "box", "sheet": "front", "group": "object", "at": REF_OBJECT, "from": Vector2(889.0, 596.0), "to": Vector2(969.0, 596.0), "h": 12.0, "fill": Color("#C6EA52"), "text": "VISUALIZED", "style": &"role", "font": 10.0, "text_at": Vector2(4.0, 10.0), "color": Color(1.0, 1.0, 1.0, 0.75), "slide": [141.68, 0.36, Vector2(240.0, 0.0)]},
		{"kind": "box", "sheet": "front", "group": "object", "at": REF_OBJECT, "from": Vector2(901.0, 615.0), "to": Vector2(982.0, 615.0), "h": 12.0, "fill": PALE, "blur": 1.0, "slide": [141.72, 0.36, Vector2(240.0, 0.0)]},
		{"kind": "box", "sheet": "front", "group": "object", "at": REF_OBJECT, "from": Vector2(889.0, 632.0), "to": Vector2(969.0, 632.0), "h": 13.0, "fill": INK, "text": "VISUALIZED", "style": &"role", "font": 10.0, "text_at": Vector2(4.0, 10.0), "color": WHITE, "slide": [141.76, 0.36, Vector2(240.0, 0.0)]},
		{"kind": "box", "sheet": "front", "group": "object", "at": REF_OBJECT, "from": Vector2(901.0, 652.0), "to": Vector2(982.0, 652.0), "h": 12.0, "fill": Color(0.7, 0.7, 0.69, 0.4), "blur": 1.5, "slide": [141.8, 0.36, Vector2(240.0, 0.0)]},

		# 标题后面的白板在物体里（object_orig.gd 的 veil），这里是白板上一排小方块
		{"kind": "box", "sheet": "front", "group": "object", "at": REF_OBJECT, "from": Vector2(1438.0, 650.0), "to": Vector2(1452.0, 650.0), "h": 14.0, "fill": Color(0.45, 0.46, 0.45, 0.75), "flick": 141.72},
		{"kind": "box", "sheet": "front", "group": "object", "at": REF_OBJECT, "from": Vector2(1464.0, 650.0), "to": Vector2(1478.0, 650.0), "h": 14.0, "fill": Color(0.45, 0.46, 0.45, 0.75), "flick": 141.76},
		{"kind": "box", "sheet": "front", "group": "object", "at": REF_OBJECT, "from": Vector2(1488.0, 651.0), "to": Vector2(1502.0, 651.0), "h": 14.0, "fill": Color("#8B8D8C"), "outline": 1.6, "flick": 141.8},
		{"kind": "box", "sheet": "front", "group": "object", "at": REF_OBJECT, "from": Vector2(1514.0, 652.0), "to": Vector2(1528.0, 652.0), "h": 14.0, "fill": Color("#8B8D8C"), "outline": 1.6, "flick": 141.84},
		{"kind": "box", "sheet": "front", "group": "object", "at": REF_OBJECT, "from": Vector2(1540.0, 652.0), "to": Vector2(1554.0, 652.0), "h": 14.0, "fill": Color("#8B8D8C"), "outline": 1.6, "flick": 141.88},
		{"kind": "box", "sheet": "front", "group": "object", "at": REF_OBJECT, "from": Vector2(1566.0, 653.0), "to": Vector2(1580.0, 653.0), "h": 14.0, "fill": Color("#8B8D8C"), "outline": 1.6, "flick": 141.92},

		# 标题：压在源石上面。ORIGINIUM 从右边滑进来，条从中间长出来，ARTS 晚一点
		{"kind": "box", "sheet": "front", "group": "object", "at": REF_OBJECT, "from": Vector2(1690.0, 622.0), "to": Vector2(1790.0, 622.0), "h": 30.0, "fill": CLEAR, "text": "ARTS", "style": &"name", "font": 30.0, "text_at": Vector2(0.0, 27.0), "color": Color(0.5, 0.5, 0.5, 0.35), "blur": 3.0, "fade": [141.8, 0.3]},
		{"kind": "box", "sheet": "front", "group": "object", "at": REF_OBJECT, "from": Vector2(1358.0, 593.0), "to": Vector2(1648.0, 593.0), "h": 14.0, "fill": Color("#8B8D8C"), "outline": 2.5, "open_x": [[141.16, 0.3, 0.0, 1.0]]},
		{"kind": "box", "sheet": "front", "group": "object", "at": REF_OBJECT, "from": Vector2(1358.0, 593.0), "to": Vector2(1508.0, 593.0), "h": 14.0, "fill": Color("#4D4F4E"), "open_x": [[141.2, 0.36, 0.0, 1.0]]},
		{"kind": "box", "sheet": "front", "group": "object", "at": REF_OBJECT, "from": Vector2(1355.0, 526.0), "to": Vector2(1790.0, 526.0), "h": 66.0, "fill": CLEAR, "text": "ORIGINIUM", "style": &"name", "font": 78.0, "text_at": Vector2(0.0, 62.0), "color": TITLE_INK, "slide": [140.92, 0.6, Vector2(640.0, 0.0)]},
		{"kind": "box", "sheet": "front", "group": "object", "at": REF_OBJECT, "from": Vector2(1666.0, 595.0), "to": Vector2(1790.0, 595.0), "h": 34.0, "fill": CLEAR, "text": "ARTS", "style": &"name", "font": 45.0, "text_at": Vector2(0.0, 32.0), "color": TITLE_INK, "slide": [141.4, 0.5, Vector2(240.0, 0.0)]},

		# 引线：从源石上的点折到左边，字压在横线上
		{"kind": "callout", "sheet": "front", "group": "object", "at": REF_OBJECT, "anchor": Vector2(1333.0, 572.0), "elbow": Vector2(1153.0, 730.0), "line_end": Vector2(897.0, 716.0), "line": [142.44, 0.44], "dot": [142.44, 0.12]},
		{"kind": "box", "sheet": "front", "group": "object", "at": REF_OBJECT, "from": Vector2(897.0, 690.0), "to": Vector2(1160.0, 690.0), "h": 24.0, "fill": CLEAR, "text": "PRINICPLES & APPLICATION", "style": &"name", "font": 22.0, "text_at": Vector2(0.0, 20.0), "color": Color("#222524"), "type": [142.92, 0.4]},

		# 玻璃片前面那层浅绿的影子：从右边滑进来，停在玻璃片正后面，被它盖住
		{"kind": "box", "sheet": "mid", "group": "director", "at": 150.6, "from": Vector2(922.0, 197.0), "to": Vector2(1348.0, 197.0), "h": 470.0, "fill": Color(0.86, 0.95, 0.9, 0.8), "slide": [146.52, 0.9, Vector2(1500.0, 0.0)]},

		# 主任卡那一段：后面的板上模糊的大名字
		{"kind": "box", "sheet": "mid", "group": "director", "at": REF_DIRECTOR, "from": Vector2(1300.0, 92.0), "to": Vector2(1890.0, 92.0), "h": 76.0, "fill": Color(0.98, 0.98, 0.97, 0.32), "blur": 3.0, "fade": [148.4, 0.5]},
		{"kind": "box", "sheet": "mid", "group": "director", "at": REF_DIRECTOR, "from": Vector2(1340.0, 92.0), "to": Vector2(1890.0, 92.0), "h": 65.0, "fill": CLEAR, "text": "DOROTHY FRANKS", "style": &"name", "font": 72.0, "stretch": 1.07, "text_at": Vector2(4.0, 62.0), "color": Color(0.62, 0.62, 0.6, 0.34), "blur": 2.0, "fade": [148.4, 0.5]},

		# 主任卡那一段：∞ 小板先长出来，压在名牌下面
		{"kind": "group", "sheet": "front", "group": "director", "at": REF_DIRECTOR, "pivot": Vector2(1770.0, 495.0), "scale_in": [148.16, 0.56, 0.1], "show": 148.16, "children": [
			{"kind": "box", "from": Vector2(1675.0, 420.0), "to": Vector2(1865.0, 420.0), "h": 150.0, "fill": Color(0.97, 0.97, 0.96, 0.88), "shadow": SHADOW_FLOAT},
			{"kind": "image", "from": Vector2(1690.0, 424.0), "to": Vector2(1850.0, 512.0), "image": "infinity_orig.png"},
		]},
		{"kind": "group", "sheet": "front", "group": "director", "at": REF_DIRECTOR, "pivot": Vector2(1560.0, 365.0), "scale_in": [148.44, 0.5, 0.3], "show": 148.44, "children": [
			{"kind": "box", "from": Vector2(1293.0, 364.0), "to": Vector2(1858.0, 364.0), "h": 99.0, "fill": Color(0.985, 0.985, 0.975, 0.97), "shadow": SHADOW_FLOAT},
			{"kind": "box", "from": Vector2(1291.0, 299.0), "to": Vector2(1858.0, 299.0), "h": 65.0, "fill": INK, "text": "DOROTHY FRANKS", "style": &"role", "font": 52.0, "stretch": 1.07, "text_at": Vector2(24.0, 50.0), "color": WHITE},
			{"kind": "image", "from": Vector2(1316.0, 384.0), "to": Vector2(1456.0, 442.0), "image": "mark_dark_orig.png"},
		]},
		{"kind": "box", "sheet": "front", "group": "director", "at": REF_DIRECTOR, "from": Vector2(1550.0, 386.0), "to": Vector2(1850.0, 402.0), "fill": CLEAR, "text": "PERSONAL INFORMATION LOADED  ■", "style": &"role", "font": 16.0, "text_at": Vector2(0.0, 15.0), "color": GRAY_TEXT, "type": [150.04, 0.72]},
		{"kind": "box", "sheet": "front", "group": "director", "at": REF_DIRECTOR, "from": Vector2(1293.0, 248.0), "to": Vector2(1450.0, 248.0), "h": 28.0, "fill": INK, "text": "DIRECTOR", "style": &"role", "font": 25.0, "text_at": Vector2(25.0, 25.0), "color": WHITE, "slide": [148.16, 0.6, Vector2(620.0, -40.0)], "blink": [158.2]},
		{"kind": "box", "sheet": "front", "group": "director", "at": REF_DIRECTOR, "from": Vector2(1385.0, 518.0), "to": Vector2(1540.0, 540.0), "fill": CLEAR, "text": "■ ORIG–001", "style": &"name", "font": 24.0, "stretch": 1.1, "text_at": Vector2(0.0, 15.0), "color": Color("#3A3C3A"), "type": [149.0, 0.36]},
		{"kind": "box", "sheet": "front", "group": "director", "at": REF_DIRECTOR, "from": Vector2(1396.0, 541.0), "to": Vector2(1540.0, 561.0), "fill": CLEAR, "text": "■ ORIG–001", "style": &"name", "font": 24.0, "stretch": 1.1, "text_at": Vector2(0.0, 15.0), "color": Color(0.6, 0.6, 0.6, 0.4), "blur": 1.5, "fade": [149.3, 0.3]},
		{"kind": "box", "sheet": "front", "group": "director", "at": REF_DIRECTOR, "from": Vector2(1294.0, 580.0), "to": Vector2(1866.0, 580.0), "h": 232.0, "fill": Color(0.985, 0.985, 0.975, 0.42), "open_x": [[150.72, 0.5, 0.0, 1.0]], "from_right": true, "show": 150.72},
		{"kind": "box", "sheet": "front", "group": "director", "at": REF_DIRECTOR, "from": Vector2(1348.0, 642.0), "to": Vector2(1580.0, 728.0), "fill": CLEAR, "text": "INFO", "style": &"name", "font": 88.0, "text_at": Vector2(4.0, 78.0), "color": Color(1.0, 1.0, 1.0, 0.97), "blur": 1.2, "fade": [151.4, 0.3]},
		{"kind": "rings", "sheet": "front", "group": "director", "at": Vector2(1450.0, 757.0), "ref": REF_DIRECTOR, "radius": 13.0, "line": 4.0, "count": 3, "spacing": 48.0, "fade": [151.7, 0.3]},
		{"kind": "box", "sheet": "front", "group": "director", "at": REF_DIRECTOR, "from": Vector2(1590.0, 635.0), "to": Vector2(1797.0, 635.0), "h": 155.0, "fill": Color(1.0, 1.0, 1.0, 0.98), "open_y": [[151.48, 0.36, 0.02, 1.0]], "show": 151.48},
		{"kind": "box", "sheet": "front", "group": "director", "at": REF_DIRECTOR, "from": Vector2(1598.0, 643.0), "to": Vector2(1787.0, 643.0), "h": 20.0, "fill": INK, "text": "PROFILE", "style": &"role", "font": 13.0, "text_at": Vector2(4.0, 15.0), "color": WHITE, "open_x": [[151.6, 0.3, 0.0, 1.0]]},
		{"kind": "box", "sheet": "front", "group": "director", "at": REF_DIRECTOR, "from": Vector2(1600.0, 671.0), "to": Vector2(1660.0, 693.0), "fill": CLEAR, "text": "RACE", "style": &"role", "font": 18.0, "text_at": Vector2(0.0, 16.0), "color": GRAY_TEXT, "type": [152.56, 0.2]},
		{"kind": "box", "sheet": "front", "group": "director", "at": REF_DIRECTOR, "from": Vector2(1671.0, 671.0), "to": Vector2(1790.0, 697.0), "fill": CLEAR, "text": "ZALAK", "style": &"role", "font": 21.0, "text_at": Vector2(0.0, 21.0), "color": Color("#2A2C2A"), "type": [153.0, 0.4]},
		{"kind": "box", "sheet": "front", "group": "director", "at": REF_DIRECTOR, "from": Vector2(1600.0, 701.0), "to": Vector2(1668.0, 723.0), "fill": CLEAR, "text": "HEIGHT", "style": &"role", "font": 18.0, "text_at": Vector2(0.0, 16.0), "color": GRAY_TEXT, "type": [153.4, 0.24]},
		{"kind": "box", "sheet": "front", "group": "director", "at": REF_DIRECTOR, "from": Vector2(1670.0, 701.0), "to": Vector2(1790.0, 727.0), "fill": CLEAR, "text": "170CM", "style": &"role", "font": 20.0, "text_at": Vector2(0.0, 20.0), "color": Color("#2A2C2A"), "type": [154.2, 0.5]},
		{"kind": "box", "sheet": "front", "group": "director", "at": REF_DIRECTOR, "from": Vector2(1600.0, 729.0), "to": Vector2(1660.0, 751.0), "fill": CLEAR, "text": "POB", "style": &"role", "font": 18.0, "text_at": Vector2(0.0, 16.0), "color": GRAY_TEXT, "type": [154.72, 0.2]},
		{"kind": "box", "sheet": "front", "group": "director", "at": REF_DIRECTOR, "from": Vector2(1670.0, 729.0), "to": Vector2(1795.0, 755.0), "fill": CLEAR, "text": "COLUMBIA", "style": &"role", "font": 19.0, "text_at": Vector2(0.0, 20.0), "color": Color("#2A2C2A"), "type": [155.4, 0.5]},
		{"kind": "box", "sheet": "front", "group": "director", "at": REF_DIRECTOR, "from": Vector2(1598.0, 757.0), "to": Vector2(1787.0, 760.0), "fill": INK, "open_x": [[151.72, 0.4, 0.0, 1.0]], "thin": 2.5},
		{"kind": "box", "sheet": "front", "group": "director", "at": REF_DIRECTOR, "from": Vector2(1672.0, 771.0), "to": Vector2(1795.0, 793.0), "fill": CLEAR, "text": "RHINE LAB.LLC.", "style": &"role", "font": 15.0, "text_at": Vector2(0.0, 15.0), "color": Color(0.62, 0.62, 0.61, 1.0), "flick": 151.8},
		{"kind": "box", "sheet": "front", "group": "director", "at": REF_DIRECTOR, "from": Vector2(1010.0, 789.0), "to": Vector2(1168.0, 789.0), "h": 14.0, "fill": Color("#141716"), "open_x": [[152.0, 0.56, 0.0, 1.0]]},
	],
}
