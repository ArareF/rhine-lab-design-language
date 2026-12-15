# 元件库标准化

目标：`addons/vitrine/` 拿到别的 Godot 项目里就能用。库里只留通用的东西，原片专用的东西回到 `lab/`。整理不能改变全片的画面。

这里写规则、回归办法、库的现状和还在的缺口。每一步怎么做的、当时的数字，在 `docs/lab-notes/S1-split.md` 到 `S4-tempo.md`。

## 什么留在库里

判断一样东西归谁，只问一句：**换一个和莱茵生命无关的项目，它还有意义吗？**

| 留在库里 | 回到 `lab/` |
|---|---|
| 一种质感的配方：磨砂树脂、厚玻璃、透光树脂板、X 光壳…… | 绑着某个原片时间点、某一幕、某份烘焙贴图的配方（名字里带 `0024`、`0026`、`motion`、`_act` 的多半是） |
| 全局的设计常量：颜色、字体、字样、线宽、动效时间 | 原片某一幕的版面：某个元件摆在 1920×1080 舞台的哪个位置 |
| 组件，以及组件自己的默认尺寸 | 文案、时间表、镜头、3D 主体的搭建脚本 |

库不能引用 `lab/`、`assets/local/`、`reference/`，也不能出现品牌字样。拿不准的先留在库里，在结果里列出来，由主会话定。

## 回归办法

整理前后各截一套图，逐张比。

```
tools/regress.sh capture captures/regress/<名字>
tools/regress.sh compare captures/regress/base_fx captures/regress/<名字>
```

- 一套图有两部分：全片串联按原片秒数抽 41 帧（`film/`），`lab/shots/` 里每个镜头单独截一张（`shots/`）。一套约 7 分钟。
- 截图时 Godot 带 `--fixed-fps 60`：每帧走固定的时间步长，不看真实时间。颗粒、磨砂的抖动、按时间走的镜头都只由"第几帧"决定。
- `base_fx` 是整理前的代码（提交 `R8 正式烘焙` 那一版）截的，S1–S4 都和它比。`s4` 是 S4 验收后截的。
- 验收标准：`compare` 报「不同 0 张，B 缺 0 张」。固定帧步长以后绝大多数图逐像素相同；少数几张同一份代码截两次也会差一点点（实测最多 0.2% 的像素差 1–4 级，平均差 0.002，来源没查清），平均差 ≤ 0.01 且最大差 ≤ 8 的标成「抖动内」，不算不同。抖动的图每次不固定（S1、S2 里先后出现过 12 张，多数在阵列、档案幕、无限环那几段）；对某一张有疑问时，同一份代码再截一套互比，看它自己两次之间是不是也这样。
- 不带 `--fixed-fps` 截的图不能这样比：颗粒按真实时间取帧号，带时间线的镜头按真实时间走，同一份代码两次之间就能差 0.3–5 级。
- 挪过文件或新加了带 `class_name` 的脚本以后，先跑一次 `"$GODOT" --path . --headless --import` 再截图，让 `.godot/` 里的类名表和 uid 缓存刷新。
- `capture` 遇到 Godot 报错只打印、不中断。截完要看输出里有没有 error，再看 `compare` 报的"B 缺图"。
- 回归只跑 Godot，测不到 `tools/blender/` 的 Python 脚本。改了它们的路径，要另外核对拼出来的路径都存在。

## 路线

四步都做完并验收了（2026-11-24）。每一步的方案、结果、回归数字在 `docs/lab-notes/` 下各自的记录里。

| 步 | 内容 | 记录 |
|---|---|---|
| S1 分家 | 37 个跟着原片走的材质配方搬到 `lab/materials/`，原片的版面常量搬到 `lab/pv_layout.gd` | `lab-notes/S1-split.md` |
| S2 版面收回组件 | 53 个只属于单个组件的版面数值改成组件自己的属性；`tokens.gd` 只剩全局的东西 | `lab-notes/S2-layout.md` |
| S3 通用舞台、插件入口、展示场景 | 舞台 `VtStage` 进库，实验室继承它；`plugin.cfg`、`addons/vitrine/README.md`；十二页展示场景；磨砂↔清晰盖板的通用配方和组件；11 个组件补了颜色属性 | `lab-notes/S3-stage-gallery.md` |
| S4 交互节奏 | 修了交互节奏的两个毛病（开始时刻算成 NaN、一串关键帧会跳值）；四科主任卡各拆成一份编排，能单独切节奏；出了并排视频 | `lab-notes/S4-tempo.md` |

这一轮没做（用户 2026-11-23 定）：58 个字样合并成一套字阶；3D 主体（阵列、档案盒、分子等）进库。

## 库的现状

- **边界**：`addons/vitrine/` 不引用 `lab/`、`assets/local/`、`reference/`，没有品牌字样。单独拷进一个空的 Godot 4.7 项目（Forward+）能跑展示场景，不用设任何项目设置；同一种显卡驱动下成品图和本项目逐像素相同或只差抖动。
- **怎么上手**：`addons/vitrine/README.md`（给别的项目看的，自洽）。展示场景 `addons/vitrine/demo/gallery.tscn`，十二页：固定版面、信息组件、图形与底纹、故障与虚焦、动效原语、组合编排，材质六页（磨砂树脂、树脂卡片、玻璃面板、磨砂↔清晰盖板、单体物件、线框）。成品图在 `captures/demo/`。
- **舞台**：`addons/vitrine/stage/`（`VtStage`）。3D 视口（独立的 3D 世界、线性 HDR）→ `film_finish` → 平面层 → 等比显示。`lab/lab.tscn` 继承它。
- **数值分三处放**：全局的在 `tokens.gd`；元件自己的尺寸和颜色是元件的 `@export` 属性；元件摆在舞台哪里由使用方定（原片的在 `lab/pv_layout.gd`）。
- **材质配方**：库里 23 个通用的，每个要什么几何体、光、视口设置才对，写在 `addons/vitrine/README.md`「材质配方的前提」。跟着原片走的 37 个在 `lab/materials/`。

## 约定

- **两条管线不同屏**。一半配方算场景值，走调色管线；另一半直接给显示值，要 `tone_bypass`，不能有雾和泛光。一个 3D 视口只能走一条。
- **一份编排 = 一次触发**。交互节奏按一份 `VtChoreography` 来压（开始时刻 0.2 倍、时长 0.5 倍、停顿最长 0.3 秒），第一条轨道的开始时刻两种节奏相同。一次点开、一次切换写成单独的一份；把很多次触发写在一份里，交互节奏压不动。`keys` 的一串关键帧算一步。
- **颜色覆盖**：组件里名字以 `_color_override` 结尾的属性，默认全透明表示"没设、跟字样走"，设成不透明的颜色才起作用。
- **不该改画面的改动要回归**，办法见上面「回归办法」。

## 等用户定的

现在没有。

## 还在的缺口

平面层和动效在前，材质和舞台在后，最后是交互节奏。每条的来龙去脉在对应的施工记录里。

| 现象 | 涉及的文件 | 建议 |
|---|---|---|
| **`VtTagChip` 的字偏下**。字的基线是主体高度的 0.85 倍（常量），默认 26 高配 15 号字时，字上面空 11、下面空 4。要改就得动现有的画法，这一轮没碰 | `components/tag_chip.gd` 的 `BASELINE_RATIO`、`OUTLINE_WIDTH` | 对一下原片 0:56 那个标签是不是就这样；不是的话把这两个常量改成属性（默认值不变） |
| **暗色字样和亮色字样不是一一对应的**。暗色那组是另一套字号。`VtFlatText` 和带 `_color_override` 的组件现在可以直接换颜色；`VtWordmark`、`VtTrackedText`、`VtSweepLabel`、`VtWarningBox` 的字还是只能换字样。展示场景的字样表亮暗两页所以还是不一样 | `tokens.gd`、这四个组件 | 和「字样合并成一套字阶」一起定。只想先能用，就给这四个也加 `_color_override` |
| **只有 `flicker`、`blink` 能标成环境性的轨道**。一直在动的东西用 `ramp`、`keys` 写，交互节奏就认为这段时间有东西在动，停顿不会被压到 0.3 秒 | `motion/choreography.gd` 的 `ramp`、`keys`、`set_at` | 加一个默认关的 `ambient` 参数 |
| **新：交互节奏不压缩第一条轨道之前的等待**。这是 `start_time()` 的约定，不是算错；但循环播的时间表（展示场景三页）开头会有一段原样的等待 | `motion/choreography.gd` 的 `_build_warp` | 循环播的时间表想连开头一起压，就在 0 秒放一条标记轨道，意思是「一轮从这里算起」 |
| **新：`VtLeadCallout` 的角标是两条叠着画的**，给半透明的颜色时拐角那一块叠了两层、更亮。默认的白是不透明的，看不出 | `components/lead_callout.gd` 的 `_draw_bracket` | 改成画一个 L 形的多边形（默认颜色下画面不变，但动了现有的画法，这一轮没碰）。现在在属性注释和 README 里写了「要不透明」 |
| **还有几处颜色写死，这一轮没碰**：`VtNameTag` 的标按贴图原色画；`VtFlatText` 字幕外圈的软阴影（`COLOR_CAPTION_HALO`）；`VtImageSlot` 占位框的灰 | `components/name_tag.gd`、`flat_text.gd`、`image_slot.gd` | 碰到要换的时候再加 |
| **`VtConsoleColumn` 的位置是整屏的绝对位置**，不跟着节点走 | `components/console_column.gd` | 改成相对节点的位置，默认值减去一个原点 |
| **固定版面的位置库里没有**。字标块、三行基线、页脚、竖轨、字幕的位置只在 `lab/pv_layout.gd`，展示场景在 `demo_page.gd` 开头又写了一遍同样的数 | `components/wordmark.gd` 等 | 库里要不要一份「默认摆法」，主会话定 |
| **简体和繁体共有的字用的是繁体那套的写法**。中文先走 Noto Sans TC，它没有的字才由 Noto Sans SC 补，个别共有的字和大陆的标准写法有细微差别 | `tokens.gd` 的 `FONT_CJK`、`FONT_FALLBACKS` | 片子的字幕是繁体，所以这个顺序不能全局换。只用简体的项目把 `FONT_CJK` 指到 `NotoSansSC-VF.ttf` |
| **`VtScreenGlitch` 的 `band`、切条的行都按整屏算**，只铺在一小块上时 `band` 不能用 | `components/screen_glitch.gd`、`shaders/screen_glitch.gdshader` | 现状够用，记一笔 |
| **两种显卡驱动的图不完全一样** | 读屏幕的三个着色器 | 不用处理，README 里写了 |
| **展示场景数字键只够十页** | `demo/gallery.gd` | 页再多就该加一个页码目录，或者按家族分组 |
| **配方分两种管线，不能放在同一个 3D 视口里**。显示值这一组里只有 `card_resin` 有换算成场景值的开关 | `shaders/resin_plate.gdshader`、`xray_shell*.gdshader`、`display_solid.gdshader`、`grid_floor.gdshader` | 都加一个默认关的 `scene_referred`。乘法、相加混合的壳能不能这样换算要先想清楚。README 里现在把这件事讲清楚了 |
| **舞台没有按内容切设置的入口**：TAA、次表面尺度、泛光阈值、`tone_bypass` 都得使用方自己设、自己复原 | `stage/stage.gd` | 舞台加一个「这份内容要的设置」的入口，实验室和展示场景都用它 |
| **泛光是好几个配方的隐含前提**。前提现在写进 README 了，环境的默认阈值没动 | `env/studio_environment.tres` | 共用环境的阈值默认就高一些，只有导光条那类镜头往下调（会改实验室的画面，要回归） |
| **`frosted_resin` 的三个高度按「板底在 0」写** | `materials/frosted_resin.tres`、`frosted_resin_corner.tres` | 给它一个像 `VtGlassPane` 那样的组件，或者 `VtRoundedBoxMesh` 加一个默认关的「原点放在底面」 |
| **`glass_cover` 着色器读顶点色，`VtRoundedBoxMesh` 没有** | `mesh/rounded_box_mesh.gd` | 现在由 `VtRevealCover` 补。别的着色器再碰到，就给 `VtRoundedBoxMesh` 加一个默认关的顶点色属性 |
| **`VtGlassStack` 不把板的尺寸写进玻璃板配方**（`slab_size`），后板的距离改了也不调 `haze_spread` | `components/glass_stack.gd` | `_ready` 里用配方的副本，把 `slab_size` 设成属性的值 |
| **`VtCardRibbon.build` 往传进来的材质里写参数** | `components/card_ribbon.gd` | 像 `VtCardChain` 那样先 `duplicate()` |
| **`VtCardChain` 的坐标是舞台像素**，放进透视场景要自己算缩放、挂到相机下面 | `components/card_chain.gd` | README 里给一段现成的写法，或者组件带一个「贴到这台相机前面多远」的方法 |
| **假定的光方向、淡出距离按原来那一幕写**：`xray_shell_dark`、`solid_*` 的 `light_direction` 按 Z 朝上；`grid_floor_dark` 的 `far_fade` 13–22 | `materials/` 里这几份 | 配方里留中性的值，跟幕走的数挪到使用方 |
| **`shard_crystal` 要的网格库里没有生成器**，深度默认是压扁的 | `shaders/shard_crystal.gdshader` | 3D 主体这一轮不进库。到时把碎片网格的生成和压扁参数一起搬 |
| **`liquid_matte` 离开原片抠的贴图画不出东西** | `materials/liquid_matte.tres` | 留着。要展示就得有一组不来自原片的贴图 |
| **`film_transmit` 把顶点色 RGB 当透射比，`VtRevolveMesh` 只写 R** | `shaders/film_transmit.gdshader`、`mesh/revolve_mesh.gd` | 给 `film_transmit` 配通用配方时一起定顶点色的约定 |
| **有着色器、没有配方的**：`resin_bead`、`focus_haze`、`film_transmit`、`film_xray`、`flat_gap`、`shadow_catcher`、`shadow_proxy`、`shard_glint`、`shard_shadow`、`shard_veil_mul`、`cutout_halftone` | `shaders/`、`post/` | 逐个定：配一份通用配方，或者标成某个主体专用 |
| **`amber_light_strip` 的用法和设计规范对不上**：它是灯条，`DESIGN.md` 写原片的选中高亮不是灯条。没人引用它 | `materials/amber_light_strip.tres` | 去留主会话定 |
| **玻璃珠在白底上不够透** | `materials/glass_bead*.tres` | 质感上的差距，不是摆法能解决的 |
| **内容要驱动后期参数时，是按场景根的路径找舞台里的节点**（`lab/` 下 7 个时间线 11 处写着 `"Stage"`、`"Stage/Film"`，找不到不报错）。库没有"内容找到自己所在舞台"的入口 | `lab/*_timeline.gd`、`stage/stage.gd` | 和上面"按内容切设置的入口"一起做；做之前 `stage.tscn` 里这几个节点不能改名 |
| **不是 1080p 怎么办**。舞台尺寸取 `VtTokens.STAGE_SIZE`，平面层组件按 1080p 的像素写，只放大视口平面层不会跟着放大 | `stage/stage.gd`、`tokens.gd` | 先定目标（等比放大，还是换版面） |
| **一个项目里放两个舞台会共用同一份后期材质**；舞台不把鼠标输入转给平面层 | `stage/stage.tscn` | 真做成可点的界面时处理 |
| **主任卡有两科没进一秒**（按入场完成量：玻璃片、名牌、DIRECTOR 标签、立绘都到位）。NRG 0.85 秒、ORIG 0.90 秒进了；STRU 1.04 秒，最晚的是玻璃片滑入的收尾，0.74 秒以后只剩一点点蹭到位；ECO 1.16 秒，最晚的是立绘揭开，它 0.80 秒才开始（原片里就排得晚）。用户定了先这样 | `motion/choreography.gd` 的 `set_tempo` | 再调全局常量治不了 ECO。要治的话，让一份编排能标出「入场到这里算完」，节奏规则把这一段整体压进一秒 |
| **步骤重叠以后，3D 里的前后遮挡可能和原片不一样**。STRU 主任卡的名牌弹出来时，被还在飞的玻璃片挡 17 帧（60 帧算，触发后 0.45–0.72 秒），看得出来。节奏规则只管时间，不知道「这一步要等那一步让开」 | `lab/department_section.gd`、数据 | 先看用户觉得碍不碍眼。要治的话是给编排加「等某一步走到多少再开始」的先后关系，不是调常量 |
| **环境性的闪烁在交互节奏下也被压快**。`ambient` 只管「不算在有东西在动里」，时长照样乘 0.5 | `motion/choreography.gd` 的 `set_tempo` | 环境性的轨道时长不压。主任卡的 DIRECTOR 连闪现在也没标 `ambient` |
| **只拆了主任卡这一次触发**。面板入场、退场，别的幕，都还是整幕一份、只按原片节奏用 | `lab/` 各时间线 | 要看哪一段的交互节奏再拆哪一段 |
| **触发还是片内时间到点自动发生**，不是点一下才开始 | `lab/department_timeline.gd` | 真做成可点的界面时，每一份编排自己从 0 走（`VtFlatLayer` 不接时钟就是这样） |
| **库的使用说明没写「一次触发写一份」**，展示场景里也没有拆成几份的例子 | `addons/vitrine/README.md`、`demo/pages/sequence_page.gd` | 定了约定以后补 |
| **逐帧存图的文件名只有三位数**，一次最多存 999 张（60 帧时约 16 秒） | `lab/department_timeline.gd` | 够用，记一笔 |
