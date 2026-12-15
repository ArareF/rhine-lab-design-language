# S2 版面收回组件

元件库标准化的施工记录（2026-11-23 至 11-24）。这是当时的记录，现状和还在的缺口看 `docs/LIBRARY.md`。

S1 验收后再开始。

### 现状（2026-11-23 量的）

`tokens.gd` 的版面常量按使用方分三种：

| 前缀 | 库里谁用 | `lab/` 用不用 | 归谁 |
|---|---|---|---|
| `COLUMN_`、`CALLOUT_`、`NAME_`、`WARNING_`、`PAGER_`、`FILE_`、`TAB_`、`CORNER_` | 各只有一个组件（`console_column`、`lead_callout`、`name_tag`、`warning_box`、`dot_pager`、`file_box`、`float_tile`、`corner_marks`） | 不用 | 组件自己 |
| `WORDMARK_`、`FOOTER_`、`RAIL_` | 各一个组件（`wordmark`、`footer_mark`、`side_rail`） | 用（`WORDMARK_ORIGIN`、`WORDMARK_BASELINES`、`WORDMARK_TITLE_NUDGE`、`FOOTER_ANCHOR`、`RAIL_X`） | 要逐个看：摆在舞台哪里归使用方，组件内部的尺寸归组件 |
| `LINE_`、`FRAME_`、`FLICKER_`、`BLINK_`、`TYPE_`、`INTERACTIVE_`、`STAGE_SIZE`、`COLOR_`、`FONT_`、`STYLE_` | 多个 | 用 | 留在 `tokens.gd` |

### 要做的

1. **第一行的常量改成对应组件的 `@export` 属性**，默认值就是现在的数，原来的注释跟着走。别的项目改版面只改属性，不用改库。属性多的组件用 `@export_group` 归到一组。改之前查清每个常量在组件里怎么用（`_draw`、`_ready`、静态函数、别的组件有没有间接用），属性在运行中被改了以后该重画的要重画。
2. **第二行逐个定**，按一条规则：元件摆在 1920×1080 舞台的哪个位置，归使用方，搬到 `lab/pv_layout.gd`；组件内部的尺寸（块多宽、几行基线相对块的位置、短横多大），归组件，改成属性。出一张表：常量、去向、一句理由。
3. **网格地面的配方**（S1 留下的）：`addons/vitrine/materials/grid_floor.tres`、`grid_floor_dark.tres` 里存着档案幕、暗色幕的摆放位置（`grid_origin`、`reveal_center`）和起始状态（`opacity = 0`）。先查这些参数在哪里被读写。能在不改画面的前提下把跟幕走的数挪到使用方（场景或时间线里设），配方里留中性的默认值，就挪；做不到就留着，写明原因。不许在场景里另存一份配方的副本。
4. **`tokens.gd` 收尾**：只剩全局的东西（上表第三行）。小标题、开头的说明改成现状。
5. **文档**：`docs/DESIGN.md`「排版与平面层」里提到 `VtTokens.COLUMN_*`、`CALLOUT_*` 这类的地方，`CLAUDE.md`「单一事实来源」，改成现状。
6. **回归**：`--headless --import` 后截 `captures/regress/s2`，和 `base_fx` 比，「不同 0 张，B 缺 0 张」。

### 不要做的

- 不改任何数值，不改组件画出来的样子和动的方式。这一步只改"数放在哪"。
- 不动 `COLOR_*`、`FONT_*`、`STYLE_*`，不合并字样。
- 不提交 git、不暂存，不动 `project.godot`、`addons/godot_ai/`，不删文件。
- 库不能引用 `lab/`（`PvLayout` 只能被 `lab/` 用）。

### 结果

已验收（2026-11-23）：画面没变。子代理截的一套和主会话独立重截的一套，对 `base_fx` 都是不同 0 张、B 缺 0 张。

`tokens.gd` 原来 182 个常量，搬走 65 个，留下 117 个；文件从 389 行到 300 行。留下的是：`STAGE_SIZE`、`COLOR_*`、`FONT_*`、`STYLE_*` 和 `TEXT_STYLES`、`LINE_WIDTH_LEAD`、动效的 `FRAME_SEC`、`TYPE_CHARS_PER_SEC`、`FLICKER_*`、`BLINK_FLIP_SEC`、`LINE_RETRACT_SEC`、`TEXT_FADE_OUT_SEC`、`INTERACTIVE_*`。

#### 去向：第一行（53 个，全部改成组件属性）

| 组件 | 常量 → 属性 |
|---|---|
| `VtConsoleColumn`（13，归在「版面」组） | `COLUMN_DASH_TOP`→`dash_top_rect`，`COLUMN_BAR`→`bar_rect`，`COLUMN_DASH_BOTTOM`→`dash_bottom_rect`，`COLUMN_LINE`→`line_rect`，`COLUMN_TAG_POSITIONS`→`tag_positions`，`COLUMN_TAG_LEAD`→`tag_lead_size`，`COLUMN_TAG_BODY`→`tag_body_size`，`COLUMN_TAG_GAP`→`tag_lead_gap`，`COLUMN_TAG_TEXT_INSET`→`tag_text_inset`，`COLUMN_DOTS_ORIGIN`→`dots_origin`，`COLUMN_DOTS_STEP`→`dots_step`，`COLUMN_DOTS_COUNT`→`dots_count`，`COLUMN_DOT_SIZE`→`dot_size` |
| `VtLeadCallout`（12，「版面」组） | `CALLOUT_CHIP_SIZE`→`chip_size`，`CALLOUT_CHIP_BASELINE`→`chip_baseline`，`CALLOUT_CHIP_INSET`→`chip_inset`，`CALLOUT_TITLE_BASELINE`→`title_baseline`，`CALLOUT_TITLE_LINE`→`title_line_height`，`CALLOUT_BODY_GAP`→`body_gap`，`CALLOUT_BODY_LINE`→`body_line_height`，`CALLOUT_BRACKET_OFFSET`→`bracket_offset`，`CALLOUT_BRACKET_ARM`→`bracket_arm`，`CALLOUT_BRACKET_WIDTH`→`bracket_width`，`CALLOUT_LINE_WIDTH`→`line_width`，`CALLOUT_DOT_RADIUS`→`dot_radius` |
| `VtNameTag`（11，「版面」组） | `NAME_TAG_BOX`→`box_size`，`NAME_TAG_MARK_SIZE`→`mark_size`，`NAME_TAG_MARK_TOP`→`mark_top`，`NAME_TAG_CAPTION_INSET`→`caption_inset`，`NAME_TAG_CAPTION_BASELINE`→`caption_baseline`，`NAME_TAG_RULE_Y`→`rule_y`，`NAME_TAG_TEXT_X`→`text_x`，`NAME_TAG_ROLE_BASELINE`→`role_baseline`，`NAME_TAG_NAME_BASELINE`→`person_baseline`（名字那个属性本来就叫 `person`），`NAME_TAG_DEGREE_BASELINE`→`degree_baseline`，`NAME_TAG_DEGREE_GAP`→`degree_gap` |
| `VtWarningBox`（7，新加的 6 个在「版面」组） | `WARNING_BOX_SIZE`→已有的 `box_width`、`box_height` 的默认值（449、60），`WARNING_BOX_CAP_WIDTH`→`cap_width`，`WARNING_BOX_OUTLINE`→`outline_width`，`WARNING_BOX_BASELINE_RATIO`→`baseline_ratio`，`WARNING_ICON_OFFSET`→`icon_offset`，`WARNING_ICON_SIZE`→`icon_size`，`WARNING_ICON_LINE`→`icon_line_width` |
| `VtDotPager`（5，新加的 4 个在「版面」组） | `PAGER_SPACING`→已有的 `spacing` 的默认值，`PAGER_DOT_RADIUS`→`dot_radius`，`PAGER_RING_RADIUS`→`ring_radius`，`PAGER_RING_WIDTH`→`ring_width`，`PAGER_RING_SEGMENTS`→`ring_segments` |
| `VtFileBox`（3） | `FILE_BOX_SIZE`、`FILE_BOX_BAR_WIDTH`、`FILE_BOX_OUTLINE`→已有的 `box_size`、`bar_width`、`outline_width` 的默认值，没加新属性 |
| `VtFloatTile`（1） | `TAB_BASELINE_RATIO`→`tab_baseline_ratio` |
| `VtCornerMarks`（1） | `CORNER_MARK_SIZE`→`mark_size` |

#### 去向：第二行（12 个，逐个定）

| 常量 | 去向 | 理由 |
|---|---|---|
| `WORDMARK_ORIGIN` | `PvLayout` | 字标块摆在舞台哪里 |
| `WORDMARK_WIDTH` | `VtWordmark.block_width` 的默认值（属性已有） | 块多宽，组件内部的尺寸 |
| `WORDMARK_BASELINES` | `PvLayout`（见下） | 库里没人读它，只有 `lab/` 在调 `VtWordmark.line()` 时当参数传 |
| `WORDMARK_TITLE_NUDGE` | `PvLayout`（见下） | 同上；它补的是原片那行大标题第一个字的左边距 |
| `FOOTER_ANCHOR` | `PvLayout` | 页脚摆在舞台哪里 |
| `FOOTER_DASH_SIZE`、`FOOTER_DASH_TOP`、`FOOTER_DASH_GAP`、`FOOTER_SPAN_GAP` | `VtFooterMark` 的 `dash_size`、`dash_top`、`dash_gap`、`span_gap`（「版面」组） | 短横多大、离字多远，组件内部的尺寸 |
| `RAIL_WIDTH`、`RAIL_INDICATOR_SIZE` | `VtSideRail` 的 `line_width`、`indicator_size` | 线宽、指示块多大，组件内部的尺寸 |
| `RAIL_X` | `PvLayout` | 竖轨摆在舞台哪里 |

`WORDMARK_BASELINES`、`WORDMARK_TITLE_NUDGE` 归使用方（主会话定）：`VtWordmark` 画几行都行，每行的基线、左边微调是 `VtWordmark.line()` 的参数，和文案一样由调用方给，组件自己不读这两个数。配套的字样 `STYLE_WORDMARK_*` 在库里，行位置不在；S3 做展示场景时要是发现别的项目用字标得自己猜行位置，再给 `VtWordmark` 补一套默认的。

#### 和「现状」那张表不一致的地方

- 第二行写"各一个组件用"。实际 `WORDMARK_` 里库只用 `WORDMARK_WIDTH` 一个，`FOOTER_ANCHOR`、`RAIL_X`、`WORDMARK_ORIGIN`、`WORDMARK_BASELINES`、`WORDMARK_TITLE_NUDGE` 五个库里没人用，只有 `lab/` 用（`RAIL_X` 还有 `lab/tests/flat_probe.gd` 一处）。
- 60 个归组件的常量里，7 个原来就是已有 `@export` 属性的默认值（`VtFileBox` 3 个、`VtDotPager.spacing`、`VtWarningBox` 的宽高、`VtWordmark.block_width`），只是把默认值从"引用常量"改成写在组件里，没加新属性。新加的属性是 53 个。
- `lab/flat/` 里有不少同前缀的常量（`COLUMN_TAGS`、`PAGER_OFFSET`、`FOOTER_PREFIX`、`CALLOUT_OUT_KEYS` 等），是各层自己的，不是 `VtTokens` 的，没动。
- 别的都和表一致：第一行的常量 `lab/` 不用；这些常量在 `tokens.gd` 内部没有互相引用；没有静态函数、`const` 表达式、`@tool` 脚本用到它们；这 11 个组件都是代码里 `.new()` 出来的，没有 `.tscn` 存着同名属性的值。

#### 属性的写法

- 默认值和原常量逐个相同，类型也相同（`Vector2`、`Rect2`、`Array[Vector2]`、`float`、`int`）。用脚本核对过：把整理前的 `tokens.gd` 和现在的组件、`PvLayout` 逐个比，66 项全部相等；留下的 117 个常量也逐个相等。
- 新属性都带 setter，改了就 `queue_redraw()`，和同文件别的属性一样。`VtConsoleColumn` 里五个小标签的版面属性是 `_ready` 建子节点时用的，setter 改成把已建好的小标签重新摆一遍（实测运行中改 `tag_body_size`、`tag_positions`、`tag_lead_gap`，小标签跟着变）。
- 原来的注释跟着属性走。量自原片哪一秒写在组件的注释里。

#### 网格地面（第 3 条，做了）

- 查到的读写：`grid_origin`、`reveal_center` 只有配方里写、着色器里读；`opacity` 两幕的时间线每次 `seek` 都写；`reveal_radius` 只有档案幕的时间线写。
- `grid_origin`、`reveal_center` 从两个配方里拿掉（回到着色器默认的 0），改成 `ArchiveActTimeline`、`DarkActTimeline` 的属性 `floor_grid_origin`、`floor_reveal_center`（默认值是原来的数），在 `_ready` 里设给地面材质。命令行覆盖从 `--mat.grid_floor.grid_origin=…` 换成 `--node.Timeline:floor_grid_origin=…`（实测生效）。
- `grid_floor.tres` 的 `opacity` 从 0 改成 1（和 `grid_floor_dark.tres`、着色器默认值一样）。时间线在 `_ready` 里就会写它，画面不受影响。
- 两个配方现在只差颜色、线的浅边宽度和 `far_fade`。没有在场景里另存副本。
- 全片里有网格地面的四帧（40s、45s、293s、298s）：45s、293s、298s 和 `base_fx` 逐像素相同；40s（`f01000`，名单里的抖动图）和 `s1_fx` 逐像素相同。

#### 改了哪些文件

| 文件 | 改动 |
|---|---|
| `addons/vitrine/tokens.gd` | 删掉搬走的 65 个常量和三个小标题，剩一个「线宽」小标题（`LINE_WIDTH_LEAD`）；开头的说明改成现状 |
| `addons/vitrine/components/` 下 11 个 `.gd` | `console_column`、`lead_callout`、`name_tag`、`warning_box`、`dot_pager`、`file_box`、`float_tile`、`corner_marks`、`footer_mark`、`side_rail`、`wordmark`：常量换成自己的属性 |
| `lab/pv_layout.gd` | 加 5 个常量：`WORDMARK_ORIGIN`、`WORDMARK_BASELINES`、`WORDMARK_TITLE_NUDGE`、`FOOTER_ANCHOR`、`RAIL_X` |
| `lab/flat/` 下 8 个 `.gd`、`lab/tests/flat_probe.gd` | 这 5 个名字的 51 处 `VtTokens.` 换成 `PvLayout.`，按完整名字换的 |
| `addons/vitrine/materials/grid_floor.tres`、`grid_floor_dark.tres` | 拿掉 `grid_origin`、`reveal_center`；前者 `opacity` 改成 1 |
| `lab/archive_act_timeline.gd`、`lab/dark_act_timeline.gd` | 各加两个属性，`_ready` 里设给地面材质 |
| 文档 | `CLAUDE.md`「单一事实来源」第一条；`docs/DESIGN.md`「排版与平面层」开头、固定版面表下面加一句、角标框、`VtLeadCallout` 和 `VtConsoleColumn` 两行；本文件 |

库里没有引用 `lab/`、`PvLayout`、`assets/local/` 的地方（搜过）。

#### 回归

- `--headless --import` 没有 error、warning；`addons/vitrine/`、`lab/` 下 91 个脚本都能编译。
- 子代理截的 `s2` 对 `base_fx`：逐像素相同 55 张，抖动内 6 张，不同 0 张。
- 主会话独立重截的 `s2_main` 对 `base_fx`：逐像素相同 52 张，抖动内 9 张，不同 0 张。其中 `f00825`、`f03300`、`f04450` 不在 S1 的抖动名单里（各有个位数的像素差 1 级）；拿 `s2` 和 `s2_main` 互比，同一份代码两次之间这三张同样在抖，所以抖动名单比 S1 记的要宽，判断标准还是看「不同」是不是 0。
- 网格地面改成时间线属性以后，有地面的 4 帧和档案幕、暗色幕 3 个镜头重截对 `base_fx`：6 张逐像素相同，1 张抖动内（`f01000`）。

#### 留着没处理的

- 新属性"运行中改了会重画"只实测了 `VtConsoleColumn` 的小标签那一组，其余是照同文件写法加的；没开编辑器看检查器里「版面」分组的样子。S3 的展示场景会用到这些属性，到时一起看。
- `VtConsoleColumn` 的版面属性是整个舞台上的绝对位置，默认值就是原片 1080p 的位置。S3 再定要不要改成相对位置。
- `grid_floor_dark.tres` 的 `far_fade = (13, 22)` 是按暗色幕的相机距离定的，也算跟幕走，没动。
- 暗色幕的 `floor_reveal_center` 现在不起作用（那一幕地面整张淡入），数照搬了。
- 在编辑器里打开 `archive_act.tscn`、`dark_act.tscn`，地面格子原点是 0（时间线不在编辑器里跑），和运行时差一个相位。运行时的画面不受影响。
