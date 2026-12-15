extends RefCounted
## 第一科 STRU 的全部数据（88.4–115.32s，docs/lab-notes/R4-departments.md）。后面四科抄一份改数：时间都是原片秒数，印刷的位置都是原片的屏幕像素，在 ref 那一刻量的（模板按当时面板的位置换算到面板上）。

const REF_OBJECT := 98.0
const REF_DIRECTOR := 112.0
## 这一科的印刷里用到的颜色
const INK := Color("#1D2422")
const WHITE := Color(0.98, 0.98, 0.97, 1.0)
const PALE := Color(0.97, 0.97, 0.96, 0.55)
const SOFT_WHITE := Color(0.99, 0.99, 0.985, 0.92)
const GRAY_TEXT := Color("#3E3F3D")
const FAINT_TEXT := Color(0.55, 0.56, 0.55, 0.9)
const GHOST_DARK := Color(0.32, 0.34, 0.34, 0.9)
const GHOST_PLATE := Color(0.62, 0.63, 0.62, 0.6)
const SHADOW := Color(0.2, 0.18, 0.16, 0.26)

## 悬浮印刷单独放的渲染层（第 4 层）：分子的背景图不拍它，标签条、小条不会折进球里（docs/lab-notes/F6-molecule-refraction.md）
const FLOAT_LAYER := 8
## 分子投影（docs/lab-notes/F8-molecule-studio.md）：投影替身单独放第 12 层，接影面单独放第 13 层。
## 这两层别的东西都不用；镜头里的 BoardLight 的 shadow_caster_mask 去掉第 12 层，替身只给分子自己那盏灯投影
const SHADOW_CASTER_LAYER := 2048
const SHADOW_CATCHER_LAYER := 4096

const SHADOW_FLOAT := {"offset": Vector2(8.0, 12.0), "blur": 12.0, "color": SHADOW}

const DATA := {
	"id": "stru",
	"t_start": 88.52,
	"t_end": 115.32,

	# ---- 科室方块：左边缘的 x（量的，0.04s 一格的地方都是实测）----
	"tile_image": "tile_stru.png",
	"tile_keys": [
		[88.6, 1880.0], [88.64, 1792.0], [88.68, 1706.0], [88.72, 1638.0], [88.76, 1584.0], [88.8, 1540.0], [88.84, 1504.0], [88.88, 1475.0], [88.92, 1450.0], [88.96, 1430.0], [89.0, 1413.0], [89.04, 1400.0], [89.08, 1389.0], [89.12, 1380.0], [89.16, 1374.0], [89.4, 1368.0], [90.4, 1362.0],
		[90.44, 1296.0], [90.52, 936.0], [90.56, 794.0], [90.6, 691.0], [90.64, 612.0], [90.68, 551.0], [90.72, 502.0], [90.76, 463.0], [90.8, 430.0], [90.84, 407.0], [90.88, 388.0], [90.92, 373.0], [90.96, 362.0], [91.0, 354.0], [91.04, 350.0], [91.08, 348.0], [114.52, 242.0],
		[114.56, 234.0], [114.6, 204.0], [114.64, 142.0], [114.68, 42.0], [114.72, -110.0], [114.76, -330.0],
	],

	# ---- 左栏 ----
	"status": "STRUCTURAL SECTION",
	"t_status_erase": 90.48,
	"t_status_type": 90.76,
	"t_status_out": 114.88,
	"t_status_idle": 115.28,
	"rail_keys": [
		[88.92, 40.0], [89.0, 56.0], [89.2, 170.0], [89.4, 200.0], [90.0, 210.0], [90.4, 222.0], [91.0, 268.0], [91.6, 374.0], [94.3, 710.0], [94.8, 696.0], [97.0, 394.0], [98.0, 306.0], [99.0, 248.0], [100.0, 216.0], [101.0, 204.0], [101.4, 216.0], [101.8, 254.0], [102.4, 334.0], [102.8, 390.0], [106.4, 698.0], [107.2, 708.0], [111.2, 400.0], [112.0, 340.0], [113.0, 276.0], [114.0, 236.0], [115.32, 208.0],
	],
	# [字, x, 第一次出现的时刻, 打字的时长]。y 走 micro_top_keys、micro_bottom_keys
	"micro_top": [
		["COLOMBIA'S LARGEST DIGITAL COLLECTION OF CLINICAL RECORDS,", 63.0, 0.0, 103.0, 1.0],
		["BIOLOGICAL INFORMATION AND UP-TO-DATE RESEARCH PROJECTS", 63.0, 7.0, 103.4, 1.0],
		["ALL VISUALIZED THROUGH INTERACTIVE TOOLS", 63.0, 14.0, 103.8, 0.8],
		["COLOMBIA'S", 63.0, 216.0, 107.0, 0.3],
	],
	"micro_top_keys": [[103.0, 534.0], [107.2, 468.0], [112.0, 461.0]],
	"micro_bottom": [
		["WELCOME TO [COMPONENTS CONTROL SECTION]", 60.0, 0.0, 108.2, 0.8],
		["PLEASE NOTE THAT ONLY GENERAL ACCESS", 60.0, 7.0, 109.0, 0.8],
		["SEARCHING", 60.0, 28.0, 103.0, 0.3],
		["READING [RHINE LAB SCIENTIFIC RESEARCH SECTIONS]", 60.0, 35.0, 103.4, 1.0],
	],
	"micro_bottom_keys": [[103.0, 736.0], [112.0, 737.0]],
	# 左栏小字到这里清掉，下一科重新打
	"t_micro_out": 115.32,
	# 左栏上面那个黑条连闪两下的时刻（原片逐帧量的，相位都是 灭 亮 灭 亮、每 0.12s 翻一次），同时下面的小字清掉重打
	"column_blinks": [95.48, 99.44, 100.56, 105.92, 110.08],
	# 屏幕右缘中下的小图标（四个朝右的三角）：闪进来的时刻、左边那个三角左边缘的 x 和图标中心的 y（闪进来那一帧）、连闪两下的时刻（可选）。之后一直往右下漂，漂出屏幕
	"arrow": {"in": 108.68, "at": Vector2(1876.0, 919.0), "blink": [112.72]},

	# ---- 卡片：一波换姿势 [开始, 时长, 到哪个姿势]、走格子 [时刻, 走了多少格] ----
	"chain_waves": [[91.3, 1.15, 1.0], [93.3, 1.2, 0.0], [96.5, 1.4, 1.0], [98.7, 1.15, 0.0], [106.5, 1.4, 1.0], [108.8, 1.1, 0.0]],
	"chain_scroll": [[88.52, 0.0], [88.8, 0.6], [89.0, 0.83], [89.2, 0.93], [89.6, 1.0], [100.8, 1.0], [101.0, 1.3], [101.4, 3.2], [102.0, 7.3], [102.6, 9.4], [103.0, 9.72], [103.4, 9.9], [103.8, 10.0], [113.0, 10.0], [113.4, 11.5], [114.0, 15.4], [114.6, 18.0], [115.0, 18.6], [115.32, 18.8]],

	# ---- 面板 ----
	"t_stack_in": 90.96,
	"stack_in_sec": 0.56,
	"t_stack_out": 114.56,
	"stack_out_sec": 0.36,
	# 物体这一段的印刷、物体一起淡出
	"t_object_out": 102.36,
	"object_out_sec": 0.44,
	# 悬浮印刷放哪层（见 FLOAT_LAYER）
	"front_layers": FLOAT_LAYER,
	# 夹层印刷：模糊的大字、INFO、六边形图在分子后面（原片如此）。z 在磨砂膜（0.15）前面、分子后面，进分子的背景图，球里能倒着看到；分子压在它上面，管子不再被大字盖住
	"mid_sheet": {"z": 0.25, "from": Vector2(860.0, 360.0), "to": Vector2(1840.0, 840.0), "sort": 100.0},

	# ---- 物体 ----
	"object_script": "res://lab/departments/object_molecule.gd",
	"object_config": {
		"material": "res://addons/vitrine/materials/glass_bead_clear.tres",
		"priority": 2,
		# 第 2 层：只给玻璃打高光的 BevelLight；第 3 层：分子单独一层。不在第 1 层，背景图不拍这两层就拍不到分子（玻璃板在第 1、2 层，照样拍得到）
		"layers": 6,
		# F6 的折射背景图（backdrop_scale、backdrop_skip_layers）F8 起不用：配方开了 studio_transmit，透射查影棚，不再折身后的面板（docs/lab-notes/F8-molecule-studio.md）
		# 原子：98.0 时各球落在原片的屏幕位置（F8 第三轮按原片重量，面板局部 z 不变）
		"atoms": [Vector3(0.34, 2.343, 0.9), Vector3(4.993, 1.359, 2.3), Vector3(4.394, 0.133, 2.8), Vector3(4.962, -1.867, 1.6), Vector3(0.56, -2.65, 0.9), Vector3(-2.147, -0.179, 0.75)],
		"bonds": [0, 1, 0, 5, 5, 4, 4, 3, 3, 1, 1, 2],
		"bond_radii": [0.065, 0.065, 0.065, 0.065, 0.065, 0.13],
		"atom_radii": [0.46, 0.62, 0.6, 0.49, 0.46, 0.44],
		# 转轴（面板局部）：按原片 94.6、98.0、101.8 各球的屏幕位置拟合（F8 第三轮），几乎就是视线方向（面板局部 (0.642, 0, 0.767)），
		# 原片的分子是在画面里转，不是绕竖轴转（绕竖轴最好也差 62 px，这根轴差 20 px）。转心取拟合出的轴上离原子中心最近的点
		"spin_axis": Vector3(0.556, -0.144, 0.819),
		"spin_pivot": Vector3(2.069, -0.389, 1.576),
		"neck_radius": 0.17,
		"neck_length": 1.0,
		# 颈上靠球那段的几何环纹（docs/lab-notes/F7-molecule-liquid.md）。F8 关掉（0 道）：原片的环来自管壁折射，改由着色器的厚壁圆柱求交做；
		# 几何环纹的代码和下面几个参数先留着
		"neck_rings": 0,
		"neck_ring_span": 0.3,
		"neck_ring_depth": 0.18,
		# 完整环纹只在中间那个球（2 号）连右上大球（1 号）的粗管那一端，其他颈只留一道领子
		"ringed_necks": [2, 1],
		"collar_rings": 1,
		# 气泡：哪个原子、相对球心的位置和半径（以球半径为单位）。98.0 时 +x 朝屏幕右、+y 朝上、+z 朝镜头
		"bubble_atoms": [1, 1, 2, 3, 0, 4, 5],
		"bubbles": [Vector4(0.4, 0.42, 0.3, 0.2), Vector4(-0.1, -0.45, 0.45, 0.09), Vector4(-0.3, -0.35, 0.45, 0.1), Vector4(0.12, -0.45, 0.45, 0.14), Vector4(0.35, 0.15, 0.45, 0.12), Vector4(-0.3, 0.25, 0.45, 0.13), Vector4(0.25, -0.35, 0.45, 0.12)],
		# 投影：影棚主光从左上前方来，球在身后的面板上投一块偏右下的软影（原片 93.8–102.6 每个球都有）。
		# 接影面在夹层印刷（0.25）前面、分子（最近的球面约 0.31）后面；排在夹层印刷后画（同优先级，sort 比夹层的 100 大）
		"shadow": {
			"z": 0.27,
			"margin": 1.8,
			# 光走的方向（面板局部：+x 右、+y 上、+z 朝镜头）
			"direction": Vector3(0.3, -0.3, -1.0),
			"opacity": 0.45,
			"blur": 4.0,
			"angular_distance": 0.0,
			# 正交阴影图覆盖的距离（相机到分子约 32）
			"max_distance": 45.0,
			"caster_layers": SHADOW_CASTER_LAYER,
			"catcher_layers": SHADOW_CATCHER_LAYER,
			"catcher_priority": 1,
			"catcher_sort": 200.0,
		},
	},
	"t_object_reveal": 93.56,
	"object_reveal_sec": 0.84,
	# 物体慢慢转（度）：[时刻, 角度]。98.0 是金帧的角度。转轴、转心在 object_config 的 spin_axis、spin_pivot；
	# 角度按原片 94.6、101.8 各球的屏幕位置拟合（94.6 −14.1°、101.8 +15.5°，约 4.1°/s 匀速），两头按同样的速度外推
	"object_spin_keys": [[93.56, -18.37], [98.0, 0.0], [102.8, 19.54]],

	# ---- 主任卡的玻璃片 ----
	"pane_rect": [Vector2(910.0, 165.0), Vector2(1390.0, 705.0)],
	"pane_ref": REF_DIRECTOR,
	"pane_z": 0.5,
	"pane_print": "portrait_stru.png",
	"pane_print_rect": Vector4(0.0, 0.0, 1.0, 1.0),
	"t_pane_in": 102.64,
	# [时刻, 沿面板横向, 朝相机]（世界单位，相对停稳的位置）
	"pane_path": [[102.64, 11.0, 4.0], [102.84, 7.6, 4.5], [103.0, 5.6, 5.0], [103.16, 4.4, 4.8], [103.32, 3.0, 4.0], [103.56, 1.4, 2.4], [104.0, 0.3, 0.6], [104.6, 0.0, 0.0]],
	"pane_blur_keys": [[102.6, 0.0], [102.72, 0.02], [102.92, 0.016], [103.16, 0.006], [103.4, 0.0]],
	"t_pane_wipe": 105.16,
	"pane_wipe_sec": 0.84,

	# ---- 字幕 ----
	"captions": [
		["結構科", 88.64, 90.12],
		["研究內容為構建泰拉生物體的生物基礎粒子的構架與形態", 90.12, 95.76],
		["以及結構改變對生物粒子基本功能的影響", 95.96, 101.76],
		["負責人阿倫茨·帕爾維斯先生從事相關研究四十餘年", 102.32, 109.96],
		["性格溫和, 但對自身實驗成果相當執著", 110.28, 114.04],
	],

	# ---- 印刷：sheet 是 front（悬浮、清晰）或 back（后面受光的板，隔着玻璃看）；group 是 object（物体那一段，一起淡出）、director（主任卡那一段）、always ----
	"prints": [
		# 玻璃板上的螺丝孔
		{"kind": "rings", "sheet": "front", "group": "always", "at": Vector2(897.0, 212.0), "radius": 13.0, "line": 4.0, "count": 1, "spacing": 0.0, "color": Color(1.0, 1.0, 1.0, 0.8), "dim": Color(0.65, 0.65, 0.63, 0.7)},

		
		# 物体那一段：悬浮的印刷
		{"kind": "box", "sheet": "mid", "group": "object", "from": Vector2(1205.0, 392.0), "to": Vector2(1790.0, 512.0), "fill": GHOST_PLATE, "blur": 7.0, "fade": [93.84, 0.4]},
		{"kind": "box", "sheet": "mid", "group": "object", "from": Vector2(1225.0, 425.0), "to": Vector2(1600.0, 495.0), "fill": Color(0.0, 0.0, 0.0, 0.0), "text": "STRUCTURAL", "style": &"name", "font": 56.0, "text_at": Vector2(4.0, 54.0), "color": GHOST_DARK, "blur": 4.0, "fade": [93.84, 0.4]},
		{"kind": "hatch", "sheet": "mid", "group": "object", "from": Vector2(1668.0, 412.0), "to": Vector2(1760.0, 490.0), "color": Color(1.0, 1.0, 1.0, 0.0), "background": Color(1.0, 1.0, 1.0, 0.9), "spacing": 40.0, "width": 0.0, "blur": 6.0, "fade": [93.84, 0.4]},
		{"kind": "hatch", "sheet": "front", "group": "object", "from": Vector2(1067.0, 320.0), "to": Vector2(1205.0, 320.0), "h": 132.0, "color": Color(0.97, 0.76, 0.5, 0.9), "spacing": 19.0, "width": 8.5, "flick": 93.84},
		{"kind": "box", "sheet": "front", "group": "object", "from": Vector2(882.0, 268.0), "to": Vector2(1180.0, 270.0), "h": 27.0, "fill": SOFT_WHITE, "text": "SECTION  PROFILE", "style": &"role", "font": 15.0, "text_at": Vector2(18.0, 13.0), "color": GRAY_TEXT, "open_x": [[92.28, 0.4, 0.0, 1.0]], "type": [92.72, 0.36], "shadow": SHADOW_FLOAT},
		{"kind": "stroke", "sheet": "mid", "group": "object", "path": [Vector2(935.0, 630.0), Vector2(975.0, 608.0), Vector2(1014.0, 630.0), Vector2(1014.0, 672.0), Vector2(975.0, 694.0), Vector2(935.0, 672.0), Vector2(935.0, 630.0)], "width": 8.0, "color": Color(0.5, 0.52, 0.5, 0.65), "blur": 3.0, "fade": [93.84, 0.4]},
		{"kind": "stroke", "sheet": "mid", "group": "object", "path": [Vector2(935.0, 672.0), Vector2(900.0, 694.0), Vector2(900.0, 730.0)], "width": 8.0, "color": Color(0.5, 0.52, 0.5, 0.65), "blur": 3.0, "fade": [93.84, 0.4]},
		{"kind": "stroke", "sheet": "mid", "group": "object", "path": [Vector2(975.0, 694.0), Vector2(975.0, 745.0), Vector2(1014.0, 765.0)], "width": 8.0, "color": Color(0.5, 0.52, 0.5, 0.65), "blur": 3.0, "fade": [93.84, 0.4]},
		{"kind": "box", "sheet": "mid", "group": "object", "from": Vector2(1015.0, 730.0), "to": Vector2(1240.0, 815.0), "fill": Color(0.0, 0.0, 0.0, 0.0), "text": "INFO", "style": &"name", "font": 100.0, "text_at": Vector2(4.0, 76.0), "color": Color(1.0, 1.0, 1.0, 0.95), "blur": 2.0, "fade": [93.9, 0.3]},
		{"kind": "box", "sheet": "mid", "group": "object", "from": Vector2(1015.0, 755.0), "to": Vector2(1230.0, 778.0), "fill": Color(0.55, 0.56, 0.55, 0.55), "blur": 2.0, "fade": [93.9, 0.3]},
		{"kind": "box", "sheet": "front", "group": "object", "from": Vector2(858.0, 835.0), "to": Vector2(864.0, 841.0), "fill": INK, "flick": 93.84},
		{"kind": "box", "sheet": "front", "group": "object", "from": Vector2(872.0, 833.0), "to": Vector2(1040.0, 853.0), "fill": Color(0.0, 0.0, 0.0, 0.0), "text": "STRUCTURAL SECTION", "style": &"name", "font": 14.0, "text_at": Vector2(0.0, 14.0), "color": INK, "type": [93.92, 0.5]},
		{"kind": "box", "sheet": "front", "group": "object", "from": Vector2(884.0, 853.0), "to": Vector2(1040.0, 873.0), "fill": Color(0.0, 0.0, 0.0, 0.0), "text": "STRUCTURAL SECTION", "style": &"role", "font": 15.0, "text_at": Vector2(0.0, 13.0), "color": Color(0.6, 0.6, 0.6, 0.45), "blur": 1.5, "fade": [94.2, 0.3]},
		{"kind": "box", "sheet": "front", "group": "object", "from": Vector2(1175.0, 838.0), "to": Vector2(1585.0, 886.0), "h": 15.0, "fill": Color(0.97, 0.97, 0.96, 0.82), "open_x": [[94.1, 0.56, 0.0, 1.0]], "shadow": SHADOW_FLOAT},
		{"kind": "box", "sheet": "front", "group": "object", "from": Vector2(1176.0, 838.0), "to": Vector2(1200.0, 852.0), "h": 15.0, "fill": Color(0.7, 0.71, 0.7, 0.8), "flick": 94.5},
		{"kind": "box", "sheet": "front", "group": "object", "from": Vector2(1585.0, 225.0), "to": Vector2(1807.0, 230.0), "h": 21.0, "fill": Color("#5A5C5A"), "outline": 2.5, "text": "GENERAL ACCESS CONTENT", "style": &"role", "font": 13.0, "text_at": Vector2(14.0, 15.0), "color": GRAY_TEXT, "open_x": [[94.28, 0.6, 0.0, 1.0]], "from_right": true, "type": [94.9, 0.5]},
		{"kind": "box", "sheet": "front", "group": "object", "from": Vector2(1584.0, 262.0), "to": Vector2(1808.0, 270.0), "h": 22.0, "fill": Color("#7B7C7A"), "text": "RHINE LAB.LLC.", "style": &"name", "font": 24.0, "text_at": Vector2(16.0, 20.0), "color": WHITE, "open_x": [[94.56, 0.5, 0.0, 1.0]], "from_right": true, "type": [95.04, 0.4]},
		{"kind": "box", "sheet": "front", "group": "object", "from": Vector2(1667.0, 625.0), "to": Vector2(1783.0, 640.0), "h": 15.0, "fill": WHITE, "text": "DATA", "style": &"role", "font": 12.0, "text_at": Vector2(5.0, 12.0), "color": FAINT_TEXT, "slide": [95.0, 0.4, Vector2(320.0, 0.0)]},
		{"kind": "box", "sheet": "front", "group": "object", "from": Vector2(1708.0, 650.0), "to": Vector2(1825.0, 662.0), "h": 12.0, "fill": PALE, "slide": [95.04, 0.4, Vector2(320.0, 0.0)]},
		{"kind": "box", "sheet": "front", "group": "object", "from": Vector2(1667.0, 670.0), "to": Vector2(1783.0, 684.0), "h": 14.0, "fill": WHITE, "text": "DATA", "style": &"role", "font": 12.0, "text_at": Vector2(5.0, 12.0), "color": FAINT_TEXT, "slide": [95.12, 0.4, Vector2(320.0, 0.0)]},
		{"kind": "box", "sheet": "front", "group": "object", "from": Vector2(1667.0, 691.0), "to": Vector2(1783.0, 706.0), "h": 15.0, "fill": Color("#C6EA52"), "text": "VISUALIZED", "style": &"role", "font": 12.0, "text_at": Vector2(5.0, 12.0), "color": Color(1.0, 1.0, 1.0, 0.75), "slide": [95.2, 0.4, Vector2(320.0, 0.0)]},
		{"kind": "box", "sheet": "front", "group": "object", "from": Vector2(1708.0, 716.0), "to": Vector2(1825.0, 728.0), "h": 12.0, "fill": PALE, "slide": [95.28, 0.4, Vector2(320.0, 0.0)]},
		{"kind": "box", "sheet": "front", "group": "object", "from": Vector2(1667.0, 735.0), "to": Vector2(1783.0, 748.0), "h": 13.0, "fill": INK, "text": "VISUALIZED", "style": &"role", "font": 12.0, "text_at": Vector2(5.0, 11.0), "color": WHITE, "slide": [95.36, 0.4, Vector2(320.0, 0.0)]},

		# 标签条：墨色竖条先长出来，条再往右展开，字跟着切；到点收回去换字
		{"kind": "box", "sheet": "front", "group": "object", "from": Vector2(922.0, 548.0), "to": Vector2(938.0, 650.0), "h": 102.0, "fill": INK, "open_y": [[92.76, 0.26, 0.06, 1.0]], "show": 92.76},
		{"kind": "box", "sheet": "front", "group": "object", "from": Vector2(954.0, 548.0), "to": Vector2(1338.0, 660.0), "h": 101.0, "fill": INK, "text": "BASIC\nPARTICLES", "style": &"role", "font": 52.0, "stretch": 1.12, "line_gap": 42.0, "text_at": Vector2(20.0, 50.0), "color": Color(0.93, 0.93, 0.9, 1.0), "shadow": SHADOW_FLOAT,
			"open_x": [[93.12, 0.7, 0.0, 1.0], [95.7, 0.3, 1.0, 0.0], [96.2, 0.76, 0.0, 1.0], [99.3, 0.5, 1.0, 0.0], [100.1, 0.72, 0.0, 1.0]],
			"texts": [[96.0, "STRUCTURAL\nSTUDIES"], [99.9, "BIOLOGICAL\nMOLECULES"]]},

		# 主任卡那一段：后面的板
		{"kind": "box", "sheet": "back", "group": "director", "from": Vector2(1400.0, 182.0), "to": Vector2(1870.0, 262.0), "fill": Color(0.86, 0.76, 0.62, 0.55), "blur": 5.0, "fade": [104.5, 0.5]},
		{"kind": "box", "sheet": "back", "group": "director", "from": Vector2(1400.0, 60.0), "to": Vector2(1880.0, 172.0), "fill": Color(0.0, 0.0, 0.0, 0.0), "text": "AHRENS PARVIS", "style": &"role", "font": 92.0, "text_at": Vector2(4.0, 90.0), "color": Color(0.97, 0.97, 0.96, 0.9), "blur": 3.0, "fade": [104.5, 0.5]},

		# 主任卡那一段：悬浮的印刷
		{"kind": "group", "sheet": "front", "group": "director", "at": REF_DIRECTOR, "pivot": Vector2(1580.0, 395.0), "scale_in": [104.44, 0.56, 0.3], "show": 104.44, "children": [
			{"kind": "box", "from": Vector2(1328.0, 353.0), "to": Vector2(1830.0, 458.0), "h": 119.0, "fill": Color(0.985, 0.985, 0.975, 0.97), "shadow": SHADOW_FLOAT},
			{"kind": "box", "from": Vector2(1328.0, 295.0), "to": Vector2(1830.0, 327.0), "h": 58.0, "fill": INK, "text": "AHRENS PARVIS", "style": &"role", "font": 52.0, "text_at": Vector2(24.0, 46.0), "color": WHITE},
			{"kind": "image", "from": Vector2(1348.0, 385.0), "to": Vector2(1495.0, 442.0), "image": "mark_dark_stru.png"},
		]},
		{"kind": "box", "sheet": "front", "group": "director", "at": REF_DIRECTOR, "from": Vector2(1690.0, 360.0), "to": Vector2(1878.0, 565.0), "h": 190.0, "fill": Color(0.97, 0.97, 0.96, 0.88), "open_y": [[105.76, 0.3, 0.02, 1.0]], "show": 105.76, "shadow": SHADOW_FLOAT},
		{"kind": "image", "sheet": "front", "group": "director", "at": REF_DIRECTOR, "from": Vector2(1708.0, 424.0), "to": Vector2(1858.0, 505.0), "image": "infinity_stru.png", "fade": [106.0, 0.4]},
		{"kind": "box", "sheet": "front", "group": "director", "at": REF_DIRECTOR, "from": Vector2(1518.0, 390.0), "to": Vector2(1828.0, 406.0), "fill": Color(0.0, 0.0, 0.0, 0.0), "text": "PERSONAL INFORMATION LOADED  ■", "style": &"role", "font": 16.0, "text_at": Vector2(0.0, 15.0), "color": GRAY_TEXT, "type": [105.76, 0.72]},
		{"kind": "box", "sheet": "front", "group": "director", "at": REF_DIRECTOR, "from": Vector2(1355.0, 243.0), "to": Vector2(1517.0, 258.0), "h": 27.0, "fill": INK, "text": "DIRECTOR", "style": &"role", "font": 25.0, "text_at": Vector2(25.0, 25.0), "color": WHITE, "slide": [104.44, 0.6, Vector2(620.0, -40.0)], "blink": [112.28]},
		{"kind": "box", "sheet": "front", "group": "director", "at": REF_DIRECTOR, "from": Vector2(1416.0, 522.0), "to": Vector2(1560.0, 544.0), "fill": Color(0.0, 0.0, 0.0, 0.0), "text": "■ STRU–001", "style": &"name", "font": 24.0, "stretch": 1.1, "text_at": Vector2(0.0, 15.0), "color": Color("#3A3C3A"), "type": [106.84, 0.4]},
		{"kind": "box", "sheet": "front", "group": "director", "at": REF_DIRECTOR, "from": Vector2(1316.0, 590.0), "to": Vector2(1892.0, 858.0), "h": 245.0, "fill": Color(0.985, 0.985, 0.975, 0.42), "open_x": [[107.56, 0.56, 0.0, 1.0]], "from_right": true, "show": 107.56},
		{"kind": "box", "sheet": "front", "group": "director", "at": REF_DIRECTOR, "from": Vector2(1368.0, 640.0), "to": Vector2(1600.0, 726.0), "fill": Color(0.0, 0.0, 0.0, 0.0), "text": "INFO", "style": &"name", "font": 92.0, "text_at": Vector2(4.0, 76.0), "color": Color(1.0, 1.0, 1.0, 0.97), "blur": 1.2, "fade": [108.04, 0.3]},
		{"kind": "rings", "sheet": "front", "group": "director", "at": Vector2(1468.0, 745.0), "ref": REF_DIRECTOR, "radius": 13.0, "line": 4.0, "count": 3, "spacing": 48.0, "fade": [108.3, 0.3]},
		{"kind": "box", "sheet": "front", "group": "director", "at": REF_DIRECTOR, "from": Vector2(1613.0, 628.0), "to": Vector2(1842.0, 800.0), "h": 160.0, "fill": Color(1.0, 1.0, 1.0, 0.98), "open_y": [[108.3, 0.36, 0.02, 1.0]], "show": 108.3},
		{"kind": "box", "sheet": "front", "group": "director", "at": REF_DIRECTOR, "from": Vector2(1622.0, 640.0), "to": Vector2(1828.0, 664.0), "h": 20.0, "fill": INK, "text": "PROFILE", "style": &"role", "font": 14.0, "text_at": Vector2(4.0, 16.0), "color": WHITE, "open_x": [[108.5, 0.3, 0.0, 1.0]]},
		{"kind": "box", "sheet": "front", "group": "director", "at": REF_DIRECTOR, "from": Vector2(1622.0, 668.0), "to": Vector2(1690.0, 690.0), "fill": Color(0.0, 0.0, 0.0, 0.0), "text": "RACE", "style": &"role", "font": 19.0, "text_at": Vector2(0.0, 16.0), "color": GRAY_TEXT, "type": [109.28, 0.2]},
		{"kind": "box", "sheet": "front", "group": "director", "at": REF_DIRECTOR, "from": Vector2(1694.0, 668.0), "to": Vector2(1830.0, 696.0), "fill": Color(0.0, 0.0, 0.0, 0.0), "text": "CAPRINAE", "style": &"role", "font": 22.0, "text_at": Vector2(0.0, 22.0), "color": Color("#2A2C2A"), "type": [109.8, 0.4]},
		{"kind": "box", "sheet": "front", "group": "director", "at": REF_DIRECTOR, "from": Vector2(1622.0, 698.0), "to": Vector2(1692.0, 720.0), "fill": Color(0.0, 0.0, 0.0, 0.0), "text": "HEIGHT", "style": &"role", "font": 19.0, "text_at": Vector2(0.0, 16.0), "color": GRAY_TEXT, "type": [110.3, 0.2]},
		{"kind": "box", "sheet": "front", "group": "director", "at": REF_DIRECTOR, "from": Vector2(1694.0, 698.0), "to": Vector2(1830.0, 724.0), "fill": Color(0.0, 0.0, 0.0, 0.0), "text": "168CM", "style": &"role", "font": 21.0, "text_at": Vector2(0.0, 21.0), "color": Color("#2A2C2A"), "type": [110.7, 0.3]},
		{"kind": "box", "sheet": "front", "group": "director", "at": REF_DIRECTOR, "from": Vector2(1622.0, 726.0), "to": Vector2(1692.0, 748.0), "fill": Color(0.0, 0.0, 0.0, 0.0), "text": "POB", "style": &"role", "font": 19.0, "text_at": Vector2(0.0, 16.0), "color": GRAY_TEXT, "type": [111.1, 0.2]},
		{"kind": "box", "sheet": "front", "group": "director", "at": REF_DIRECTOR, "from": Vector2(1694.0, 726.0), "to": Vector2(1838.0, 752.0), "fill": Color(0.0, 0.0, 0.0, 0.0), "text": "LEITHANIEN", "style": &"role", "font": 21.0, "text_at": Vector2(0.0, 21.0), "color": Color("#2A2C2A"), "type": [111.9, 0.5]},
		{"kind": "box", "sheet": "front", "group": "director", "at": REF_DIRECTOR, "from": Vector2(1622.0, 756.0), "to": Vector2(1828.0, 770.0), "fill": INK, "open_x": [[108.6, 0.4, 0.0, 1.0]], "thin": 2.5},
		{"kind": "box", "sheet": "front", "group": "director", "at": REF_DIRECTOR, "from": Vector2(1706.0, 770.0), "to": Vector2(1830.0, 792.0), "fill": Color(0.0, 0.0, 0.0, 0.0), "text": "RHINE LAB.LLC.", "style": &"role", "font": 16.0, "text_at": Vector2(0.0, 16.0), "color": Color(0.62, 0.62, 0.61, 1.0), "flick": 108.7},
		{"kind": "box", "sheet": "front", "group": "director", "at": REF_DIRECTOR, "from": Vector2(1011.0, 792.0), "to": Vector2(1170.0, 806.0), "h": 14.0, "fill": Color("#141716"), "open_x": [[108.88, 0.56, 0.0, 1.0]]},
	],
}
