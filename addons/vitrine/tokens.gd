class_name VtTokens
extends RefCounted
## 全局设计常量的单一来源：舞台尺寸、颜色、字体、字样（字号、字重、字距）、引线线宽、动效时长。数值出处和含义见 docs/DESIGN.md「排版与平面层」「动效节奏」，改这里要同步那里。
## 这里只放多个元件共用的东西，平面层组件和编排用到这些时只从这里取值，不写字面量。某个元件自己的尺寸是它的 @export 属性，默认值写在元件里；元件摆在舞台哪里由使用方定。
## 尺寸都按 1920×1080 舞台的像素算。

const STAGE_SIZE := Vector2(1920.0, 1080.0)

# ---- 颜色 ----
## 背景（DESIGN.md「颜色」）
const COLOR_BACKDROP := Color("#EBE6E3")
## 字标、页脚的深墨，比控制台字黑（24–28s 量的 RGB 约 5,8,4）
const COLOR_INK_DEEP := Color("#050804")
## 控制台字、角标、引线的墨（24–28s 量的 RGB 约 46,44,46）
const COLOR_INK_CONSOLE := Color("#2E2C2E")
## 竖轨线（1:38 量的 RGB 约 80,82,77）
const COLOR_RAIL := Color("#50524D")
## 黄绿强调（DESIGN.md「颜色」）
const COLOR_ACCENT := Color("#BBE63B")
## 字幕白字
const COLOR_CAPTION := Color("#FFFFFF")
## 字幕白字外面那圈软阴影
const COLOR_CAPTION_HALO := Color("#201C18")
## 圆环的白线（比底色亮，开场 14–16s）
const COLOR_RING_WHITE := Color("#FFFFFF")
## 圆环上的橙点（开场 16.4s 量的 RGB 约 247,130,30）
const COLOR_ORBIT_ORANGE := Color("#F7821E")
## 浮动方块（0:54–1:06 科室索引，量的）：白方块、灰内块、深色方块的底、白描边
const COLOR_TILE_LIGHT := Color("#F3F1EF")
const COLOR_TILE_INNER := Color("#DCDBD8")
const COLOR_TILE_INK := Color("#131815")
const COLOR_TILE_BORDER := Color("#F6F8F8")
## 科室索引的橙方块、背景上的网格线、灰色小方块
const COLOR_SIGNAL_ORANGE := Color("#FE7B00")
const COLOR_GRID_LINE := Color("#EFEDE9")
const COLOR_TILE_GRAY := Color("#949693")
## X 形对角线（0:56 量的）
const COLOR_DIAGONAL := Color("#6C6C68")
## 橙色点列（1:08 量的 RGB 约 241,162,35）
const COLOR_PAGER := Color("#F1A223")
## 科室卡顶上半透明的标签（SECTION）：底、字
const COLOR_TAB_FILL := Color(0.86, 0.87, 0.85, 0.82)
const COLOR_TAB_TEXT := Color("#6A6A68")
## 科室卡角上的灰点
const COLOR_CARD_DOT := Color("#8E9090")
## 斜放面板上的印刷（1:38 量的）：柔和的橙色斜纹、半透明的白条、灰条，底上比底色略亮的蜂窝线
const COLOR_HATCH_SOFT := Color(0.96, 0.75, 0.48, 0.8)
const COLOR_PRINT_WHITE := Color(0.98, 0.98, 0.97, 0.9)
const COLOR_PRINT_GRAY := Color("#737371")
const COLOR_HEX_LINE := Color(1.0, 1.0, 1.0, 0.22)
## 引线标注（3:38 量的）：引线、副文字，白色角标，长条的底
const COLOR_CALLOUT_LINE := Color("#6B6A67")
const COLOR_CALLOUT_BODY := Color("#55534F")
const COLOR_CALLOUT_BRACKET := Color("#FFFFFF")
const COLOR_VALUE_BAR := Color(0.985, 0.98, 0.975, 0.72)
## 暗色模式（黑底、线框、橙色，4:00–5:08 量的）：白字，暗底的中间和四角（低频渐变），底上的网格线，警告橙，手画圈的红，噪点条
const COLOR_DARK_INK := Color("#F4F4F2")
const COLOR_DARK_DIM := Color("#C4C4C2")
const COLOR_DARK_BG_CENTER := Color("#060606")
const COLOR_DARK_BG_EDGE := Color("#020202")
const COLOR_DARK_GRID_LINE := Color(1.0, 1.0, 1.0, 0.018)
const COLOR_DARK_TILE := Color("#131312")
const COLOR_DARK_ORANGE := Color("#F4811A")
const COLOR_DARK_RED := Color("#CE1B2A")
const COLOR_NOISE_BAR := Color(0.16, 0.16, 0.16, 0.9)
const COLOR_PHOTO_INK := Color("#141211")
## 元件上"字的颜色覆盖"属性的默认值：全透明表示没设，字的颜色跟字样走（见 text_color_or）
const COLOR_FROM_STYLE := Color(0.0, 0.0, 0.0, 0.0)

# ---- 字体：换字体只改这几行 ----
## 开源字体，协议 SIL OFL 1.1，文件和协议原文在 addons/vitrine/fonts/（来源、差距见 docs/lab-notes/F1-fonts.md）。都是可变字体，字重走 wght 轴
## 字标、页脚：原片是 Helvetica 系，Arimo 字宽和 Arial 相同
const FONT_SANS := "res://addons/vitrine/fonts/Arimo-VF.ttf"
## 控制台字：原片是几何无衬线（像 Gotham），Montserrat 是开源里最接近的几何宽体
const FONT_CONSOLE := "res://addons/vitrine/fonts/Montserrat-VF.ttf"
## 字幕：原片是思源黑体繁中，Noto Sans TC 是同一套字形
const FONT_CJK := "res://addons/vitrine/fonts/NotoSansTC-VF.ttf"
## 简体中文：只用来补字。中文先按繁体字形（FONT_CJK）出，它没有的简体字才落到这里
const FONT_CJK_SC := "res://addons/vitrine/fonts/NotoSansSC-VF.ttf"
## 字样自己的字体缺字时按这个顺序退回（Montserrat 缺希腊字母 α，Noto Sans TC 缺简体专有的字）
const FONT_FALLBACKS: Array[String] = [FONT_SANS, FONT_CJK, FONT_CJK_SC]

# ---- 字样 ----
const STYLE_WORDMARK_TITLE := &"wordmark_title"
const STYLE_WORDMARK_LINE := &"wordmark_line"
const STYLE_WORDMARK_SUB := &"wordmark_sub"
const STYLE_WORDMARK_SUB_BOLD := &"wordmark_sub_bold"
const STYLE_FOOTER := &"footer"
const STYLE_FOOTER_BOLD := &"footer_bold"
const STYLE_CONSOLE := &"console"
const STYLE_CONSOLE_WIDE := &"console_wide"
const STYLE_CONSOLE_NARROW := &"console_narrow"
const STYLE_CAPTION := &"caption"
const STYLE_CAPTION_ITALIC := &"caption_italic"
const STYLE_CONSOLE_LIGHT := &"console_light"
const STYLE_CONSOLE_LIGHT_LARGE := &"console_light_large"
const STYLE_HEADLINE := &"headline"
const STYLE_HEADLINE_LIGHT := &"headline_light"
const STYLE_HEADLINE_SUB := &"headline_sub"
const STYLE_MARK_CAPTION := &"mark_caption"
const STYLE_CHIP := &"chip"
const STYLE_CHIP_MICRO := &"chip_micro"
const STYLE_MICRO := &"micro"
const STYLE_STATUS := &"status"
const STYLE_TAB := &"tab"
const STYLE_NAME := &"name"
const STYLE_TAG_NAME := &"tag_name"
const STYLE_ROLE := &"role"
const STYLE_TAG_ROLE := &"tag_role"
const STYLE_DEGREE := &"degree"
const STYLE_DEGREE_BOLD := &"degree_bold"
const STYLE_MARK_MICRO := &"mark_micro"
const STYLE_GHOST_LETTER := &"ghost_letter"
const STYLE_DARK_WORDMARK_TITLE := &"dark_wordmark_title"
const STYLE_DARK_WORDMARK_LINE := &"dark_wordmark_line"
const STYLE_DARK_WORDMARK_SUB := &"dark_wordmark_sub"
const STYLE_DARK_WORDMARK_SUB_BOLD := &"dark_wordmark_sub_bold"
const STYLE_DARK_FOOTER := &"dark_footer"
const STYLE_DARK_FOOTER_BOLD := &"dark_footer_bold"
const STYLE_DARK_LABEL := &"dark_label"
const STYLE_DARK_FILE := &"dark_file"
const STYLE_DARK_STATUS := &"dark_status"
const STYLE_DARK_HEADLINE := &"dark_headline"
const STYLE_DARK_HEADLINE_MID := &"dark_headline_mid"
const STYLE_DARK_NO := &"dark_no"
const STYLE_DARK_NUMBER := &"dark_number"
const STYLE_DARK_TAG := &"dark_tag"
const STYLE_DARK_TAG_SUB := &"dark_tag_sub"
const STYLE_DARK_CALLOUT := &"dark_callout"
const STYLE_DARK_SERIF_NOTE := &"dark_serif_note"
const STYLE_DARK_SCALE := &"dark_scale"
const STYLE_DARK_CHIP := &"dark_chip"
const STYLE_DARK_THIN_BAR := &"dark_thin_bar"
const STYLE_DARK_WARNING := &"dark_warning"
const STYLE_DARK_LOG := &"dark_log"
const STYLE_PHOTO_TITLE := &"photo_title"
const STYLE_PHOTO_NOTE := &"photo_note"
const STYLE_CALLOUT_CHIP := &"callout_chip"
const STYLE_CALLOUT_TITLE := &"callout_title"
const STYLE_CALLOUT_BODY := &"callout_body"
const STYLE_VALUE_BAR := &"value_bar"

## family 字体文件，weight 字重（wght 轴），size 字号（px），spacing 字距（px，整数），stretch 字形水平拉伸（只拉字形，不改字的步进，要改总宽度靠 spacing），color 颜色，
## slant（可选）字形倾斜（每 1 高度往右几），embolden（可选）字形加粗，halo（可选）外圈软阴影，每一项 [描边宽 px, 不透明度]，由宽到窄叠画
## 字距是绝对像素，不随字号缩放。name、role 给面板上各种字号的字用（VtPrintBox 的 font_px），字距保持 0；人物名牌收字距的版本是 tag_name、tag_role
const TEXT_STYLES := {
	STYLE_WORDMARK_TITLE: {"family": FONT_SANS, "weight": 700, "size": 48, "spacing": 1, "stretch": 1.0, "color": COLOR_INK_DEEP},
	STYLE_WORDMARK_LINE: {"family": FONT_SANS, "weight": 400, "size": 20, "spacing": 0, "stretch": 1.0, "color": COLOR_INK_DEEP},
	STYLE_WORDMARK_SUB: {"family": FONT_SANS, "weight": 400, "size": 36, "spacing": 2, "stretch": 1.0, "color": COLOR_INK_DEEP},
	STYLE_WORDMARK_SUB_BOLD: {"family": FONT_SANS, "weight": 700, "size": 36, "spacing": 2, "stretch": 1.03, "color": COLOR_INK_DEEP},
	STYLE_FOOTER: {"family": FONT_SANS, "weight": 400, "size": 18, "spacing": 0, "stretch": 1.0, "color": COLOR_INK_DEEP},
	STYLE_FOOTER_BOLD: {"family": FONT_SANS, "weight": 700, "size": 18, "spacing": 1, "stretch": 1.0, "color": COLOR_INK_DEEP},
	STYLE_CONSOLE: {"family": FONT_CONSOLE, "weight": 700, "size": 28, "spacing": -1, "stretch": 1.0, "color": COLOR_INK_CONSOLE},
	STYLE_CONSOLE_WIDE: {"family": FONT_CONSOLE, "weight": 700, "size": 28, "spacing": 0, "stretch": 1.0, "color": COLOR_INK_CONSOLE},
	STYLE_CONSOLE_NARROW: {"family": FONT_CONSOLE, "weight": 700, "size": 23, "spacing": -1, "stretch": 1.0, "color": COLOR_INK_CONSOLE},
	STYLE_CAPTION: {"family": FONT_CJK, "weight": 700, "size": 25, "spacing": 0, "stretch": 1.0, "color": COLOR_CAPTION, "halo": [[9, 0.14], [6, 0.22], [3, 0.34]]},
	STYLE_CAPTION_ITALIC: {"family": FONT_CJK, "weight": 700, "size": 25, "spacing": 0, "stretch": 1.0, "slant": 0.2, "color": COLOR_CAPTION, "halo": [[9, 0.14], [6, 0.22], [3, 0.34]]},
	STYLE_CONSOLE_LIGHT: {"family": FONT_CONSOLE, "weight": 400, "size": 21, "spacing": -1, "stretch": 1.0, "color": COLOR_INK_DEEP},
	STYLE_CONSOLE_LIGHT_LARGE: {"family": FONT_CONSOLE, "weight": 400, "size": 23, "spacing": -1, "stretch": 1.0, "color": COLOR_INK_DEEP},
	STYLE_HEADLINE: {"family": FONT_CONSOLE, "weight": 700, "size": 58, "spacing": -2, "stretch": 1.0, "color": COLOR_INK_DEEP},
	STYLE_HEADLINE_LIGHT: {"family": FONT_CONSOLE, "weight": 600, "size": 52, "spacing": -3, "stretch": 1.0, "color": COLOR_INK_DEEP},
	STYLE_HEADLINE_SUB: {"family": FONT_CONSOLE, "weight": 600, "size": 36, "spacing": 0, "stretch": 1.0, "color": COLOR_INK_DEEP},
	STYLE_MARK_CAPTION: {"family": FONT_SANS, "weight": 700, "size": 15, "spacing": 21, "stretch": 1.0, "color": COLOR_INK_DEEP},
	STYLE_CHIP: {"family": FONT_CONSOLE, "weight": 700, "size": 15, "spacing": 0, "stretch": 1.0, "color": COLOR_INK_CONSOLE},
	STYLE_CHIP_MICRO: {"family": FONT_CONSOLE, "weight": 700, "size": 7, "spacing": 0, "stretch": 1.0, "color": COLOR_CAPTION},
	STYLE_MICRO: {"family": FONT_CONSOLE, "weight": 700, "size": 3, "spacing": 1, "stretch": 1.0, "color": COLOR_INK_CONSOLE},
	STYLE_STATUS: {"family": FONT_CONSOLE, "weight": 700, "size": 19, "spacing": -1, "stretch": 1.0, "color": COLOR_INK_DEEP},
	STYLE_TAB: {"family": FONT_CONSOLE, "weight": 500, "size": 26, "spacing": -1, "stretch": 1.0, "color": COLOR_TAB_TEXT},
	STYLE_NAME: {"family": FONT_CONSOLE, "weight": 700, "size": 52, "spacing": 0, "stretch": 1.0, "color": COLOR_INK_DEEP},
	STYLE_TAG_NAME: {"family": FONT_CONSOLE, "weight": 700, "size": 52, "spacing": -4, "stretch": 1.0, "color": COLOR_INK_DEEP},
	STYLE_ROLE: {"family": FONT_CONSOLE, "weight": 500, "size": 23, "spacing": 0, "stretch": 1.0, "color": COLOR_INK_CONSOLE},
	STYLE_TAG_ROLE: {"family": FONT_CONSOLE, "weight": 500, "size": 23, "spacing": -1, "stretch": 1.0, "color": COLOR_INK_CONSOLE},
	STYLE_DEGREE: {"family": FONT_CONSOLE, "weight": 500, "size": 17, "spacing": 0, "stretch": 1.0, "color": COLOR_INK_CONSOLE},
	STYLE_DEGREE_BOLD: {"family": FONT_CONSOLE, "weight": 700, "size": 17, "spacing": 0, "stretch": 1.0, "color": COLOR_INK_CONSOLE},
	STYLE_MARK_MICRO: {"family": FONT_SANS, "weight": 700, "size": 7, "spacing": 5, "stretch": 1.0, "color": COLOR_TILE_LIGHT},
	STYLE_GHOST_LETTER: {"family": FONT_SANS, "weight": 700, "size": 38, "spacing": 0, "stretch": 1.0, "color": COLOR_TILE_LIGHT},
	STYLE_DARK_WORDMARK_TITLE: {"family": FONT_SANS, "weight": 700, "size": 48, "spacing": 1, "stretch": 1.0, "color": COLOR_DARK_INK},
	STYLE_DARK_WORDMARK_LINE: {"family": FONT_SANS, "weight": 400, "size": 20, "spacing": 0, "stretch": 1.0, "color": COLOR_DARK_INK},
	STYLE_DARK_WORDMARK_SUB: {"family": FONT_SANS, "weight": 400, "size": 36, "spacing": 2, "stretch": 1.0, "color": COLOR_DARK_INK},
	STYLE_DARK_WORDMARK_SUB_BOLD: {"family": FONT_SANS, "weight": 700, "size": 36, "spacing": 2, "stretch": 1.03, "color": COLOR_DARK_INK},
	STYLE_DARK_FOOTER: {"family": FONT_SANS, "weight": 400, "size": 18, "spacing": 0, "stretch": 1.0, "color": COLOR_DARK_INK},
	STYLE_DARK_FOOTER_BOLD: {"family": FONT_SANS, "weight": 700, "size": 18, "spacing": 1, "stretch": 1.0, "color": COLOR_DARK_INK},
	STYLE_DARK_LABEL: {"family": FONT_SANS, "weight": 400, "size": 22, "spacing": 0, "stretch": 1.0, "color": COLOR_DARK_INK},
	STYLE_DARK_FILE: {"family": FONT_SANS, "weight": 400, "size": 17, "spacing": 0, "stretch": 1.0, "color": COLOR_DARK_INK},
	STYLE_DARK_STATUS: {"family": FONT_SANS, "weight": 400, "size": 21, "spacing": 0, "stretch": 1.0, "color": COLOR_DARK_INK},
	STYLE_DARK_HEADLINE: {"family": FONT_CONSOLE, "weight": 650, "size": 118, "spacing": 5, "stretch": 1.0, "color": COLOR_DARK_INK},
	STYLE_DARK_HEADLINE_MID: {"family": FONT_CONSOLE, "weight": 600, "size": 72, "spacing": -1, "stretch": 1.0, "color": COLOR_DARK_DIM},
	STYLE_DARK_NO: {"family": FONT_CONSOLE, "weight": 700, "size": 36, "spacing": -1, "stretch": 1.0, "color": COLOR_DARK_INK},
	STYLE_DARK_NUMBER: {"family": FONT_CONSOLE, "weight": 700, "size": 56, "spacing": 0, "stretch": 1.0, "color": COLOR_DARK_INK},
	STYLE_DARK_TAG: {"family": FONT_CONSOLE, "weight": 400, "size": 31, "spacing": 0, "stretch": 1.0, "color": COLOR_DARK_DIM},
	STYLE_DARK_TAG_SUB: {"family": FONT_CONSOLE, "weight": 400, "size": 24, "spacing": 0, "stretch": 1.0, "color": COLOR_DARK_DIM},
	STYLE_DARK_CALLOUT: {"family": FONT_CONSOLE, "weight": 700, "size": 32, "spacing": 0, "stretch": 1.0, "color": COLOR_DARK_INK},
	STYLE_DARK_SERIF_NOTE: {"family": FONT_SANS, "weight": 400, "size": 20, "spacing": 0, "stretch": 1.0, "color": COLOR_DARK_DIM},
	STYLE_DARK_SCALE: {"family": FONT_SANS, "weight": 400, "size": 12, "spacing": 0, "stretch": 1.0, "color": COLOR_DARK_INK},
	STYLE_DARK_CHIP: {"family": FONT_CONSOLE, "weight": 700, "size": 34, "spacing": 2, "stretch": 1.0, "color": COLOR_DARK_INK},
	STYLE_DARK_THIN_BAR: {"family": FONT_CONSOLE, "weight": 400, "size": 33, "spacing": -2, "stretch": 1.0, "color": COLOR_DARK_INK},
	STYLE_DARK_WARNING: {"family": FONT_SANS, "weight": 400, "size": 51, "spacing": 0, "stretch": 1.0, "color": COLOR_DARK_ORANGE},
	STYLE_DARK_LOG: {"family": FONT_SANS, "weight": 400, "size": 14, "spacing": 0, "stretch": 1.0, "color": COLOR_DARK_INK},
	STYLE_PHOTO_TITLE: {"family": FONT_CONSOLE, "weight": 700, "size": 30, "spacing": -1, "stretch": 1.0, "color": COLOR_PHOTO_INK},
	STYLE_PHOTO_NOTE: {"family": FONT_CONSOLE, "weight": 700, "size": 28, "spacing": -1, "stretch": 1.0, "color": COLOR_PHOTO_INK},
	STYLE_CALLOUT_CHIP: {"family": FONT_CONSOLE, "weight": 700, "size": 13, "spacing": 0, "stretch": 1.0, "color": COLOR_CAPTION},
	STYLE_CALLOUT_TITLE: {"family": FONT_CONSOLE, "weight": 700, "size": 28, "spacing": -1, "stretch": 1.0, "color": COLOR_INK_DEEP},
	STYLE_CALLOUT_BODY: {"family": FONT_CONSOLE, "weight": 500, "size": 12, "spacing": 0, "stretch": 1.0, "color": COLOR_CALLOUT_BODY},
	STYLE_VALUE_BAR: {"family": FONT_CONSOLE, "weight": 600, "size": 16, "spacing": 0, "stretch": 1.0, "color": COLOR_INK_DEEP},
}

# ---- 线宽 ----
## 引线线宽。名字叫 1px 引线，24–28s 量出来实际 2px
const LINE_WIDTH_LEAD := 2.0

# ---- 动效：曲线形状和原片节奏的时长（docs/DESIGN.md「动效节奏」）----
## 原片一帧
const FRAME_SEC := 0.04
## 逐字输入的速度（原片节奏）：每帧 1.5 个字，字数向上取整
const TYPE_CHARS_PER_SEC := 37.5
## 角标闪烁：每格一帧的不透明度。进场或单独闪一下用 IN，退场用 OUT
const FLICKER_IN: Array[float] = [0.0, 1.0, 0.16, 0.6, 0.08, 1.0, 0.42, 1.0]
const FLICKER_OUT: Array[float] = [0.16, 0.6, 0.08, 1.0, 0.0]
## 字标弹出来的闪烁（0:56 量的）：第一格就是亮的
const FLICKER_POP: Array[float] = [1.0, 0.16, 0.6, 0.08, 1.0, 0.42, 1.0]
## 连闪两下：灭、亮、灭、亮，每 BLINK_FLIP_SEC 翻一次（1:13–3:19 左栏黑条、DIRECTOR 标签、右缘小图标量的，29 次相位都一样）
const FLICKER_BLINK_TWICE: Array[float] = [0.0, 1.0, 0.0, 1.0]
const BLINK_FLIP_SEC := 0.12
## 小图标闪进来：每格一帧，比 FLICKER_IN 软（不到全灭），后半段停在半透明再亮（1:48 右缘小图标量的，四科相同）
const FLICKER_ICON_IN: Array[float] = [0.45, 0.82, 1.0, 0.56, 0.43, 0.7, 1.0, 0.79, 0.52, 0.51, 0.53, 0.53, 0.8, 1.0]
## 引线退场时长、文字淡出时长（原片节奏）
const LINE_RETRACT_SEC := 0.6
const TEXT_FADE_OUT_SEC := 0.62

# ---- 交互节奏：把原片节奏的时间表整体压缩，曲线形状不变 ----
## 开始时刻之间的压缩比，比时长压得狠，前后步骤就会重叠
const INTERACTIVE_START_SCALE := 0.2
## 每步时长的压缩比
const INTERACTIVE_DURATION_SCALE := 0.5
## 停顿（没有任何步骤在动的时段）最长留多久
const INTERACTIVE_MAX_HOLD_SEC := 0.3

## 按字样名做的字体缓存
static var _fonts: Dictionary = {}
## 按路径做的字体文件缓存
static var _font_files: Dictionary = {}


## 字样的字体。字体文件做底，字重、字距、拉伸、加粗放在外面包的 FontVariation 上，缺字走 FONT_FALLBACKS。名字写错时报错并退回默认字体
static func text_font(style: StringName) -> Font:
	if _fonts.has(style):
		return _fonts[style]
	if not TEXT_STYLES.has(style):
		push_error("没有这个字样：%s" % style)
		return ThemeDB.fallback_font
	var spec: Dictionary = TEXT_STYLES[style]
	var family: String = spec["family"]
	var font := _font_face(family, spec)
	var fallbacks: Array[Font] = []
	for path in FONT_FALLBACKS:
		if path != family:
			fallbacks.append(_font_face(path, spec))
	font.fallbacks = fallbacks
	_fonts[style] = font
	return font


## 一个字体文件按字样的参数包一层。退回用的字体和主字体同一套字重、拉伸，缺的字才不会跳出来
static func _font_face(path: String, spec: Dictionary) -> FontVariation:
	var face := FontVariation.new()
	face.base_font = _font_file(path)
	face.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): spec["weight"]}
	face.spacing_glyph = spec["spacing"]
	face.variation_embolden = spec.get("embolden", 0.0)
	var stretch: float = spec["stretch"]
	var slant: float = spec.get("slant", 0.0)
	face.variation_transform = Transform2D(Vector2(stretch, 0.0), Vector2(slant, 1.0), Vector2.ZERO)
	return face


## 字体文件。不做微调（hinting）：放大、拉伸、倾斜时字形才不跳。不退回系统字体：缺字不会因为机器不同而长得不一样
static func _font_file(path: String) -> FontFile:
	if _font_files.has(path):
		return _font_files[path]
	var file: FontFile = load(path)
	file.hinting = TextServer.HINTING_NONE
	file.allow_system_fallback = false
	_font_files[path] = file
	return file


static func text_size(style: StringName) -> int:
	return _style(style).get("size", ThemeDB.fallback_font_size)


static func text_color(style: StringName) -> Color:
	return _style(style).get("color", COLOR_INK_CONSOLE)


## 字的颜色：override 设了（不是全透明）就用它，没设用字样自己的颜色。元件的 *_color_override 属性都按这一条取色；要让字淡出用 modulate，不要把覆盖色调成透明
static func text_color_or(style: StringName, override: Color) -> Color:
	return override if override.a > 0.0 else text_color(style)


## 外圈软阴影，没有时是空数组
static func text_halo(style: StringName) -> Array:
	return _style(style).get("halo", [])


static func _style(style: StringName) -> Dictionary:
	if not TEXT_STYLES.has(style):
		push_error("没有这个字样：%s" % style)
		return {}
	return TEXT_STYLES[style]
