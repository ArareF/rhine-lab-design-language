# S3 通用舞台、插件入口、展示场景

元件库标准化的施工记录（2026-11-23 至 11-24）。这是当时的记录，现状和还在的缺口看 `docs/LIBRARY.md`。

用户 2026-11-23 确认。分三块，按顺序做，各自验收。

### 为什么要先抽舞台

画面要对，靠的是一套固定的叠法：3D 视口输出线性 HDR → `film_finish` 调色、加颗粒 → 平面层叠在后期之上（所以平面层永远锐利）→ 等比显示到窗口。这套叠法、渲染质量设置、按环境的色调映射器选调色管线，现在全写在 `lab/lab.tscn` 和 `lab/lab.gd` 里。库里只有零件（`film_finish.gdshader`、`studio_environment.tres`、`VtFlatLayer`），别的项目得照着实验室重搭一遍。展示场景也需要这个舞台，所以先抽。

### S3a 通用舞台

- 库里加一个舞台组件（场景加脚本，名字和目录由设计阶段定，类名带 `Vt` 前缀）。它负责：那几层节点和它们的叠法、舞台尺寸、渲染质量设置、调色管线的选择、把 3D 内容和平面层放进去的入口、取一帧成品图的入口。
- `lab/lab.tscn`、`lab/lab.gd` 改成用它。只有实验室用的留在 `lab/`：对照层和金帧、命令行覆盖（`--view.`、`--env.`、`--film.`、`--node.`、`--mat.`、`--flat.`）、切镜头、帧率统计、全片串联。
- `lab/film_chain.gd` 自己给每一幕建视口。它要不要也改用舞台组件，设计阶段给判断；原则是不为了"统一"去动跑得好好的东西，除非不动就得在库和实验室各留一份同样的叠法。
- 不改画面：截一套和 `base_fx` 比，「不同 0 张，B 缺 0 张」。
- 命令行用法不变：`tools/capture.sh`、`tools/regress.sh`、`lab.gd` 开头列的参数都照旧能用。

分两阶段：先只读出设计（节点结构、对外的属性和方法、哪些代码搬走哪些留下、`lab.gd` 改完大概的样子、风险），主会话看过再实现。

### S3b 插件入口和使用说明

`addons/vitrine/plugin.cfg`（不在 `project.godot` 里启用，库靠 `class_name` 就能用）和 `addons/vitrine/README.md`：怎么拷进别的项目、要求（Godot 4.7、Forward+）、舞台怎么用、设计常量和组件属性怎么改、哪些东西是占位槽要自己给图。

### S3c 展示场景

放 `addons/vitrine/demo/`，只依赖库，不引用 `lab/`、`assets/local/`、`reference/`，不出现品牌字样（文案用中性的占位词）。三页，按键切页、切亮暗：

- 平面元件：每个平面层组件摆一个。
- 材质：22 个通用配方挂在简单几何体上，放进影棚环境。
- 动效：`VtChoreography` 的各个原语各演一遍，能切原片节奏和交互节奏。

做的过程中库里缺什么就记下来。已知的几件：磨砂↔清晰盖板在库里没有脱离档案盒模型的配方；`VtConsoleColumn` 的位置是按 1080p 整屏写的；字标的行位置不在库里；库里有 16 个着色器没有通用配方，其中名字带 `cassette` 的几个看着是档案盒专用的。

验收：

- **换个项目能跑**：把 `addons/vitrine/` 单独拷进一个空的 Godot 4.7 项目（Forward+），展示场景能打开、三页亮暗都能截图。需要宿主项目设什么（窗口拉伸等），写进 README，不能靠本项目的 `project.godot` 碰巧设对。
- **命令行能截图**：`<godot> --path <项目> res://addons/vitrine/demo/gallery.tscn -- --page=<页> --dark=<0|1> --capture=<绝对路径.png>`，主会话靠它验收、出图给用户看。
- **质感要对**：材质页是给用户看这套语言的，要有原片那种逆光、高调、通透的样子（`docs/DESIGN.md`「光与氛围」「玻璃分级」），不能是一排平光下的色块。某个配方离开原片的模型或贴图就展示不出质感的，如实列出来，不硬凑。
- **不动实验室的画面**：做完截一套和 `base_fx` 比，「不同 0 张，B 缺 0 张」。

### 结果

#### S3a 通用舞台

已验收（2026-11-23）。两步回归对 `base_fx` 都是「不同 0 张，B 缺 0 张」，主会话独立重截的 `s3a_main` 也是（逐像素相同 49，抖动内 12）。

验收时查过一件事：`shots/cassette_clear`、`shots/cassette_frosted` 在 S3a 的三套图里对基线都差同样的 73、163 个像素，而三套之间互相一样，看着像固定差别。单独各重截六次，结果在两种状态之间跳（和基线逐像素相同，或者差那 73 / 163 个像素），所以是抖动，不是这次改动造成的。抖动会在两种结果之间来回跳，所以判断一张图是不是固定差别，要单独多截几次，不能只看两三套图互相一样。

##### 做了什么

- 库里新加舞台：`addons/vitrine/stage/stage.tscn` + `stage.gd`（`VtStage`，`extends Control`）。节点和 `lab.tscn` 原来的一样：`View3D`（3D 视口）→ `Stage`（2D 合成：`Film` 挂 `film_finish` → `Flat` 平面层）→ `Display`（等比显示）。属性逐条照抄，只多了 `View3D` 的 `own_world_3d`（见下）。
- `lab/lab.tscn` 改成 `stage.tscn` 的继承场景，`lab/lab.gd` 改成 `extends VtStage`。节点路径一个没变。实验室自己加的 `Stage/Compare`（在 `Flat` 后面）、`Hud` 留在 `lab.tscn`。
- `VtStage` 对外的东西（没有 `@export`，用法写在 `stage.gd` 文件头）：

| 成员 | 说明 |
|---|---|
| `view_3d`、`canvas`（`Stage` 视口）、`film_rect`、`flat`、`display` | 五个节点 |
| `film` | `film_finish` 的材质 |
| `graded`（默认开） | 调色管线开关，同时管 `View3D` 的 `use_hdr_2d` 和 `film_finish` 的 `hdr_grade` |
| `VtStage.is_graded(环境)` | 判断规则：有环境而且色调映射是线性 |
| `reset_film()` | `film_finish` 全部参数回到舞台 `_ready` 时的值，再按 `graded` 写回 `hdr_grade` |
| `VtStage.film_parameters(材质)` | 一份材质全部着色器参数现在的值。从 `FilmChain` 搬来 |
| `grab()` | 取一帧成品图，不等帧 |

- 舞台在 `_ready` 里做的事：设五条全局渲染质量（次表面、景深质量和光斑形状、两种软阴影，注释里列了，也写了宿主想换档位怎么办）；四个节点的尺寸按 `VtTokens.STAGE_SIZE` 设一遍；接两张视口贴图；记下 `film_finish` 开机时的参数。
- 从 `lab.gd` 搬进舞台的：五个节点成员、`_film_defaults`、`_configure_rendering()`、`_reset_film()`、接贴图的两行、调色管线判断的最后三行、截图取图那一行。别的都留在 `lab.gd`：切镜头（`_load_shot` 的调用顺序没动）、换平面层、视口覆盖和恢复、全部命令行覆盖、金帧和对照、Hud、截图、帧率统计、全片串联。没有删函数。`lab.gd` 从 421 行到 391 行。
- `lab/film_chain.gd` 没有改用舞台组件：它用的就是舞台那一条 Film → Flat → Display，自己只多建各幕的 3D 视口和叠化的盖板。动了两处：`film_parameters()` 搬走（改调 `VtStage.film_parameters()`），判断调色管线的那一行换成 `VtStage.is_graded()`。`run()` 的六个参数没变。

##### `own_world_3d`

开了，留着。`View3D` 原来和根窗口共用一个 3D 世界；开了以后舞台里的 3D 和宿主项目主窗口里的 3D 互不相干。

分两步验的：第一步完全照抄（不开），第二步只加这一行，两步各截全套。另外拿五科里的分子（它有一张跟主画面共用世界的离屏视口，`docs/lab-notes/F6-molecule-refraction.md`）单独比了开和不开：`department_act` 定格 98.0、104.0，两张都在抖动内（最大差 1 级）。

##### 文件

| 文件 | 改动 |
|---|---|
| `addons/vitrine/stage/stage.gd`、`stage.gd.uid`、`stage.tscn` | 新增 |
| `lab/lab.tscn` | 改成继承场景，只剩 `Compare`、`Hud` 和对照材质；场景 uid 没变 |
| `lab/lab.gd` | `extends VtStage`，`_ready` 先调 `super()`；搬走的部分换成调舞台；文件头的舞台结构说明搬到 `stage.gd` |
| `lab/film_chain.gd` | 上面说的两处 |
| `lab/tests/shot_switch_probe.gd` | `FilmChain.film_parameters` 换成 `VtStage.film_parameters`（一行） |
| `lab/shot.gd` | 两处注释点明舞台是 `VtStage` |
| 文档 | `CLAUDE.md` 目录表两行；`docs/GLASS.md` §6「结构」；本文件 |

库里没有引用 `lab/`、`assets/local/`、`reference/` 的地方，没有品牌字样（搜过 `addons/vitrine/stage/`）。`tools/capture.sh`、`tools/regress.sh`、`project.godot` 没动。

##### 回归

都带 `--fixed-fps 60`。`--headless --import` 没有 error、warning，`VtStage` 进了类名表。截图过程的输出里没有 error。

| | 对 `base_fx` |
|---|---|
| 第一步（照抄）`captures/regress/s3a` | 61 张：逐像素相同 46，抖动内 15，不同 0，B 缺 0 |
| 第二步（开 `own_world_3d`）`captures/regress/s3a_world` | 61 张：逐像素相同 49，抖动内 12，不同 0，B 缺 0 |

抖动内最大的还是 `film/f05375`、`f05625`（0.13–0.18% 的像素差 1–5 级），和 S1、S2 记的是同一批。

回归测不到的三条路，改之前先截了一套，两步之后各截一套和它比（70 张）：

| | 第一步 | 第二步 |
|---|---|---|
| 叠化段每帧只等 1 帧（`--full=200.5 --full_to=203 --full_settle=1`，62 张；视口先后画反了会晚一帧） | 相同 17，抖动内 45 | 相同 14，抖动内 48 |
| 旧管线（`--env.tonemap_mode=4`，`array`、`cassette_clear` 各一张；走 `graded` 关的那条路） | 相同 1，抖动内 1 | 相同 1，抖动内 1 |
| 时间线自己逐帧存图（`opening_act` 21.9–22.1，6 张；走时间线里写死的 `"Stage"` 路径） | 相同 6 | 相同 6 |

叠化段抖动的张数多，是这一段自己的：同一份代码截两次互比也有 35 张在抖（最大差 3 级）；相邻两帧之间平均差 1.76、最大 114，晚一帧不会是这个量级。

别的检查：

- `lab/tests/shot_switch_probe.gd`：改之前、第一步、第二步各跑一次，都是「参数不一致 0 处」；22 张图和改之前比，第一步相同 17、抖动内 5，第二步相同 15、抖动内 7，没有不同。
- 对照层和按键（临时探针，发真的按键事件，没留在项目里）：根下是 `View3D`、`Stage`、`Display`、`Hud`，`Stage` 下是 `Film`、`Flat`、`Compare`；`C` 连按四下依次是擦除、半透明、差值、关，Hud 的字跟着变；`[`、`]` 换金帧；数字键切镜头。三种模式各存一张图，按 `lab/compare.gdshader` 的公式用「关」那张和金帧算出该有的样子来比：擦除（分界线在最右）逐像素相同，半透明平均差 0.35，差值平均差 0.83（差值放大 2 倍，都是颗粒）。
- 命令行覆盖各试了一个，都生效（和不带覆盖的图比有差）：`--film.`、`--view.`、`--env.`、`--node.`、`--flat.`；`--mat.` 和 `--view.` 写错名字时报的还是原来那两句；`--benchmark=30` 打印帧率后退出。

##### 留着没处理的

- **时间线按名字找舞台里面的节点**：`lab/` 下 7 个时间线共 11 处写着 `get_tree().current_scene.get_node("Stage")`（逐帧存图，7 个都有）或 `"Stage/Film"`（写转场模糊、故障：`archive_act`、`opening_act`、`department`、`infinity` 四个）。也就是内容要驱动 `film_finish` 的参数时，现在是按场景根的路径去找，库还没有「内容找到自己所在舞台」的入口。眼下靠 `lab.tscn` 继承舞台、节点名不变撑着；`"Stage/Film"` 找不到时不报错，模糊和故障会悄悄没有。`stage.tscn` 里这几个节点改名之前要先处理这 11 处，还有 `shot_switch_probe.gd` 里的两处。
- **不是 1080p 怎么办**：舞台尺寸取 `VtTokens.STAGE_SIZE`，没做成属性。平面层的组件都按 1080p 的像素写（`VtConsoleColumn` 的位置、`film_finish` 色散的参考宽度也是），只放大视口平面层不会跟着放大。
- `addons/vitrine/post/film_finish.gdshader` 开头的注释当时还写着「lab.gd 按镜头环境的色调映射自动设置」，S3b 已经改成指向舞台的 `graded`。
- 这些只有实验室在用，没进舞台：按镜头改视口属性再恢复、换平面层、切相机、多个 3D 来源的切换和预热（`film_chain`）。
- 舞台不把鼠标输入转给平面层（`Display` 是一张贴图）。
- 一个项目里放两个舞台时，两边共用同一份 `film_finish` 材质（它是 `stage.tscn` 里的子资源），要各自一份得另外处理。现在没人这么用。
- `stage.tscn` 没有 uid，`lab.tscn` 按路径引用它（和库里的材质配方一样）。

##### 要人看一眼的

- 擦除对照时分界线跟着鼠标走：探针里鼠标不在窗口上，分界线停在最右边，只验了这一个位置。
- 在编辑器里打开 `lab/lab.tscn`、`addons/vitrine/stage/stage.tscn`：继承场景显示正常，F5 能跑。验证全程没开编辑器，只跑过命令行。
- `--orbit` 没试（代码没动）。
- `--full=0` 实时从头播到尾没跑，只跑了逐帧存图的 41 个时刻和叠化那一段。

#### S3b 插件入口和使用说明

待主会话验收。

##### 做了什么

- `addons/vitrine/plugin.cfg`（版本 0.1.0）和 `plugin.gd`（`@tool`、`extends EditorPlugin`，里面什么都不做）。没有在 `project.godot` 里启用。
- `addons/vitrine/README.md`：这是什么、要求、怎么拷、看展示场景、舞台怎么用（带一段能直接跑的代码）、改常量和组件属性、要自己给图的地方、已知的缺口。
- `addons/vitrine/post/film_finish.gdshader` 第 2 行的注释从「lab.gd 按镜头环境的色调映射自动设置」改成指向舞台的 `graded`。只改了这一行注释。

##### README 里的话是怎么验的

| 说法 | 怎么验的 |
|---|---|
| 宿主项目不用改项目设置 | 空项目（`project.godot` 只有项目名和 Forward+）里截 18 张图，和本项目的比，见 S3c「换项目测试」 |
| 不启用插件也能用；启用了不做任何事 | 空项目不启用时全部页面能跑；在空项目的 `project.godot` 里启用后，`--headless --import`、`--headless --editor --quit` 都没有报错，`info` 页截图和不启用时逐像素相同 |
| 舞台那段代码 | 从 README 里原样取出来当场景根的脚本，在空项目和本项目里各跑一次：编译通过，3D 方块、平面层的字、调色和颗粒都在图上。两边（Vulkan 对 D3D12）最大差 5 级、平均差 0.002 |
| `frosted_resin` 直接挂上是带网点的深灰 | 同一段代码把方块换成这个配方，看图确认；再开 TAA，网点淡了但还是深灰（没有背光）。「有背光就对」没在裸舞台上验，来自着色器注释 |
| 两个舞台共用后期材质 | 同一个场景里实例化两个舞台，`film` 是同一个对象 |
| 简体字缺字 | `FontFile.has_char` 查了一串字，Noto Sans TC 缺「这开关载读编档权认选择验数」 |
| 五条全局渲染设置、`grab`、`graded`、`reset_film` | 读 `stage.gd`；展示场景入口每次换页都调 `graded = true` 和 `reset_film()`，探针确认换页后改过的 `graded`、`grain_strength` 回到了原值 |
| 舞台不转发鼠标 | 只读了 `stage.tscn`（`Stage` 视口不在 `SubViewportContainer` 里），没有点过 |

#### S3c（骨架、平面元件页、动效页）

待主会话验收。这一节写的时候材质页只有占位；材质页后来做成六页，见下面「S3c（材质页）」。暗色页的样子、交互节奏的时长、成品图后来在「S3d 收尾」里改过。

##### 做了什么

展示场景在 `addons/vitrine/demo/`，入口 `gallery.tscn`。这一步做了前六页（材质那一页是占位），页名是命令行 `--page=` 用的：

| 数字键 | 页名 | 内容 |
|---|---|---|
| 1 | `layout` | 固定版面：`VtWordmark`、`VtFooterMark`、`VtSideRail`、`VtConsoleColumn`、`VtCornerMarks`、`VtLeadLine`、`VtFlatText`（一张字样表、一行字幕）、`VtGradientBackdrop`（整页的底）、`VtFlatLayer`（这一页的根） |
| 2 | `info` | 信息组件：`VtTagChip`、`VtPrintBox`、进度条（两个 `VtPrintBox`）、`VtFileBox`、`VtWarningBox`、`VtNameTag`、`VtLeadCallout`、`VtSweepLabel`、`VtTrackedText`、`VtDotPager`、`VtRingRow` |
| 3 | `graphics` | 图形与底纹：`VtGridField`、`VtHexField`、`VtHelixWatermark`、`VtFloatTile`、`VtHatchBlock`、`VtGradientBackdrop`、`VtStrokeMark`、`VtRingArc`、`VtImageSlot`、`VtImageSequence` |
| 4 | `fx` | 故障与虚焦：`VtDefocusGroup`（四个状态）、`VtGlitchGroup`（两个状态）、`VtNoiseBar`、`VtScreenGlitch`（三个窗口） |
| 5 | `motion` | 动效原语：`ramp`、`set_at`、`keys`、`fade`、`type_on`、`switch_text`、`wipe_retype`、`sweep`、`grow_line`、`retract_line`、`converge_line`、`collapse_line`、`settle`、`pop_in`、`flicker`、`blink`，十六格，循环播 |
| 6 | `sequence` | 组合编排：引线、角标框、控制台字（逐字再切换）、标签条、三个方块落定、状态字、文件框和三行字、进度条、点列、圆环和橙点、字幕，错开入场，停一会儿，一起退场 |
| 7 起 | 材质六页 | 当时是一页占位（`materials`），现在是 `resin`、`cards`、`glass`、`cover`、`objects`、`wire`，见「S3c（材质页）」 |

- 平面元件分了四页，动效分了两页：原语一页，组合编排单独一页。组合编排要拿来判断交互节奏，占满一屏更像真的用法。
- `components/` 里 32 个平面组件全部出现了；3D 的 7 个（`VtGlassStack`、`VtGlassPane`、`VtPrintSheet`、`VtScreenPlate`、`VtCardChain`、`VtCardRibbon`、`VtLabelStrip`）留给材质页。`VtChoreography` 的 16 个造轨道方法全部出现了。
- 亮暗各一套。暗色页里，墨色写死的元件垫一块纸色底，类名后面标 `LIGHT ONLY`（`VtConsoleColumn`、`VtCornerMarks`、`VtTagChip`、`VtNameTag`、`VtLeadCallout`）。组合编排页的暗色版没有角标框。（S3d 起这五个元件有颜色属性，纸色底和标注都拿掉了，角标框放回去了，见「S3d 收尾」。）
- 两种节奏：动效两页的页名右边写着现在的节奏和一轮多少秒，下面一条线走进度。原语页一轮 3.40 秒，交互节奏 1.02 秒；组合编排一轮 7.00 秒，交互节奏 2.20 秒。（交互节奏的两个数是每份时间表在 0 秒垫着一条空轨道时的；S3d 去掉以后是 1.72 秒和 2.34 秒。）
- 入口用的是「把 `stage.tscn` 实例化成子节点」，不是继承。实验室已经验过继承，别的项目更常见的是往自己的场景里放一个舞台，展示场景顺带验这条路；入口自己的换页、按键也不用混进舞台。
- 截图时入口不听按键：截图窗口弹出来会抢到键盘焦点，做的过程中真的被换过一次页。`lab/lab.gd` 截图时照样听按键（数字键会切镜头），没动它，见「留给主会话定的」。

##### 文件

| 文件 | 内容 |
|---|---|
| `addons/vitrine/demo/gallery.tscn`、`gallery.gd` | 入口：页的清单（`PAGES`）、按键、命令行、时钟、按键说明那一行 |
| `addons/vitrine/demo/demo_page.gd` | `VtDemoPage`（`extends VtFlatLayer`）：页的基类，加各页共用的版面位置、亮暗取色、类名小字、纸色底、循环 |
| `addons/vitrine/demo/pages/` | `layout_page.gd`、`info_page.gd`、`graphics_page.gd`、`fx_page.gd`、`motion_page.gd`、`sequence_page.gd`、`materials_page.gd` |
| `addons/vitrine/demo/README.md` | 怎么跑、命令行、每页内容、怎么加一页、3D 页要注意的 |
| 各脚本的 `.uid` | `--headless --import` 生成的 |

库里原有的文件只改了 `film_finish.gdshader` 那一行注释，组件没有加属性。展示场景和 README 里没有 `res://lab`、`assets/local`、`reference` 的引用，没有品牌字样（搜过）。

##### 页的接口

一页是一个继承 `VtDemoPage` 的脚本，在 `gallery.gd` 的 `PAGES` 里登记一行。入口在它进树之前给 `stage`、`dark`、`tempo`、页码和页名，之后每帧调 `seek(秒)`。切亮暗、切节奏都是把这一页重装一遍。

页要写 `_compose()`（摆平面元件）、`_choreograph(motion)`（时间表，从 0 秒写起，`mark_loop(motion, 结束秒数)` 标一轮）。3D 页再写 `_compose_3d()`，返回 3D 内容的根节点，基类把它放进 `stage.view_3d`，换页时清掉。详细的在 `addons/vitrine/demo/README.md`。

3D 这个入口用探针验过：临时造一页带 `_compose_3d()` 的页装进入口，图上有经过调色和颗粒的 3D 方块，字标、页脚和标注压在上面；换页以后 `view_3d` 里是空的，页里改过的 `graded` 和 `film_finish` 参数回到了原值。

##### 怎么跑

```
"$GODOT" --path "$ROOT" res://addons/vitrine/demo/gallery.tscn
"$GODOT" --fixed-fps 60 --path "$ROOT" res://addons/vitrine/demo/gallery.tscn -- --page=sequence --dark=0 --tempo=1 --time=1.5 --capture=<绝对路径.png> --frames=8
```

`--tempo` 0 是原片节奏，1 是交互节奏（默认）。`--time` 不给就从 0 开始走。按键：← → 换页，数字键跳页，`D` 亮暗，`T` 节奏，`R` 重播。

成品图在 `captures/demo/`：五张静态页亮暗各一张（`<页名>_<light|dark>.png`），动效两页亮暗、两种节奏在同一时刻各一张（`motion_*_t1.0.png`、`sequence_*_t1.5.png`），共 18 张，加一张总览 `overview.jpg`。

##### 验过的

- 同一条命令带 `--fixed-fps 60` 截两遍，18 张逐像素相同。
- 按键：探针往入口发真的按键事件，← →（含首尾绕回）、数字键 1 5 7、`D`、`T`、`R` 都对；`D` 不动时钟，`T`、`R`、换页时钟归零；没有的页码（9）不动。
- 每页的图都读进来看过，按留白、对齐、重叠、出界挑过毛病。

##### 换项目测试

空项目在 `<本地临时目录>\s3c\host\`：`project.godot` 只有项目名和 `config/features=PackedStringArray("4.7", "Forward Plus")`，`addons/vitrine/` 是直接拷的。`--headless --import` 没有 error、warning。

| 空项目的设置 | 18 张图和本项目的比 |
|---|---|
| 什么都不设（这台机器上默认用 Vulkan） | 逐像素相同 8 张；8 张有 2–20 个像素差 1 级（圆弧、圆点的边）；`fx` 亮暗两张约 3500 个像素差 1–4 级（读屏幕做模糊的那几样） |
| 只加一条 `rendering_device/driver.windows="d3d12"`（和本项目一样） | 18 张逐像素相同 |

结论：宿主项目不需要设任何项目设置；本项目的窗口拉伸（`canvas_items`、`expand`）不影响舞台的成品图。差别只来自显卡驱动，README 里写了。

##### 回归

`--headless --import` 没有 error、warning。`captures/regress/s3c` 对 `base_fx`：61 张，逐像素相同 50，抖动内 11，不同 0，B 缺 0。截图输出里没有 error。

抖动内最大的还是 `film/f05375`（0.18% 的像素差 1–4 级）。11 张里 8 张在 `s3a_main` 对基线时也在抖。另外三张：`film/f04950`、`f05150` 各差 1 级、不到 0.01% 的像素，`shots/glass_test` 差 1 级、0.02%。`f04950` 和 `glass_test` 单独各重截三次：`f04950` 两次和基线逐像素相同、一次差 53 个像素；`glass_test` 三次都差 1 级，像素数每次不一样（586–826 个）。都是抖动。`f05150` 没单独重截。

回归截完以后还动过的只有展示场景的五个脚本（把几个字面量收成常量）和文档，实验室不引用它们，没有再截一套。

##### 库的缺口清单

展示场景是库第一次在实验室之外被用。下面的都没有改库，展示页里绕开了或者标出来了。标着「已补（S3d）」「已修」的后来处理了；现在还在的合成一张表，在「S3d 收尾」里。

| 现象 | 涉及的文件 | 建议 |
|---|---|---|
| **已修（主会话），绕法 S3d 去掉了。交互节奏会把最早那条轨道算成 NaN**。时间表最早的轨道不从 0 开始、而且开始时刻存成 32 位小数以后比原数大（0.2、0.3、0.4 都是）时，这条轨道的开始时刻是 NaN，它管的属性不动，或者节点直接不见。探针：一条 0.4 秒开始的 `ramp`，切交互节奏后属性一直是 NaN。原片节奏不走这段代码，实验室的画面不受影响 | `addons/vitrine/motion/choreography.gd` 的 `_build_warp`、`_warped`：时间段存在 `Vector2`（32 位）里，和 64 位的 `start_time()` 比大小，多出一个重复的折点，`inverse_lerp` 除以 0 | S4 之前要修。折点改用 64 位存（两个 `PackedFloat64Array`），或者 `_warped` 里遇到两个折点时刻相同就跳过。展示场景的绕法是每份时间表在 0 秒放一条不改任何东西的轨道（`VtDemoPage.mark_loop`） |
| **只有 `flicker`、`blink` 能标成环境性的轨道**。一直在动的东西（橙点绕圈、慢慢漂）用 `ramp`、`keys` 写，交互节奏就认为这段时间有东西在动，停顿不会被压到 0.3 秒。组合编排页的橙点就是这样，那段 1.4 秒的停顿按公式算留了 0.42 秒 | `choreography.gd` 的 `ramp`、`keys`、`set_at` | `ramp`、`keys` 加一个默认关的 `ambient` 参数 |
| **已补（S3d）。五个元件只有亮色的样子**：墨色写死，暗底上看不见 | `components/corner_marks.gd`（`COLOR_INK_CONSOLE`）、`tag_chip.gd`（小块、框、条）、`name_tag.gd`（方块、长线、四个字样）、`lead_callout.gd`（线、黑条、白角标、三个字样）、`console_column.gd`（全部） | 各加颜色属性（字样写死的再加字样属性），默认值是现在的常量，纯增加 |
| **已补（S3d）。另外三处写死了颜色，暗底上还看得见**：竖轨的线和指示块；浮动方块顶上的标签、描边、角上的点；网格十字星的白 | `side_rail.gd`、`float_tile.gd`、`grid_field.gd` | 同上，优先级低 |
| **已补（S3d）。`VtGlitchGroup` 的墨色、纸色只能直接设着色器参数**（`ink`、`paper`），默认是亮底深墨 | `components/glitch_group.gd`、`shaders/canvas_glitch.gdshader` | 加两个属性 |
| **前一半已补（S3d，`color_override`），字样不一一对应还在。`VtFlatText` 的颜色只能跟字样走，暗色字样和亮色字样不是一一对应的**。暗色那组是另一套字号（17、21、22、24、32、36、56、72、118），没有 28 号粗体控制台字的暗色版。展示场景亮暗两页的字样表所以不一样，标题类的字在暗色页大一号 | `tokens.gd`、`components/flat_text.gd` | 和「字样合并成一套字阶」一起定：给 `VtFlatText` 加一个颜色属性，或者每个亮色字样配一个暗色的 |
| **已补（S3d）。`VtFooterMark` 的 `prefix_style`、`mark_style`、`dash_color` 没有 setter**，画出来以后再改不会重画（读代码得出的，展示场景是进树前设的，没碰到） | `components/footer_mark.gd` | 补 setter，和同文件别的属性一样 |
| **`VtTagChip` 的字偏下**。字的基线是主体高度的 0.85 倍（常量），默认 26 高配 15 号字时，字上面空 11、下面空 4。展示场景的描边标签用的就是默认值，看得出来 | `components/tag_chip.gd` 的 `BASELINE_RATIO`、`OUTLINE_WIDTH` | 对一下原片 0:56 那个标签是不是就这样；不是的话把这两个常量改成属性 |
| **`VtConsoleColumn` 的位置是整屏的绝对位置**（S2 就记了）。展示场景只能把它放在原片的位置，暗色页的纸色底也只能照着它的默认值垫 | `components/console_column.gd` | 改成相对节点的位置，默认值减去一个原点 |
| **固定版面的位置库里没有**。字标块、三行基线、页脚、竖轨、字幕的位置只在 `lab/pv_layout.gd`，展示场景在 `demo_page.gd` 开头又写了一遍同样的数 | `components/wordmark.gd` 等 | 库里要不要一份「默认摆法」（比如 `VtWordmark` 带默认基线，或者一个现成的固定版面组件），主会话定 |
| **中文字体是繁体的，简体专有的字是空白**（这、开、关、读、选……）。库关掉了退回系统字体，所以不会用别的字体顶上。展示场景的两行字幕挑的是繁简同形的字 | `tokens.gd` 的 `FONT_CJK`、`allow_system_fallback = false` | 用户用简体。要么换成 Noto Sans SC，要么把它加进 `FONT_FALLBACKS` |
| **已补（表在「S3c（材质页）」，S3d 整理进 `addons/vitrine/README.md`）。材质配方的前提没有成文**。`frosted_resin` 直接挂在方块上是带网点的深灰：它要视口开 TAA、要背光，渐变参数（`gradient_bottom = 2.533` 这类）是按档案盒的局部高度写的。舞台没有开 TAA 的入口，实验室是每个镜头用 `viewport_overrides` 开的 | `materials/*.tres`、`stage/stage.gd` | 材质页要逐个配方查前提（TAA、灯、局部坐标的参数、渲染层），做完出一张表。舞台要不要默认开 TAA，或者留一个入口，到时定 |
| **`VtScreenGlitch` 的 `band`、切条的行都按整屏算**。只铺在一小块上时（展示场景的三个窗口）切条、分离、拖影、反相能用，`band` 不能用 | `components/screen_glitch.gd`、`shaders/screen_glitch.gdshader` | 现状够用，记一笔 |
| **两种显卡驱动的图不完全一样**（见「换项目测试」） | 读屏幕的三个着色器 | 不用处理，README 里写了 |

##### 没验证到的

- 没开编辑器：没按 F6 跑过，没看检查器，没在插件列表里点过启用（只用命令行带着启用的配置启动过编辑器，没有报错）。
- 没用真键盘按过，按键是探针发的事件。
- 动起来的样子没看过，只看了定格图（原语页 1.0 秒、2.2 秒，组合编排 1.2、1.5、1.6、4.6 秒几个时刻）。循环接头处顺不顺、交互节奏看着舒不舒服，要人看。
- 窗口不是 16:9、窗口很小时的显示没看（成品图和窗口无关，这个验了）。
- 别的渲染器、别的机器和显卡没试。
- 3D 在空项目里只验了一个没挂材质的方块。

##### 留给主会话定的

1. （已修，主会话；S3d 用探针验过。）**`choreography.gd` 的 NaN 要不要现在修。** 它是改现有行为，这一步没动。S4 要用交互节奏播主任卡，那份时间表最早的轨道一定不从 0 开始，很可能撞上。
2. **动效分成了 `motion`、`sequence` 两页**，和说明里「动效页里再放一段组合编排」不一样。要合回一页的话，原语那页得缩成两行。
3. （已办，S3d：补了颜色属性，纸色底拿掉了。）**暗色页里的纸色底**：这是「如实标出没有暗色样子」的做法。看着突兀的话，另一个办法是先给那五个元件补颜色属性（缺口清单第三条）。
4. **`lab/lab.gd` 截图时也听按键**。回归截图那 7 分钟里窗口会一个个弹出来抢焦点，用户正好按到数字键就会切镜头。S3a 记的「同一份代码截出两种结果来回跳」有没有这个原因，没查。
5. **展示场景的文案是英文大写的占位词**（类名、方法名本来就是英文）。两行字幕是繁简同形的中文。要不要中文说明，等字体的事定了再说。
6. **字样表只列了十二个字样**（亮暗各六个），不是全部 58 个。要完整的字样目录可以再加一页。

#### S3c（材质页）

待主会话验收。

##### 分了哪几页

材质做成六页，接在动效两页后面。展示场景现在一共十二页；数字键 1–9 跳前九页，0 跳第十页，再往后用 ← →。

| 数字键 | 页名 | 内容 | 管线 |
|---|---|---|---|
| 7 | `resin` | 磨砂树脂：成排的薄板（`frosted_resin`）、板角小方块（`frosted_resin_corner`）、缝里的暖光条（`amber_light_strip`）、近处的雾（`post/focus_haze.gdshader`） | 调色管线，TAA，景深 |
| 8 | `cards` | 透光树脂卡片：`VtCardRibbon` + `resin_plate`（板角小珠是 `resin_bead` 着色器）、`VtCardChain` + `card_resin`、`VtScreenPlate` | `tone_bypass` |
| 9 | `glass` | 厚玻璃面板：`VtGlassStack`（`glass_slab`、`frost_film`、两张 `VtPrintSheet`）、`glass_bead` 分子、`VtLabelStrip`、`VtGlassPane` + `glass_pane` | 调色管线 |
| 0 | `cover` | 磨砂↔清晰盖板：`VtRevealCover` + `reveal_cover`，盖板前的 `ink` 墨线和标签条，`panel_board` 底座。一轮 5.8 秒 | 调色管线，TAA |
| ←→ | `objects` | 特殊物体：`glass_bead_clear`、`vein_shell`、`shard_crystal`；`liquid_matte` 只有一条标注 | 调色管线 |
| ←→ | `wire` | X 光壳和线框：`xray_shell`、`solid_orange`、`solid_white`、`grid_floor`，`VtRevolveMesh`、`VtRibbonMesh`、`VtStrokeBandMesh`。暗色换成 `xray_shell_dark`、`solid_orange_dark`、`grid_floor_dark` | `tone_bypass` |

- 分页的头一条依据是管线：一半配方算的是场景值（走调色管线），一半直接给显示值（要 `tone_bypass`、不要雾和泛光）。一个 3D 视口只能走一条，所以树脂分成了两页（`resin` 是场景值，`cards` 是显示值）。
- 22 个通用配方出现了 21 个，`liquid_matte` 没摆（见缺口）。3D 的 7 个组件和 4 个程序化网格全部出现。
- **暗色**：只有 `wire` 有暗色的样子，`D` 切过去换成暗色那一组（黑底、线框、白线、橙色）。别的五页暗色时只放一张 `LIGHT ONLY` 的说明。原片的暗色段里没有玻璃和树脂，没有把它们硬摆进黑底。
- 标注是配方名（或类名）加一两行小字，小字写的是这个配方要的前提。
- 六页共用的底是 `demo/pages/materials_page.gd`（`VtDemoMaterialPage`，原来的占位页改的）：建环境副本、摆相机和灯、取配方副本、放标注；页面改过的视口属性和次表面尺度，离开这一页时由它复原。

##### 每个配方摆在什么条件下才对

「实测」是这一步去掉这个前提截图看过的，「推断」是读着色器和实验室的用法得出的。

| 配方 | 几何体 | 光 | 视口、环境、后期 | 要注意的 |
|---|---|---|---|---|
| `frosted_resin` | 成排竖立的薄圆角盒（展示页 5 × 3.33 × 0.25，间距 0.62，576 块）。用 MultiMesh 时开自定义数据、全填 0 | 后上方一块大面光（40 × 12，能量 2.5），加一盏同方向、压得很低（仰角 20°）、开阴影的平行光。视线迎着这盏光看，板才透亮 | 视口开 TAA；次表面尺度 0.35 / 0.05；影棚环境带雾；调色管线 | 渐变和缝隙遮蔽的三个高度（`gradient_bottom`、`gradient_top`、`gap_top`）是按「板底在局部 y = 0」写的。`VtRoundedBoxMesh` 原点在中心，要用副本各减半个板高。不减（实测）：整块发暗发脏。不开 TAA（实测）：满屏网点。单独一块、不成排时缝隙遮蔽和渐变都不对（推断：试过抽出一块，是一块深棕色，没留在页里） |
| `frosted_resin_corner` | 板角上的小圆角盒 | 同上 | 同上 | 上下同色、没有缝隙遮蔽，直接用 |
| `amber_light_strip` | 薄的条，藏在两块板的缝里，顶边比板顶低一点 | 自己发光（能量 14） | 环境的泛光开着（默认阈值 2.6） | 隔着树脂读成暖光，露出来的一线过曝成亮线。这是 P0 的做法；`DESIGN.md` 写的原片是整块盒子亮，不是灯条 |
| `card_resin` | `VtCardChain`（自己建卡片） | 一盏只照卡片的平行光，从背后偏右偏上来（相机坐标里光往 (−0.75, −0.17, 0.64) 走），能量 0.8。卡片单独一个渲染层，别的灯不照它 | `tone_bypass` 时直接用（展示页）；走调色管线时开 `VtCardChain.scene_referred`（实验室五科在用，展示页没验） | 不读环境光，自带一个 `ambient_light`。`build` 要在进树以后调（它读父节点的缩放）。不写深度，放进开景深的镜头会按背后的深度被糊掉（推断，所以没和阵列放一页） |
| `resin_plate` | `VtCardRibbon`（一圈薄板，每帧按到相机的距离排序） | 一盏平行光从被摄物背后朝镜头来（能量 0.2），环境光用纯色 (1, 0.965, 0.93) × 0.33 | `tone_bypass`；环境关雾、关泛光、反射源用背景色 | 不开 `tone_bypass`（实测）：整页发灰发暗。没有走调色管线的开关。`VtCardRibbon.build` 会往传进来的材质里写参数，要传副本 |
| `glass_slab` | `VtRoundedBoxMesh`，`slab_size` 要和网格一致（`VtGlassStack` 不替你设，默认都是 14.8 × 10 × 0.2） | 三盏：贴着后板左上角的小面光（板的明暗）、只照玻璃那一层的长条面光（倒角上的长高光，能量 90）、弱的正面补光 | 调色管线；泛光阈值提到 12（白板的场景值有 4–9） | 背后必须是不透明的板（屏幕纹理里只有不透明的东西）。配方的 `haze_spread` 是按后板离玻璃 0.8 写的，`VtGlassStack` 默认后板在 2.6：展示页照实验室五科改成 0.008、颜色收到近中性。用配方原样截过一张，缩到 1280 宽看差别不大，没有放大比 |
| `frost_film` | 一张贴在玻璃板前面的片（`VtGlassStack` 建） | 不靠灯：`backlit` 是它自己的亮度 | 调色管线 | 密度沿 UV.x 从左往右退；排在玻璃板后面画（`render_priority` 1） |
| `glass_pane` | `VtGlassPane` | 环境和灯给一点乳白 | 调色管线 | 八成是片自己的乳浊色，背后是什么关系不大。印的图外部给（展示页拿一张 2D 视口当图） |
| `panel_board` | 任意不透明的板（展示页是盖板的底座） | 普通受灯 | 无 | 普通的 `StandardMaterial3D`，没有前提。`VtGlassStack` 的后板不用它，用的是 `VtPrintSheet` 的受光板 |
| `glass_bead` | 球和圆柱。每个部件要设实例参数 `lens_radius` | 影棚环境的反射，加面光给高光 | 调色管线；身后要有不透明的东西（它读屏幕） | 白板前面读成奶白的球，不够透（实验室的 `panel` 镜头也是这样） |
| `glass_bead_clear` | 同上，再加实例参数 `liquid_kind`（0 球、1 管）、`liquid_seed`、`tube_ends`、`bubble_a/b` | 透射查配方里自带的一套影棚，不读身后 | 调色管线；泛光关掉（实测：开着时珠子外面一圈光晕） | 白底前读成奶白的珍珠，壳和液面分不太出来 |
| `vein_shell` | 同一个球画三遍：后半壳（`back_side`）、前半壳、压扁放在下面的倒影（`echo`），`render_priority` 依次加 | 不靠灯 | 调色管线；身后要亮（预乘混合，轮廓那一圈读屏幕） | `spin_deg` 让刻度转。直接用 |
| `shard_crystal` | 逐面法线的碎片网格，带顶点色（r 反照率倍数、g 粗糙度、b 内芯、a 随机数）和重心坐标的 UV。库里没有生成它的网格类，展示页搭了一个简化的（35 根尖棱柱） | 一块主面光，加影棚环境的柔光箱（切面的亮暗靠它们） | 调色管线 | 默认把深度压扁到面板和悬浮印刷之间的缝里（`squash_*`，`plate_origin`、`plate_normal` 要每帧写）。单独摆时设 `squash_scale = 1`；配方原样也截过，单独一个物体时看不出差别。`core_position`、`chip_fade_y` 是按高约 7 的物体写的局部坐标 |
| `liquid_matte` | 没摆 | | | 要一组记透过率、高光、厚度的贴图（`key_a`、`key_b`），库里不带 |
| `ink` | 贴在玻璃前面的薄片 | 普通受灯 | 无 | 透明通道、排在玻璃后面画，不进屏幕纹理，所以磨砂糊不到它 |
| `xray_shell` | `VtRevolveMesh`（顶点色 r 是这一圈的权重）、`VtRibbonMesh` | 没有灯 | `tone_bypass`；关雾、关泛光；背景要亮（乘法混合） | 直接用 |
| `xray_shell_dark` | 同上 | 没有灯。`light_direction` 是假定的光，按 Z 朝上的世界写的 | `tone_bypass`；黑底（相加混合） | 展示页所以用 Z 朝上的世界、相机从 −Y 一侧看。Y 朝上的场景要改 `light_direction` |
| `solid_orange`、`solid_orange_dark`、`solid_white` | 任意 | 没有灯。`light_direction` 同上 | `tone_bypass` | 直接用 |
| `grid_floor`、`grid_floor_dark` | 朝 Z 的平面（着色器按局部 xy 画格子） | 没有灯 | `tone_bypass` | `background_color` 要和环境底色一致。暗色那份的 `far_fade`（13–22）是按相机离得近写的。亮色页用副本设了 `reveal_radius`，只铺环脚下那一片 |
| `reveal_cover`（新加） | `VtRevealCover`（新加） | 灯只管倒角上的高光 | 视口开 TAA；泛光阈值提到 12 | 盒子里的东西要是不透明材质。泛光阈值不提（实测）：整块盖板泛光，贴在前面的标签和墨线被洗白。不开 TAA 截过一张，缩到 1280 宽看不出差别，没有放大比 |

##### 盖板的结论

能做，做了。不改着色器，加了一份通用配方和一个组件：

- `addons/vitrine/materials/reveal_cover.tres`：着色器还是 `glass_cover.gdshader`。和档案盒那份比，去掉了跟模型走的数：顶带的亮度差（`band_gain_*` 设成 1）、接缝（`edge_back_gain` 设成 1）、刻线（`line_strength` 设成 0）、深槽的位置；清晰态收到更透（透射 0.93、散射 0.05）。磨砂的透射、散射、模糊半径照抄。
- `addons/vitrine/components/reveal_cover.gd`（`VtRevealCover`）：圆角盒加这份配方，`clarity` 从 0 到 1 揭开。它做两件配方自己做不了的事：
  - **补顶点色**。着色器把顶点色当面标记读（r 刻线、g 深槽、b 左右端面）。`VtRoundedBoxMesh` 没有顶点色，读到的是白，等于整块被标成刻线、深槽和端面。把配方直接挂上去（实测）是一块什么都透不出来的白板。组件从圆角盒取出顶点数组，补上顶点色：大面全黑，左右端面按法线标上 b。
  - **按盒高设揭开的范围**（`reveal_bottom`、`reveal_top` 是网格局部 y）。
- 着色器里按档案盒写死的常量（盒高 2000 PC、厚度中线 75）只在顶带、接缝、深槽的缺口里用到，上面几项关掉以后不起作用。
- 没有放进库的：盒里的东西跟着揭开的做法（档案盒的卷盘用 `film_transmit`，磨砂时再压淡一档）。`film_transmit` 把顶点色的 RGB 当透射比，`VtRevolveMesh` 的顶点色只有 R，配出来是红的。展示页盒里的环用的是普通的受灯材质，只靠盖板去糊它。

盖板页一轮（原片节奏）：0–1.2 秒磨砂，1.2–2.5 秒自上而下揭开，停到 4.6 秒，0.6 秒盖回去，5.8 秒重来。

##### 文件

| 文件 | 内容 |
|---|---|
| `addons/vitrine/components/reveal_cover.gd` | 新增，`VtRevealCover` |
| `addons/vitrine/materials/reveal_cover.tres` | 新增。`lab/materials/` 里没有同名的 |
| `addons/vitrine/demo/pages/materials_page.gd` | 占位页改成六页共用的底（`VtDemoMaterialPage`） |
| `addons/vitrine/demo/pages/` 下 `resin_page.gd`、`cards_page.gd`、`glass_page.gd`、`cover_page.gd`、`objects_page.gd`、`wire_page.gd` | 新增 |
| `addons/vitrine/demo/gallery.gd` | `PAGES` 里 `materials` 一行换成六行；数字键 0 跳第十页；按键说明那行跟着改 |
| 文档 | `addons/vitrine/README.md`（要求、看展示场景、舞台怎么用里讲配方前提的那条、要自己给图的地方加两行、已知的缺口最后一条换成三条）、`addons/vitrine/demo/README.md`（按键、页表、3D 页要注意的）、`docs/DESIGN.md` 元件表加 `VtRevealCover`、`docs/PV-MAP.md` 盖板那行、本文件 |

库里原有的配方、着色器、组件一个字没动。展示页和新加的两个文件里没有 `res://lab`、`assets/local`、`reference` 的引用，没有品牌字样（搜过）。

##### 怎么跑

```
"$GODOT" --fixed-fps 60 --path "$ROOT" res://addons/vitrine/demo/gallery.tscn -- --page=resin --dark=0 --time=0 --capture=<绝对路径.png> --frames=60
"$GODOT" --fixed-fps 60 --path "$ROOT" res://addons/vitrine/demo/gallery.tscn -- --page=cover --tempo=0 --time=1.85 --capture=<绝对路径.png> --frames=40
```

开 TAA 的两页（`resin`、`cover`）帧数给到 40 以上，画面才稳。成品图在 `captures/demo/`：

| 文件 | 内容 |
|---|---|
| `materials_resin_light.png`、`materials_cards_light.png`、`materials_glass_light.png`、`materials_objects_light.png`、`materials_wire_light.png` | 五页亮色 |
| `materials_cover_1_frosted_t0.6.png`、`materials_cover_2_revealing_t1.85.png`、`materials_cover_3_clear_t3.5.png` | 盖板页的三个时刻：磨砂、揭到一半、清晰（原片节奏） |
| `materials_wire_dark.png` | 暗色那一组 |
| `materials_glass_dark_note.png` | 没有暗色样子的页切到暗色时的说明（五页都是这个样子） |
| `overview_materials.jpg` | 上面九张成品图的总览 |

原来的 `materials_light.png`、`materials_dark.png` 是占位页的图，没删，已经过时。前六页的 18 张成品图和 `overview.jpg` 没有重截：图上的页脚还是「/ 07」、按键说明还是「1–7」，现在跑出来是「/ 12」和「1–9, 0」，别的没变。（S3d 全部重截了，占位页的两张删了。）

##### 验过的

- `--headless --import` 没有 error、warning；`VtRevealCover`、`VtDemoMaterialPage` 进了类名表。
- **截两次**（都带 `--fixed-fps 60`，同一条命令，先后比过四轮）：10 张里 `resin`、`wire` 亮暗、`cover` 后两张、暗色说明这 6 张每次都逐像素相同；`cover` 磨砂那张四次截图里有一次和另外三次差 2 个像素。`cards`、`glass`、`objects` 三张每次都有 1 个到四百来个像素差 1 级（不到 0.03%，平均差 0.0002），差的地方都在卡片带、玻璃珠、薄壳的倒影上。帧数从 20 加到 120 也一样，来源没查到。没有做到「截两次一样」；按「回归办法」的标准是抖动内，实验室里无限环那几段本来就在抖动名单上。
- **换页复原**（探针，没留在项目里）：按 `resin → layout → cards → info → cover → glass → wire → objects → layout` 换页，再把 `resin` 切暗、切回亮。每一步读舞台：`use_taa` 只在 `resin`、`cover` 是开的，离开就回到关；`tone_bypass`、颗粒、色散离开以后都回到没设过的状态；3D 视口里只剩当前这一页的内容，平面页和暗色说明页是 0 个。
- **按键**（探针发的按键事件）：7 到 `resin`，0 到第十页 `cover`，9 到 `glass`，← 从第一页绕到第十二页 `wire`，`D` 来回切。
- **帧率**（本机，1080p 舞台，关垂直同步）：`resin` 约 183，`glass` 约 380，`objects` 约 395，`cover` 约 630，`cards` 约 690，`wire` 亮暗都约 1600。
- 每页的图都读进来看过，对着金帧和 `DESIGN.md` 挑过：底色、光的方向、厚度、标注有没有压到东西。去掉前提的对照图（上表的「实测」）七张。

##### 换项目测试

空项目（`…\scratchpad\s3c\host\`）里旧的 `addons/vitrine` 删掉，现在的直接拷进去，`--headless --import` 没有 error、warning。两边都带 `--rendering-driver d3d12`，同一组 10 张图：

| | 和本项目的比 |
|---|---|
| `resin`、`cover` 后两张、`wire` 亮暗、暗色说明 | 6 张逐像素相同 |
| `cards` | 448 个像素差 1 级（0.022%） |
| `objects` | 38 个像素差 1 级 |
| `glass` | 5 个像素差 1 级 |
| `cover` 磨砂那张 | 2 个像素差 1 级（差在本项目那一张上：它和本项目里另外两次截的也差这 2 个像素） |

差的四张和本项目里自己截两次的差是同一种（同样的位置、同样的量）。Vulkan 下的材质页没有截。

##### 回归

`--headless --import` 没有 error、warning。全部做完以后截 `captures/regress/s3c_mat`，对 `base_fx`：61 张，逐像素相同 52，抖动内 9，不同 0，B 缺 0，B 多 0。截图过程没有打印 error。这一套同时回归了主会话开工前改的两处（`choreography.gd` 的折点、`lab.gd` 截图时不听按键）。

抖动内的 9 张：`film/f05375`、`f05625`（最大，0.15–0.16% 的像素差 1–4 级）、`f01000`、`f05150`、`f02150`、`f02450`、`f02700`、`f05050`、`shots/department_act`（后七张都是几个到几十个像素差 1–2 级）。

`f02700`、`f05050` 在 `base_fx`、`s3a_main`、`s3c` 三套之间互相逐像素相同，只有这一套不一样，看着像固定差别。各自单独重截：`f02700` 五次里两次和基线逐像素相同，另外三次差在别的位置（10–22 个像素差 1 级）；`f05050` 三次里两次和基线相同。是抖动。`f02150`、`f02450`、`department_act` 在 `s3a_main` 对基线时也在抖。

回归截完以后还动过的：`resin_page.gd` 里阵列每排的块数（56 改成 72）、文档。实验室不引用它们，没有再截一套。

##### 库的缺口清单

都没有改库里原有的东西；展示页里绕开了，或者标出来了。这一张的条目 S3d 都没有动库，全部还在，合进了「S3d 收尾」的总表。

| 现象 | 涉及的文件 | 建议 |
|---|---|---|
| **配方分两种管线，不能放在同一个 3D 视口里**：场景值的走调色管线，显示值的要 `tone_bypass` 而且不能有雾和泛光。显示值这一组里只有 `card_resin` 有换算成场景值的开关 | `shaders/resin_plate.gdshader`、`xray_shell*.gdshader`、`display_solid.gdshader`、`grid_floor.gdshader` | 都加一个默认关的 `scene_referred`（`vt_display_decode` 已经有换算）。乘法、相加混合的壳能不能这样换算要先想清楚 |
| **舞台没有按内容切设置的入口**：TAA、次表面尺度、泛光阈值、`tone_bypass` 都得使用方自己设、自己复原。实验室靠 `LabShot` 的三个覆盖字典，展示场景靠 `VtDemoMaterialPage` | `stage/stage.gd` | 舞台加一个「这份内容要的设置」的入口（设上、换内容时复原），实验室和展示场景都用它 |
| **泛光是好几个配方的隐含前提**：磨砂盖板、面板的白板比背景亮好几倍，阈值不提就整块泛光；`glass_bead_clear` 开着泛光一圈光晕 | `env/studio_environment.tres` | 写进配方前提（上表）。或者共用环境的阈值默认就高一些，只有导光条那类镜头往下调 |
| **`frosted_resin` 的三个高度按「板底在 0」写** | `materials/frosted_resin.tres`、`frosted_resin_corner.tres` | 给它一个像 `VtGlassPane` 那样的组件（按板高设参数），或者 `VtRoundedBoxMesh` 加一个默认关的「原点放在底面」 |
| **`glass_cover` 着色器读顶点色，`VtRoundedBoxMesh` 没有** | `mesh/rounded_box_mesh.gd` | 现在由 `VtRevealCover` 补。别的读顶点色的着色器再碰到，就给 `VtRoundedBoxMesh` 加一个默认关的顶点色属性 |
| **`VtGlassStack` 不把板的尺寸写进玻璃板配方**（`slab_size`），后板的距离改了也不调 `haze_spread` | `components/glass_stack.gd` | `_ready` 里用配方的副本，把 `slab_size` 设成 `slab_size` 属性的值（`VtGlassPane` 就是这么做的） |
| **`shard_crystal` 要的网格库里没有生成器**，深度默认是压扁的 | `shaders/shard_crystal.gdshader` | 3D 主体这一轮不进库（用户定的）。到时把碎片网格的生成和压扁参数一起搬 |
| **`liquid_matte` 离开原片抠的贴图画不出东西** | `materials/liquid_matte.tres` | 留着。要展示就得有一组不来自原片的贴图（比如离线流体渲出来的） |
| **`film_transmit` 把顶点色 RGB 当透射比，`VtRevolveMesh` 只写 R** | `shaders/film_transmit.gdshader`、`mesh/revolve_mesh.gd` | 两个都在库里却配不上。要用就给 `film_transmit` 配一份通用配方时一起定顶点色的约定 |
| **有着色器、没有配方的**：`resin_bead`、`focus_haze`、`film_transmit`、`film_xray`、`flat_gap`、`shadow_catcher`、`shadow_proxy`、`shard_glint`、`shard_shadow`、`shard_veil_mul`、`cutout_halftone` | `shaders/`、`post/` | 展示页用到了前两个，自己建的材质。逐个定：配一份通用配方，或者标成某个主体专用 |
| **`VtCardRibbon.build` 往传进来的材质里写参数**（`plate_half`、`stack_pitch`），传配方原件会改到内存里共用的那份 | `components/card_ribbon.gd` | 像 `VtCardChain` 那样先 `duplicate()` |
| **`VtCardChain` 的坐标是舞台像素**，放进透视场景要自己算缩放、挂到相机下面（展示页照实验室五科的做法做的） | `components/card_chain.gd` | README 里给一段现成的写法，或者组件带一个「贴到这台相机前面多远」的方法 |
| **假定的光方向、淡出距离按原来那一幕写**：`xray_shell_dark`、`solid_*` 的 `light_direction` 按 Z 朝上；`grid_floor_dark` 的 `far_fade` 13–22 | `materials/` 里这几份 | 配方里留中性的值，跟幕走的数挪到使用方（S2 对网格地面的原点就是这么处理的） |
| **`amber_light_strip` 的用法和设计规范对不上**：它是灯条，`DESIGN.md` 写原片的选中高亮不是灯条。没人引用它 | `materials/amber_light_strip.tres` | 去留主会话定。展示页照灯条的用法摆了 |
| **玻璃珠在白底上不够透**：`glass_bead` 是奶白的球，`glass_bead_clear` 是奶白的珍珠 | `materials/glass_bead*.tres` | 质感上的差距，不是摆法能解决的。原片里珠子后面是灰一档的面板，有东西可折 |
| **展示场景数字键只够十页** | `demo/gallery.gd` | 页再多就该加一个页码目录，或者按家族分组 |

##### 没验证到的

- 没开编辑器；没用真键盘；没换别的机器、别的渲染器；Vulkan 下的材质页没截。
- 动起来的样子没看，只看了定格：带子的滚动、卡片换姿势（3 秒一次）、线框页相机绕圈、薄壳和碎晶转、玻璃片的印刷揭开、盖板一轮。开 TAA 的两页动起来有没有拖影没看（`resin` 是静的，`cover` 只有揭开的前沿在动）。
- `glass_slab` 配方原样、盖板不开 TAA 这两张对照图只缩到 1280 宽看过。
- `card_resin` 走调色管线（`scene_referred`）在展示页里没用到。
- 交互节奏下盖板页的样子没看（成品图是原片节奏截的）。

##### 留给主会话定的

1. **分成六页、一共十二页**，后两页数字键够不着。要压页数的话，`objects` 可以并进 `glass`（都走调色管线），代价是面板那页变挤。
2. **五页材质在暗色时只有一张说明**。另一个做法是这五页不理 `D`、一直是亮的。
3. **加了一个组件 `VtRevealCover` 和一份配方**。说明里只说加配方；光有配方挂不到圆角盒上（顶点色），所以多了组件。不想要组件的话，这份配方得写明「网格要自己带全黑的顶点色」。
4. （已办，S3d：整理成 README 的「材质配方的前提」一节。）**上面那张前提表要不要现在就进 `addons/vitrine/README.md`**。README 里现在只有一段话指到材质各页。
5. （已办，S3d：探针验过修复，两处都去掉了。）**`addons/vitrine/README.md`「已知的缺口」里交互节奏算错那一条、`demo_page.gd` 里 `mark_loop` 的注释**还写着 NaN 没修。`choreography.gd` 里折点已经是 64 位的了；这一步没验那个修复，两处没动。
6. **盖板页盒子里摆的是两个环加一排短条**。它们是 `VtRevolveMesh` 转出来的通用几何，但样子接近原片档案盒的卷盘。嫌像的话换成别的形状。

#### S3d 收尾

待主会话验收。展示场景做完以后的一轮收尾：缺口清单里「只需要纯增加就能补」的补上，去掉交互节奏 NaN 的绕法，配方的前提表进 README，成品图全部重截。组件现有的行为、默认值、默认颜色都没有改。

##### 做了什么

- **十个组件补了颜色属性**（下表），默认值就是原来写死的值，都带 setter，运行中改了会重画。`VtFooterMark` 原有的三个属性补了 setter。
- **展示场景的暗色页换成真的暗色样子**：纸色底、`LIGHT ONLY` 标注全部拿掉（`VtDemoPage.card()`、`label()` 的 `light_only` 参数一起删了），组合编排页暗色版的角标框放回去了。材质五页切暗只放说明的做法没动。
- **去掉 NaN 的绕法**：先用探针确认主会话的修复有效，再把 `mark_loop` 里 0 秒那条空轨道和相关注释去掉；README「已知的缺口」里那条换成了现状。
- **配方的前提表进了 `addons/vitrine/README.md`**（「材质配方的前提」一节），两条管线不能同屏单独讲了一段。README 里别的过时的话也改了：暗色怎么换（一张「元件 → 管颜色的属性」的表）、已知的缺口。
- **成品图全部重截**，两张总览重拼。

##### 新属性

| 组件 | 新属性 | 默认值 |
|---|---|---|
| `VtFlatText` | `color_override` | `COLOR_FROM_STYLE`（没设，颜色跟字样走） |
| `VtCornerMarks` | `color` | `COLOR_INK_CONSOLE` |
| `VtTagChip` | `color`（小块、描边框或实心条） | `COLOR_INK_CONSOLE` |
| | `text_color_override` | `COLOR_FROM_STYLE` |
| `VtNameTag` | `box_color`、`rule_color` | `COLOR_INK_DEEP` |
| | `caption_color_override`、`role_color_override`、`person_color_override`、`degree_color_override`（学位行两段共用） | `COLOR_FROM_STYLE` |
| `VtLeadCallout` | `line_color` | `COLOR_CALLOUT_LINE` |
| | `dot_color`、`chip_color` | `COLOR_INK_DEEP` |
| | `bracket_color` | `COLOR_CALLOUT_BRACKET` |
| | `chip_text_color_override`、`title_color_override`、`body_color_override` | `COLOR_FROM_STYLE` |
| `VtConsoleColumn` | `ink_color`（短线、黑条、长线、小点） | `COLOR_INK_DEEP` |
| | `tag_color`（两个小标签的小块和条） | `COLOR_INK_CONSOLE` |
| | `tag_text_color_override` | `COLOR_FROM_STYLE` |
| `VtSideRail` | `line_color` | `COLOR_RAIL` |
| | `indicator_color` | `COLOR_ACCENT` |
| `VtFloatTile` | `border_color` | `COLOR_TILE_BORDER` |
| | `tab_color` | `COLOR_TAB_FILL` |
| | `tab_text_color_override` | `COLOR_FROM_STYLE` |
| | `dot_color` | `COLOR_CARD_DOT` |
| `VtGridField` | `cross_color` | `VtGridField.CROSS_COLOR`（白，0.75） |
| `VtGlitchGroup` | `ink` | `Color(0.02, 0.03, 0.02)`，着色器里的默认值 |
| | `paper` | 0.93，着色器里的默认值 |
| `VtFooterMark` | `prefix_style`、`mark_style`、`dash_color` 补 setter | 没变 |
| `VtTokens` | 常量 `COLOR_FROM_STYLE`、方法 `text_color_or(字样, 覆盖色)` | 全透明 |

- 一共 29 个新属性，加 3 个补 setter 的。
- **字的颜色覆盖怎么定的**：字的颜色原来只能跟字样走（字样在 `tokens.gd` 里带着颜色）。新属性名字都以 `_color_override` 结尾，默认值是 `VtTokens.COLOR_FROM_STYLE`（全透明），表示没设、照旧跟字样走；设成不透明的颜色才起作用。取色统一走 `VtTokens.text_color_or()`。这样不用再加一个「开不开覆盖」的开关，`tokens.gd` 里的字样也还是默认颜色的唯一来源。库里已经有同样的约定：`VtFloatTile.under_color`、`VtHatchBlock.background` 也是「透明就不画」。
- **`VtConsoleColumn` 为什么是两个颜色**：它自己画的线和条是深墨（`COLOR_INK_DEEP`），两个小标签是 `VtTagChip`，用的是控制台墨（`COLOR_INK_CONSOLE`），原来就是两种。合成一个属性就保不住默认值，所以分成 `ink_color` 和 `tag_color`。这三个属性改了，已经建好的小标签跟着变。
- **`VtNameTag` 的方块和长线分成两个属性**：亮色时两个都是深墨。暗色时长线要白，方块如果也跟着白就是一大块白，所以分开（展示页的暗色方块用的是 `COLOR_DARK_TILE`）。
- **`VtGlitchGroup` 的属性名和着色器参数同名**（`ink`、`paper`），`paper` 还是一个亮度，不是颜色。属性不设时不往材质里写参数，用的还是着色器的默认值。

##### 暗色页现在的样子

照原片暗色幕的配色：黑底、白字、白的细线和小方块、一点橙色。都是用上面的属性设出来的，写法在各页脚本 `if dark:` 的那几段。

| 页 | 暗色怎么摆的 |
|---|---|
| 每页都有的那一套 | 竖轨线是压淡的白（`COLOR_DARK_DIM`，不透明度 0.4），指示块换成橙色。原片的暗色幕里没有竖轨、也没有黄绿，这是展示场景自己定的 |
| `layout` | 左栏的线、条、点和两个小标签换白，小标签里的字换成底色。角标框换白，框里那行字是亮色的字样（`STYLE_CONSOLE_WIDE`）加 `color_override` 换白 |
| `info` | 描边标签的框和字换白；实心标签的条换白、字换底色。名牌：方块 `COLOR_DARK_TILE`（只比底亮一点），长线和大名字白，身份和学位暗一档。引线标注：线暗一档、圆点白，角标是只比底亮一点的灰，小条白底深字，标题白、副文字暗一档。小圆环换白 |
| `graphics` | 网格的十字星暗一档。深色卡：白描边，顶上的标签压暗、字暗一档，角上的点换橙 |
| `fx` | `VtGlitchGroup` 改用 `ink`、`paper` 属性。和原来直接设着色器参数的图比，除了竖轨没有一个像素不同 |
| `motion` | `flicker` 那一格的角标框换白，纸色底拿掉 |
| `sequence` | 角标框放回去了（白） |

##### 交互节奏的时长变了

0 秒那条空轨道除了绕开 NaN，还顺带起了另一个作用：有了它，「第一条轨道之前的等待」被当成停顿，压到了 0.3 秒以内。去掉以后这段等待不压缩（`VtChoreography.start_time()` 的约定是第一条轨道的开始时刻两种节奏相同）。

| 页 | 原片节奏一轮 | 交互节奏一轮（原来） | 交互节奏一轮（现在） |
|---|---|---|---|
| `motion` | 3.40 秒 | 1.02 秒 | 1.72 秒 |
| `sequence` | 7.00 秒 | 2.20 秒 | 2.34 秒 |
| `cover` | 5.80 秒 | 1.35 秒 | 2.25 秒 |

`motion` 最长的一格是 `blink`（第一条轨道在 1.0 秒开始）；`cover` 开头 1.2 秒的磨砂停顿现在原样留着。页上显示的时长是算出来的，自己跟着变了。这个结果要不要，见「留给主会话定的」第 1 条。

##### 验过的

- **NaN 的修复**（探针，没留在项目里）：最早的轨道从 0.1、0.2、0.3、0.4、0.7、1.3 秒开始，带不带结尾标记各一遍，切交互节奏后每条轨道的开始时刻、时长、六个时刻读到的属性都是有限的数，共 0 处不是。原语页十六格去掉绕法以后也查了一遍，0 处。
- **新属性运行中改了会生效**（探针）：每个组件单独放进一张离屏视口，属性改一次截一帧、改回去再截一帧，读像素比。32 个属性查了 34 项（`VtTagChip` 描边和实心各查一遍），全部是「改了画面变、改回去和原来逐像素相同」。`VtConsoleColumn` 的三个属性里有两个是改子节点的，也在这里面。
- **默认值没变**，两条：
  - 回归（见下）。
  - 展示场景的亮色页：用改动前的库（开工前备份的那份）在空项目里截同样的 26 张，和现在的比。亮色四页平面元件、动效两页的原片节奏、`resin`、`wire` 亮色、盖板后两张，共 10 张逐像素相同。`cards`、`glass`、`objects`、盖板第一张差 2–350 个像素、1 级，是这几页自己的抖动（同一份代码截两次也这样）。别的 12 张是这次有意改的：10 张暗色的，2 张亮色交互节奏的。
- **截两次**（本项目，同一条命令）：26 张里 22 张逐像素相同；`cards` 404 个像素、`objects` 18 个、盖板第一张 6 个、`glass` 4 个差 1 级，和 S3c 记的是同一种。
- 每页暗色的图都缩到 1280 宽看过，左栏、标签、引线标注、名牌原尺寸裁出来看过：字都看得清，线宽和亮色页一样。这次新换颜色的元件里，橙色只有竖轨指示块和深色卡角上的一个点；页上别的橙色（警告框、点列、斜线块、橙方块、轨道点）是原来就有的。
- `--headless --import` 没有 error、warning。库里搜过品牌字样和 `res://lab`、`assets/local`、`reference/`，没有。

##### 换项目测试

空项目（`…\scratchpad\s3c\host\`）里旧的 `addons/vitrine` 删掉，现在的直接拷进去（拷完和本项目逐文件比过，一样），`--headless --import` 没有 error、warning。两边都带 `--rendering-driver d3d12`，同一组 26 张：

| | 和本项目的比 |
|---|---|
| 平面元件、动效 16 张，`resin`、`wire` 亮暗、盖板三张、暗色说明 | 23 张逐像素相同 |
| `cards` | 377 个像素差 1 级（0.018%） |
| `objects` | 47 个像素差 1 级 |
| `glass` | 5 个像素差 1 级 |

差的三张和本项目里自己截两次的差是同一种。Vulkan 没有截。

##### 回归

`--headless --import` 没有 error、warning。组件改完以后截 `captures/regress/s3d`，对 `base_fx`：61 张，逐像素相同 54，抖动内 7，不同 0，B 缺 0，B 多 0。截图过程没有打印 error。

抖动内的 7 张：`film/f05375`、`f05625`（最大，0.13–0.14% 的像素差 1–4 级）、`f01000`、`f02150`、`f02450`、`f05150`、`shots/department_act`（几个到几十个像素差 1–2 级）。七张都在 S3c 材质页那一套的抖动名单里，没有新面孔，所以没有单独重截。

回归截完以后还动过的：展示场景的脚本没有再动，只改了文档和 README。

##### 成品图

`captures/demo/`，26 张加两张总览，都是 `--fixed-fps 60 --rendering-driver d3d12` 截的：

| 文件 | 内容 |
|---|---|
| `layout_`、`info_`、`graphics_`、`fx_` 加 `light.png` / `dark.png` | 平面元件四页，亮暗各一张（8 张） |
| `motion_<light\|dark>_<original\|interactive>_t1.0.png`、`sequence_<…>_t1.5.png` | 动效两页，亮暗、两种节奏在同一时刻各一张（8 张） |
| `materials_resin_light.png`、`materials_cards_light.png`、`materials_glass_light.png`、`materials_objects_light.png`、`materials_wire_light.png`、`materials_wire_dark.png` | 材质五页亮色，线框页的暗色 |
| `materials_cover_1_frosted_t0.6.png`、`materials_cover_2_revealing_t1.85.png`、`materials_cover_3_clear_t3.5.png` | 盖板三个时刻（原片节奏） |
| `materials_glass_dark_note.png` | 没有暗色样子的页切到暗色时的说明 |
| `overview.jpg`（2400 × 1480） | 平面元件和动效 16 张 |
| `overview_materials.jpg`（2400 × 1449） | 材质 9 张 |

占位页的 `materials_light.png`、`materials_dark.png` 删了。

##### 文件

| 文件 | 改动 |
|---|---|
| `addons/vitrine/tokens.gd` | 加常量 `COLOR_FROM_STYLE`、方法 `text_color_or()` |
| `addons/vitrine/components/` 下 `flat_text.gd`、`corner_marks.gd`、`tag_chip.gd`、`name_tag.gd`、`lead_callout.gd`、`console_column.gd`、`side_rail.gd`、`float_tile.gd`、`grid_field.gd`、`glitch_group.gd`、`footer_mark.gd` | 上表的属性。画的时候原来取常量的地方改成取属性，别的没动 |
| `addons/vitrine/demo/demo_page.gd` | 去掉 `card()`、`light_only`、`mark_loop` 里 0 秒那条轨道；加 `inverse()`；暗色时竖轨换色 |
| `addons/vitrine/demo/pages/` 下 `layout_page.gd`、`info_page.gd`、`graphics_page.gd`、`fx_page.gd`、`motion_page.gd`、`sequence_page.gd` | 暗色的摆法 |
| `addons/vitrine/README.md`、`addons/vitrine/demo/README.md` | 见「做了什么」 |
| `docs/DESIGN.md` | 暗色模式那段加一句；「数值分三处放」加一条元件的颜色；元件表里 11 行补上颜色属性 |
| `CLAUDE.md` | 「单一事实来源」里「元件自己的尺寸」改成「尺寸和颜色」 |
| 本文件 | 路线表 S3 的状态；S3c 两个小节里已经补上的条目加了标注 |

没有动 `project.godot`、`addons/godot_ai/`、`lab/`、`tools/`，没有碰 `captures/regress/base_fx`、`s3a_main`，没有提交。

##### 现在还在的缺口

前面两张缺口清单（和 S3b 一起做的「S3c（骨架、平面元件页、动效页）」那张、「S3c（材质页）」那张）里还没处理的，加这一轮新碰到的两条（标了「新」），合成一张。平面层和动效在前，材质和舞台在后。

| 现象 | 涉及的文件 | 建议 |
|---|---|---|
| **`VtTagChip` 的字偏下**。字的基线是主体高度的 0.85 倍（常量），默认 26 高配 15 号字时，字上面空 11、下面空 4。要改就得动现有的画法，这一轮没碰 | `components/tag_chip.gd` 的 `BASELINE_RATIO`、`OUTLINE_WIDTH` | 对一下原片 0:56 那个标签是不是就这样；不是的话把这两个常量改成属性（默认值不变） |
| **暗色字样和亮色字样不是一一对应的**。暗色那组是另一套字号。`VtFlatText` 和带 `_color_override` 的组件现在可以直接换颜色；`VtWordmark`、`VtTrackedText`、`VtSweepLabel`、`VtWarningBox` 的字还是只能换字样。展示场景的字样表亮暗两页所以还是不一样 | `tokens.gd`、这四个组件 | 和「字样合并成一套字阶」一起定。只想先能用，就给这四个也加 `_color_override` |
| **只有 `flicker`、`blink` 能标成环境性的轨道**。一直在动的东西用 `ramp`、`keys` 写，交互节奏就认为这段时间有东西在动，停顿不会被压到 0.3 秒 | `motion/choreography.gd` 的 `ramp`、`keys`、`set_at` | 加一个默认关的 `ambient` 参数 |
| **新：交互节奏不压缩第一条轨道之前的等待**。这是 `start_time()` 的约定，不是算错；但循环播的时间表（展示场景三页）开头会有一段原样的等待 | `motion/choreography.gd` 的 `_build_warp` | 见「留给主会话定的」第 1 条 |
| **新：`VtLeadCallout` 的角标是两条叠着画的**，给半透明的颜色时拐角那一块叠了两层、更亮。默认的白是不透明的，看不出 | `components/lead_callout.gd` 的 `_draw_bracket` | 改成画一个 L 形的多边形（默认颜色下画面不变，但动了现有的画法，这一轮没碰）。现在在属性注释和 README 里写了「要不透明」 |
| **还有几处颜色写死，这一轮没碰**：`VtNameTag` 的标按贴图原色画；`VtFlatText` 字幕外圈的软阴影（`COLOR_CAPTION_HALO`）；`VtImageSlot` 占位框的灰 | `components/name_tag.gd`、`flat_text.gd`、`image_slot.gd` | 碰到要换的时候再加 |
| **`VtConsoleColumn` 的位置是整屏的绝对位置**，不跟着节点走 | `components/console_column.gd` | 改成相对节点的位置，默认值减去一个原点 |
| **固定版面的位置库里没有**。字标块、三行基线、页脚、竖轨、字幕的位置只在 `lab/pv_layout.gd`，展示场景在 `demo_page.gd` 开头又写了一遍同样的数 | `components/wordmark.gd` 等 | 库里要不要一份「默认摆法」，主会话定 |
| **中文字体是繁体的，简体专有的字是空白** | `tokens.gd` 的 `FONT_CJK`、`allow_system_fallback = false` | 用户用简体。要么换成 Noto Sans SC，要么把它加进 `FONT_FALLBACKS` |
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

S3a「留着没处理的」里的几条（时间线按名字找舞台里的节点、不是 1080p 怎么办、两个舞台共用后期材质、舞台不转发鼠标）不在这张表里，还在原处。

##### 没验证到的

- 没开编辑器。新属性在检查器里的样子没看。有一处要留意：`_color_override` 的默认值是全透明，在检查器里点开取色器只改颜色、不把不透明度拉上来的话，属性还是「没设」，看起来像改了没反应（推断，没试）。
- 动起来的样子没看，只看了定格。交互节奏下开头多出来的那段等待看着怎么样，要人看。
- 新属性「运行中改了会生效」是在离屏视口里单个组件验的，没有在展示场景跑着的时候改。
- Vulkan 没截；别的机器、别的渲染器没试。
- README 里「场景值的配方开了 `tone_bypass` 亮处会截成白」是按算法推的，没截图。
- 回归里抖动的 7 张没有单独重截（都是老名单上的）。

##### 留给主会话定的

1. **交互节奏下开头的等待要不要压**。去掉 0 秒那条轨道以后，展示场景三页在交互节奏下开头各有 0.2–1.2 秒原样的等待（上面「交互节奏的时长变了」的表）。想压回去的话，在 `mark_loop` 里把 0 秒那条轨道加回来就行，一行；那时它的意思是「一轮从这里算起」，不再是绕 NaN。没有加，是因为说明里要求去掉。
2. **字的颜色覆盖用「全透明表示没设」的约定**，`tokens.gd` 因此多了一个常量和一个方法。另一个做法是照 `VtFooterMark` 那样给每段字一个字样属性；暗色字样和亮色字样对不上号，那样暗色页的字号会跟着变，所以没选。
3. **`VtNameTag` 加了 6 个属性、`VtLeadCallout` 加了 7 个**，是按「画的每一样东西一个属性」加的。嫌多可以合（比如名牌的身份和学位合成一个），合了以后亮色的默认值保得住。
4. **暗色页里两处是展示场景自己定的配色**：竖轨的指示块换成橙色、小圆环换成白色（原片暗色幕里没有这两样，也没有黄绿）；名牌的方块用 `COLOR_DARK_TILE` 而不是白。
5. **`graphics` 暗色页第一个浮动方块还是白底带晕的**，是那一页最大的一块白。它展示的是晕和内块，换成深色晕就看不见了，所以没动。
