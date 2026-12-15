# Vitrine

一套可以搬进别的 Godot 项目的设计语言库，版本 0.1.0。三样东西：

- **玻璃质感的 3D**：材质配方（`materials/`）、着色器（`shaders/`）、影棚环境（`env/`、`sky/`）、后期（`post/`）、程序化网格（`mesh/`）。
- **实验室标签风格的平面层**：三十来个 2D 元件（`components/`），颜色、字体、字样都从 `tokens.gd`（`VtTokens`）取。
- **双节奏动效**：`motion/choreography.gd`（`VtChoreography`）。一份时间表，原片节奏和交互节奏两种播法。

把它们叠成一张成品画面的是舞台（`stage/`，`VtStage`）。

## 要求

- Godot 4.7，渲染器 Forward+。别的渲染器没试过。
- 宿主项目不需要改任何项目设置。在一个只写了项目名和 Forward+ 的空项目里截展示场景的全部成品图，和本库所在项目截的比（两边用同一种显卡驱动）：26 张里 23 张逐像素相同；另外 3 张（有卡片带、玻璃珠、透明薄壳的三页材质）有几个到四百来个像素差 1 级亮度（不到 0.02%），同一个项目里截两次也是这样。
- 显卡驱动（Vulkan、D3D12）两种都能跑。驱动不同时，读屏幕做模糊的元件（`VtDefocusGroup`、`VtGlitchGroup`、`VtScreenGlitch`）边缘会差 1–4 级亮度，肉眼看不出。
- 舞台画面固定是 1920×1080，等比缩放到它的父节点里。窗口拉伸怎么设都行。

## 拷进别的项目

1. 把整个 `addons/vitrine/` 文件夹拷到那个项目的 `addons/` 下，连同里面的 `.uid`、`.import` 文件。
2. 用编辑器打开一次项目，或者跑 `godot --path <项目> --headless --import`，让 Godot 认出类名、导入字体。
3. 不用在「项目设置 → 插件」里启用它：库里的东西都靠类名（`VtStage`、`VtTokens`、`VtFlatText`……）直接用。`plugin.cfg` 只是让插件列表里看得到它，启用了也不做任何事。

类名都以 `Vt` 开头。宿主项目里不要有同名的类。

## 看展示场景

打开 `res://addons/vitrine/demo/gallery.tscn` 运行。← → 换页，数字键跳页，`D` 切亮暗，`T` 切节奏，`R` 重播。十二页：平面元件四页、动效两页、材质六页。平面元件和动效六页亮暗各有一套；材质六页里只有线框那一页有暗色的样子。命令行截图和每页的内容见 `demo/README.md`。

## 舞台怎么用

把 `stage/stage.tscn` 放进自己的场景（实例化成子节点，或者新建一个继承它的场景）。它会铺满父节点。

```gdscript
extends Control

const STAGE := preload("res://addons/vitrine/stage/stage.tscn")
const STUDIO := preload("res://addons/vitrine/env/studio_environment.tres")


func _ready() -> void:
	var stage: VtStage = STAGE.instantiate()
	add_child(stage)

	# 3D：一个自带相机和 WorldEnvironment 的节点，挂进 view_3d
	var world := Node3D.new()
	var environment := WorldEnvironment.new()
	environment.environment = STUDIO
	world.add_child(environment)
	var camera := Camera3D.new()
	camera.position = Vector3(0.0, 0.0, 4.0)
	world.add_child(camera)
	var box := MeshInstance3D.new()
	box.mesh = BoxMesh.new()
	box.rotation_degrees = Vector3(20.0, 35.0, 0.0)
	world.add_child(box)
	stage.view_3d.add_child(world)

	# 平面层：元件直接加到 flat 里，位置是 1920×1080 里的像素
	var title := VtFlatText.new()
	title.text = "SECTION A"
	title.style = VtTokens.STYLE_HEADLINE
	title.position = Vector2(120.0, 200.0)
	stage.flat.add_child(title)
```

- **放 3D**：`stage.view_3d.add_child(节点)`。相机和 `WorldEnvironment` 由你的 3D 内容自己带。上面的方块没挂材质，只是为了看到这条路通了。
- **`materials/` 里的配方各有前提**，不是挂上就对。比如 `frosted_resin` 直接挂在上面那个方块上，出来是一块带网点的深灰。每个配方要什么，见下面「材质配方的前提」。
- **放平面层**：`stage.flat.add_child(节点)`。平面层画在后期之上，不吃调色和颗粒，任何时候都是锐利的。要写编排就继承 `VtFlatLayer`，在 `_compose()` 里摆元件，在 `_choreograph(motion)` 里写时间表；不接外部时钟时它自己走，`tempo` 默认交互节奏。
- **调色开关**：`stage.graded`，默认开。开着时要求环境用线性色调映射（`studio_environment.tres` 就是），由 `film_finish` 做保色相的色调映射。环境换成别的映射器时关掉它：`stage.graded = VtStage.is_graded(环境)`。
- **后期参数**：`stage.film.set_shader_parameter(名字, 值)`，名字见 `post/film_finish.gdshader`（暗角、颗粒、色散、白平衡等）。`stage.reset_film()` 全部回到开机时的值。
- **取图**：`await RenderingServer.frame_post_draw` 之后 `stage.grab()`，得到一张 1920×1080 带后期的 `Image`，和窗口多大无关。
- **它改了五条全局渲染设置**（整个程序共用，没有按视口设的办法）：次表面散射质量 高；景深模糊质量 高、不抖动；景深光斑形状 圆；平行光软阴影 高；点光和聚光软阴影 高。库里材质的质感是按这个档位调的。想用别的档位，在舞台 `_ready` 之后再调一次对应的 `RenderingServer` 方法，后设的生效。
- 舞台的 3D 有自己的世界（`own_world_3d`），和宿主主窗口里的 3D 互不相干。

## 材质配方的前提

每份配方都假定了一种几何体、一种打光、视口和后期的几项设置，缺一样质感就不对。摆对的样子在展示场景的材质六页里（`demo/pages/resin_page.gd`、`cards_page.gd`、`glass_page.gd`、`cover_page.gd`、`objects_page.gd`、`wire_page.gd`），脚本可以照抄；六页共用的搭法（环境副本、相机、灯、改视口属性再复原）在 `demo/pages/materials_page.gd`。

### 先分清两条管线

配方算出来的颜色有两种。一个舞台同一时刻只能走其中一条，所以**两种配方不能同屏**。

| | 场景值 | 显示值 |
|---|---|---|
| 着色器给出的是 | 线性的光量，可以远大于 1，等后期压回来 | 屏幕上最后要看到的颜色 |
| 后期 | 舞台默认的调色管线：`film_finish` 做色调映射和调色 | 再加一句 `stage.film.set_shader_parameter(&"tone_bypass", true)`：`film_finish` 不做曲线，只编码 |
| 环境 | `env/studio_environment.tres`：线性色调映射，带雾，带泛光 | 这份环境的副本，关雾（`fog_enabled`）、关泛光（`glow_enabled`），`background_color` 设成要的底色 |
| 配方 | `frosted_resin`、`frosted_resin_corner`、`amber_light_strip`、`glass_slab`、`frost_film`、`glass_pane`、`glass_bead`、`glass_bead_clear`、`vein_shell`、`shard_crystal`、`reveal_cover`、`ink`、`panel_board` | `resin_plate`、`card_resin`、`xray_shell`、`xray_shell_dark`、`solid_orange`、`solid_orange_dark`、`solid_white`、`grid_floor`、`grid_floor_dark` |

- 为什么不能同屏：`tone_bypass` 是整张画面的开关，雾和泛光是整个环境的设置，都没法只对一部分物体生效。显示值的配方放进调色管线，整页发灰发暗（`resin_plate` 实测）；场景值的配方开了 `tone_bypass`，亮处会直接截成白（按算法推断，没有截图验过）。
- 只有 `card_resin` 能换边：用 `VtCardChain` 时把它的 `scene_referred` 设成 `true`，卡片就换算成场景值，可以放进调色管线的画面（展示场景没有用到这个开关）。别的显示值配方没有这个开关，要和玻璃、树脂一起出现，只能分成两个镜头。
- **泛光阈值**也是整个环境一个数（默认 2.6）。画面里有比它亮得多的大块白（`glass_slab` 后面的白板、`reveal_cover` 的磨砂面，场景值有 4–9）时要提到 12，不然整块泛光、压在前面的标签被洗白。`glass_bead_clear` 要把泛光关掉，开着珠子外面有一圈光晕（实测）。
- 展示场景每换一页都把 `stage.graded` 设回开、调一次 `stage.reset_film()`，上一页开的 `tone_bypass` 才不会带到下一页。自己切内容时也要这样复原。

### 每个配方要什么

「实测」是在展示场景里去掉这个前提截图看过的，「推断」是读着色器得出的。

| 配方 | 几何体 | 光 | 视口、环境、后期 | 要注意的 |
|---|---|---|---|---|
| `frosted_resin` | 成排竖立的薄圆角盒（展示页是 5 × 3.33 × 0.25 的板，间距 0.62，576 块）。用 MultiMesh 时开自定义数据、全填 0 | 后上方一块大面光（40 × 12，能量 2.5），加一盏同方向、压得很低（仰角 20°）、开阴影的平行光。镜头迎着这盏光看，板才透亮 | 场景值。视口开 TAA（`stage.view_3d.use_taa = true`）；次表面散射尺度 0.35 / 0.05（`RenderingServer.sub_surface_scattering_set_scale`）；环境带雾 | 渐变和缝隙遮蔽的三个高度（`gradient_bottom`、`gradient_top`、`gap_top`）按「板底在局部 y = 0」写。`VtRoundedBoxMesh` 的原点在中心，要用配方的副本各减半个板高，不减整块发暗发脏（实测）。不开 TAA 满屏网点（实测）。单独一块、不成排时是一块深棕色，缝隙遮蔽和渐变都靠邻板（试过，没留在展示页里） |
| `frosted_resin_corner` | 板角上的小圆角盒 | 同上 | 同上 | 上下同色、没有缝隙遮蔽，直接用 |
| `amber_light_strip` | 薄的条，藏在两块板的缝里，顶边比板顶低一点 | 自己发光（能量 14） | 场景值。环境的泛光开着（默认阈值） | 隔着树脂读成暖光，露出来的一线过曝成亮线 |
| `card_resin` | `VtCardChain`（自己建卡片） | 一盏只照卡片的平行光，从背后偏右偏上来，能量 0.8。卡片单独一个渲染层（`card_layers`），别的灯不照它 | 显示值。走调色管线时开 `VtCardChain.scene_referred` | 不读环境光，自带一个 `ambient_light`。`build` 要在进树以后调（它读父节点的缩放）。坐标是舞台像素，放进透视场景要自己算缩放、挂到相机下面（照 `demo/pages/cards_page.gd`）。不写深度，放进开景深的镜头会按背后的深度被糊掉（推断） |
| `resin_plate` | `VtCardRibbon`（一圈薄板，每帧按到相机的距离排序）。板角的小珠是 `resin_bead` 着色器，没有配方文件 | 一盏平行光从被摄物背后朝镜头来（能量 0.2），环境光用纯色 (1, 0.965, 0.93) × 0.33 | 显示值。环境的反射源用背景色（`reflected_light_source`） | 不开 `tone_bypass` 整页发灰发暗（实测）。`VtCardRibbon.build` 会往传进来的材质里写参数，要传副本 |
| `glass_slab` | `VtRoundedBoxMesh`。配方的 `slab_size` 要和网格一致（`VtGlassStack` 不替你设，两边默认都是 14.8 × 10 × 0.2） | 三盏：贴着后板左上角的小面光（板的明暗）、只照玻璃那一层的长条面光（倒角上的长高光，能量 90）、弱的正面补光 | 场景值。泛光阈值提到 12 | 背后必须有不透明的板（它读屏幕，屏幕纹理里只有不透明的东西）。配方的 `haze_spread` 按「后板离玻璃 0.8」写，`VtGlassStack` 默认后板在 2.6，展示页用副本改成 0.008 |
| `frost_film` | 贴在玻璃板前面的一张片（`VtGlassStack` 建） | 不靠灯，`backlit` 是它自己的亮度 | 场景值 | 密度沿 UV.x 从左往右退；排在玻璃板后面画（`render_priority` 1） |
| `glass_pane` | `VtGlassPane` | 环境和灯给一点乳白 | 场景值 | 八成是片自己的乳浊色，背后是什么关系不大。印的图外部给（`print_image`） |
| `panel_board` | 任意不透明的板 | 普通受灯 | 场景值 | 普通的 `StandardMaterial3D`，没有前提 |
| `glass_bead` | 球和圆柱。每个部件要设实例参数 `lens_radius` | 影棚环境的反射，加面光给高光 | 场景值。身后要有不透明的东西（它读屏幕） | 白板前面读成奶白的球，不够透 |
| `glass_bead_clear` | 同上，再加实例参数 `liquid_kind`（0 球、1 管）、`liquid_seed`、`tube_ends`、`bubble_a`、`bubble_b` | 透射查配方里自带的一套影棚，不读身后 | 场景值。泛光关掉 | 白底前读成奶白的珍珠，壳和液面分不太出来 |
| `vein_shell` | 同一个球画三遍：后半壳（`back_side`）、前半壳、压扁放在下面的倒影（`echo`），`render_priority` 依次加 | 不靠灯 | 场景值。身后要亮（预乘混合，轮廓那一圈读屏幕） | `spin_deg` 让刻度转。直接用 |
| `shard_crystal` | 逐面法线的碎片网格，带顶点色（r 反照率倍数、g 粗糙度、b 内芯、a 随机数）和重心坐标的 UV。库里没有生成它的网格类，展示页搭了一个简化的 | 一块主面光，加影棚环境的柔光箱（切面的亮暗靠它们） | 场景值 | 默认把深度压扁到一块面板前面的薄缝里（`squash_*`，`plate_origin`、`plate_normal` 要每帧写）。单独摆时设 `squash_scale = 1`。`core_position`、`chip_fade_y` 是按高约 7 的物体写的局部坐标 |
| `liquid_matte` | 没摆过 | | | 要一组记透过率、高光、厚度的贴图（`key_a`、`key_b`），库里不带 |
| `ink` | 贴在玻璃前面的薄片 | 普通受灯 | 场景值 | 透明通道、排在玻璃后面画，不进屏幕纹理，所以磨砂糊不到它 |
| `xray_shell` | `VtRevolveMesh`（顶点色 r 是这一圈的权重）、`VtRibbonMesh` | 没有灯 | 显示值。背景要亮（乘法混合） | 直接用 |
| `xray_shell_dark` | 同上 | 没有灯。`light_direction` 是假定的光，按 Z 朝上的世界写 | 显示值。黑底（相加混合） | Y 朝上的场景要改 `light_direction`（展示页是把世界摆成 Z 朝上） |
| `solid_orange`、`solid_orange_dark`、`solid_white` | 任意 | 没有灯。`light_direction` 同上 | 显示值 | 直接用 |
| `grid_floor`、`grid_floor_dark` | 朝 Z 的平面（着色器按局部 xy 画格子） | 没有灯 | 显示值 | `background_color` 要和环境底色一致。暗色那份的 `far_fade`（13–22）是按相机离得近写的 |
| `reveal_cover` | `VtRevealCover`（`components/reveal_cover.gd`），`clarity` 从 0 到 1 自上而下揭开 | 灯只管倒角上的高光 | 场景值。视口开 TAA；泛光阈值提到 12 | 不要把这份配方直接挂到 `VtRoundedBoxMesh` 上：着色器把顶点色当面标记读，没有顶点色的网格是一块什么都透不出来的白板（实测），组件会补上。盒子里的东西要是不透明材质。泛光阈值不提，整块盖板泛光（实测） |

## 改设计常量和组件

- **全局的**在 `tokens.gd`：颜色（`COLOR_*`）、字体（`FONT_*`，换字体只改那几行）、字样（`TEXT_STYLES`：字体、字重、字号、字距、颜色）、动效时长、交互节奏的三个压缩系数。它们是常量，直接改这个文件。
- **某个元件自己的尺寸和颜色**是它的导出属性，在检查器里或者代码里改，默认值写在元件脚本里，运行中改了会重画。尺寸属性多的归在「版面」一组。
- **元件摆在画面哪里**库里不管，由你定。展示场景自己的那一套位置在 `demo/demo_page.gd` 开头，可以照抄。

### 暗色

暗色那一组是黑底、白字、白线框、一点橙色：底色 `COLOR_DARK_BG_*`，字和线 `COLOR_DARK_INK`、`COLOR_DARK_DIM`，点缀 `COLOR_DARK_ORANGE`，字样 `STYLE_DARK_*`，材质 `xray_shell_dark`、`grid_floor_dark`、`solid_orange_dark`。

元件的默认值都是亮底的样子，放到暗底上要自己设颜色属性。现成的写法在 `demo/pages/layout_page.gd`、`info_page.gd`、`graphics_page.gd` 里 `if dark:` 的那几段。

| 元件 | 管颜色的属性 |
|---|---|
| `VtFlatText` | `color_override`；或者直接换成 `STYLE_DARK_*` 的字样 |
| `VtWordmark`、`VtFooterMark`、`VtTrackedText`、`VtWarningBox` | 换字样（`VtFooterMark` 是 `prefix_style`、`mark_style`）；另有 `VtFooterMark.dash_color`、`VtWarningBox.color` |
| `VtCornerMarks`、`VtLeadLine`、`VtFileBox`、`VtStrokeMark`、`VtRingArc`、`VtDotPager`、`VtHatchBlock`、`VtHexField`、`VtHelixWatermark` | `color` |
| `VtTagChip` | `color`（小块、框或条）、`text_color_override` |
| `VtPrintBox` | `fill`、`text_color` |
| `VtSweepLabel` | `bar_color`、`inverse_color`；没被盖住的字跟字样走 |
| `VtNameTag` | `box_color`、`rule_color`，字：`caption_color_override`、`role_color_override`、`person_color_override`、`degree_color_override` |
| `VtLeadCallout` | `line_color`、`dot_color`、`bracket_color`（要不透明）、`chip_color`，字：`chip_text_color_override`、`title_color_override`、`body_color_override` |
| `VtConsoleColumn` | `ink_color`（线、条、点）、`tag_color`、`tag_text_color_override`（两个小标签，跟着它走） |
| `VtSideRail` | `line_color`、`indicator_color` |
| `VtFloatTile` | `fill_color`、`inner_color`、`band_color`、`border_color`、`tab_color`、`tab_text_color_override`、`dot_color` |
| `VtGridField` | `line_color`、`cross_color` |
| `VtRingRow` | `color`、`dim_color` |
| `VtGradientBackdrop` | `grid`（颜色网格） |
| `VtGlitchGroup` | `ink`、`paper`（没有墨的通道显示成多亮，暗底调到接近 0） |
| `VtNoiseBar` | `ink` |

名字以 `_color_override` 结尾的是字的颜色覆盖：不设（默认 `VtTokens.COLOR_FROM_STYLE`，全透明）时字的颜色跟字样走，设了就用它。要让字淡出用 `modulate`，不要把覆盖色调成透明。

## 要自己给图的地方

库里不带任何图片和具体图形，这些地方不给就是空的或者画一个占位框：

| 元件 | 要给的 |
|---|---|
| `VtImageSlot` | `texture`。不给画灰色占位框 |
| `VtImageSequence` | `directory`（一个目录的逐帧图）。目录不在或缺帧画占位框 |
| `VtFloatTile` | `fill_texture`（照片底）、`band_texture`、`mark_texture`（字标）。不给就是纯色，字标不画 |
| `VtNameTag` | `mark_texture`（方块里的标）。不给方块是空的 |
| `VtGlassPane` | `print_image`（印在玻璃片上的图） |
| `liquid_matte`（配方） | `key_a`、`key_b`：记着液体每一点透过率（R）、高光（G）、厚度（B）的贴图。不给什么都画不出来，展示场景里没有它 |
| `shard_crystal`（配方） | 一份逐面法线的碎片网格，带顶点色和重心坐标的 UV（约定写在着色器开头）。展示场景里搭了一个简化的（`demo/pages/objects_page.gd`） |
| `VtStrokeMark` | `path`（折线的点） |
| `VtHelixWatermark` | `helices`（脊线和粗细） |
| `VtWordmark` | `lines`（每行的字、字样和基线位置） |

文案全部由使用方传入，库里没有任何写死的字。

## 已知的缺口

- **不是 1080p 不行**：舞台尺寸固定是 `VtTokens.STAGE_SIZE`，平面元件都按这个尺寸的像素写。
- **暗色字样和亮色字样不是一一对应的**：暗色那组是另一套字号。`VtFlatText` 和上表里带 `_color_override` 的元件可以直接换颜色；`VtWordmark`、`VtTrackedText`、`VtSweepLabel`、`VtWarningBox` 的字只能换字样，没有对应的暗色字样时得在 `tokens.gd` 里加一个。
- **`VtTagChip` 的字偏下**：字的基线固定在主体高度的 0.85 倍，默认 26 高配 15 号字时上面空 11、下面空 4。
- **交互节奏不压缩第一条轨道之前的等待**：时间表第一条轨道在几秒开始，两种节奏下就都在几秒开始。要让开头也跟着压，时间表就从 0 秒写起。
- **只有 `flicker`、`blink` 能标成环境性的轨道**（`ambient`）：一直在动的东西（绕圈、慢慢漂）用 `ramp`、`keys` 写时，交互节奏认为这段时间有东西在动，这段的停顿不会被压掉。
- **`VtConsoleColumn` 的位置是整屏的绝对位置**，不跟着节点走，要挪得逐个改「版面」属性。
- **`VtScreenGlitch` 的 `band` 和切条的行按整屏算**：只铺在一小块上时切条、分离、拖影、反相能用，`band` 不能用。
- **中文先按繁体字形出**（Noto Sans TC），它没有的简体字（这、开、关、读、选……）由 Noto Sans SC 补上，所以简体、繁体都能显示。两套字体共有的字用的是繁体那套的写法，个别字和大陆的标准写法有细微差别。整个项目只用简体时，把 `tokens.gd` 的 `FONT_CJK` 指到 `NotoSansSC-VF.ttf`。
- **舞台不把鼠标点击转给平面层**（显示用的是一张贴图）。
- **一个场景里放两个舞台**时，两边共用同一份后期材质。
- **两条管线不能同屏**，显示值的配方里只有 `card_resin` 有换算成场景值的开关（见「材质配方的前提」）。
- **舞台没有按内容切设置的入口**：TAA、次表面的尺度、泛光阈值、`tone_bypass` 都要使用方自己设、自己复原（展示场景的做法在 `demo/pages/materials_page.gd`）。
- **几个配方的参数是按某一种摆法写的**，换个摆法要用副本改：`frosted_resin` 的渐变和缝隙高度（按板底在 0 的局部 y）、`glass_slab` 的雾化系数（按后板离玻璃 0.8）、`xray_shell_dark` 和 `solid_*` 假定的光方向（按 Z 朝上的世界）、`grid_floor_dark` 的远处淡出距离、`shard_crystal` 的压扁深度。
- **`VtGlassStack` 不把板的尺寸写进玻璃板配方**（`slab_size`）；**`VtCardRibbon.build` 会改传进来的材质**，要传副本。
- **`resin_bead`、`film_transmit`、`focus_haze` 等着色器没有配方文件**，要自己建材质。`film_transmit` 把顶点色的 RGB 当透射比，`VtRevolveMesh` 的顶点色只有 R，直接配出来是红的。
- **玻璃珠在白底上不够透**：`glass_bead` 是奶白的球，`glass_bead_clear` 是奶白的珍珠。
