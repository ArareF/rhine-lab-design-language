class_name PvLayout
extends RefCounted
## 原片的版面：某个元件摆在 1920×1080 舞台的哪个位置、在这一幕里多大。只有 lab/ 用，不属于元件库。
## 全局的设计常量（颜色、字样、线宽、动效时间）在 addons/vitrine/tokens.gd（VtTokens），元件内部的尺寸是元件自己的属性；分工见 docs/LIBRARY.md。
## 尺寸都按 1920×1080 舞台的像素算。

# ---- 全片（字标、页脚、竖轨是 1:38 和 24–28s 量的，各幕相同）----
## 字幕的中心 x、基线
const CAPTION_ANCHOR := Vector2(961.0, 1047.0)
## 字标块的左上角、三行基线（相对左上角）
const WORDMARK_ORIGIN := Vector2(60.0, 120.0)
const WORDMARK_BASELINES: Array[float] = [36.0, 60.0, 97.0]
## 大标题比块的左边再往左挪一点：字形自带左边距，这样竖边才和下面两行对齐
const WORDMARK_TITLE_NUDGE := -2.0
## 页脚锚点：右端、基线
const FOOTER_ANCHOR := Vector2(1861.0, 967.0)
## 竖轨的 x（线的中心）
const RAIL_X := 430.0

# ---- 科室档案的固定版面（1:30–1:55 量的，五个科室相同）----
## 科室方块：尺寸（含白描边）、中心的 y
const SECTION_TILE_SIZE := Vector2(400.0, 287.0)
const SECTION_TILE_Y := 548.5
## 左下角的状态行：黑块、字的位置
const STATUS_BLOCK := Rect2(0.0, 955.0, 46.0, 14.0)
const STATUS_ANCHOR := Vector2(73.0, 969.0)
## 底上的蜂窝：外接圆半径、线宽、从哪里到哪里渐显（占屏幕宽）
const BACKDROP_HEX_CELL := 56.0
const BACKDROP_HEX_LINE := 2.0
const BACKDROP_HEX_FADE := Vector2(0.42, 0.72)

# ---- 暗色幕 ----
## 进度条（4:05 量的）：尺寸、描边
const PROGRESS_BAR_SIZE := Vector2(312.0, 12.0)
const PROGRESS_BAR_OUTLINE := 2.0
