# R0 地基：设计常量、平面层组件、双节奏动效

2026-11-07。粗版路线第一步（`docs/PLAN.md`「粗版路线」）：之前画面只有 3D，这一步把平面层、字体、动效系统搭起来，叠到 `array_motion_quick2` 上验证（镜头 `array_motion_flat`）。规范本身写在 `docs/DESIGN.md`「排版与平面层」「动效节奏」，这里只记过程和实测。

## 结构

- `addons/vitrine/tokens.gd`（`VtTokens`）：唯一的数值来源，字体也只从这里走。
- `addons/vitrine/components/`：`VtFlatLayer`（平面层的根）、`VtWordmark`、`VtFooterMark`、`VtFlatText`、`VtCornerMarks`、`VtLeadLine`、`VtSideRail`。都和品牌无关，文案外部传入。
- `addons/vitrine/motion/choreography.gd`（`VtChoreography`）：时间表 + 两套节奏 + 原语。
- `lab/flat/array_motion_layer.gd`：这段的文案、位置、时间表。新幕照这个写一份。
- `lab/shot.gd` 加了 `flat_layer`、`flat_clock`，`lab/lab.gd` 负责装上、切走；`lab/array_timeline.gd` 加了一个 `time_changed` 信号（只发信号，3D 行为不变）。

**为什么是纯函数的时间表**：定格、逐帧截图、循环都要跳时间，存中间状态的 Tween 跳不准。`apply(t)` 每次从时间表算全部属性，同一属性上开始过的最后一条轨道说了算，没开始时回到加轨道那一刻的值。

**为什么交互节奏不单写一份**：DESIGN 定的是一份编排配两套节奏。切节奏只重排每条轨道的开始和时长，曲线函数不动。

## 从原片量到的（f001 = 23.84s，一帧 0.04s，1080p）

- **逐字输入**：FILE NUMBER: X-001 共 18 字，24.48 开始、24.96 打完。显示的字数 = ⌈(t−24.48)×37.5⌉，f017–f029 每一帧都对得上。
- **文字切换**：SELECTING 在 f016 还在，f017（24.48）整段消失，f018 出现 "FI"。没有淡出。
- **省略号**：不是打字，是循环。空的 22.96–23.56，一个点到 23.76，两个点到 23.96，三个点到被切掉。这一段镜头从 23.84 开始，只用到最后一步。串联到前一段时要做成循环。
- **角标闪烁**：之前以为角标就是静止的，逐帧量才发现每个角会单独闪：`0 1 .16 .6 .08 1 .42 1`（每格一帧），八个角的序列完全相同，只是错开。退场时七个角一起走 `.16 .6 .08 1 0`。所以多做了一个闪烁原语。
- **左边那组角标只有三个角**：右上 (445, 477) 全程不存在，用四角不透明度分开来表达。
- **引线**：y=599、600，2px，不是 1px。26.64 开始线尾往右缩，27.24 消失，慢起快收。四次方是近似，27.0s 附近线尾差 35–40px（线在快速移动，看不出来）。
- **控制台字淡出**：和引线同时开始，慢起快收，27.28 没了。
- **字幕**：24.84 硬切进，27.80 硬切出，没有淡入淡出。下一条字幕约 28.5s 开始（不在这一段）。
- **字标、页脚**：全程不动。和 1:38 的金帧同一个位置，所以写进了 `VtTokens` 的固定版面。

## 踩到的

- **`FontVariation.variation_transform` 只拉字形，不改步进**：拉宽以后字距不变，字会挤在一起，总宽也不变。总宽要靠 `spacing_glyph`（只能取整数），拉伸只用来调字形观感。两档合起来有些行总宽差 1–3px，粗版不追。
- **逐字输入不能加时间防抖**：一开始给曲线也加了防浮点的 0.0005 秒，到点那一帧就多出一个字，f019 也多一个。防抖只留给轨道到点和闪烁跳格。
- **新加 `class_name` 要先 `--headless --import`**：命令行直接跑不会更新全局类缓存，会报找不到类型。

## 验证方法

复现：

```
"$GODOT" --path "$ROOT" res://lab/lab.tscn -- --shot=array_motion_flat --node.Timeline:sequence_dir=<目录>          # 原片节奏
"$GODOT" --path "$ROOT" res://lab/lab.tscn -- --shot=array_motion_flat --flat.tempo=1 --node.Timeline:sequence_dir=<目录>  # 交互节奏
"$GODOT" --path "$ROOT" res://lab/tests/flat_probe.tscn -- --out=<目录>      # 时间表、曲线形状、自己走、竖轨和黑条
python tools/blender/solve/motion_vs.py <原片帧目录> <序列目录> captures/flat/r0_vs.mp4 --sheet captures/flat/r0_sheet.jpg
```

## 验收（2026-11-07）

产出在 `captures/flat/`：`r0_vs.mp4`（上原片下我们，h264 yuv420p 25fps，110 帧）、`r0_sheet.jpg`（15 个时刻的拼图）、`r0_zoom_<时刻>.jpg`（24.0、24.6、25.0、26.0、27.0、27.4、28.0 放大，左原片右我们）、`r0_interactive.mp4`（上原片节奏下交互节奏）、`r0_components_0138.png`（竖轨、指示块、黑条、引线摆到 1:38 金帧上）。

| 项 | 结果 |
|---|---|
| 逐字输入 | f017–f029 每帧字数和原片相同（右端差最多 7px，占位字体宽度差） |
| 字幕 | 110 帧有无全部一致 |
| 角标亮灭 | 110 帧里只有 1 帧、1 个角判定不同（f072，闪烁的半透明格，阈值边缘） |
| 引线左端 | 6 帧差超过 25px，最大 39px（26.84–27.0、27.16，线在快速移动），其余都在 25px 内 |
| 文字位置 | 字标各行 bbox 和原片差 2px 内，页脚差 3px 内（POWERED BY 总宽短 3px），短横完全重合 |
| 锐度 | 平面层在 film_finish 之后画：角标、短横内部没有颗粒，R 竖边一个像素过渡，引线两列实色 |
| 3D 不变 | 关掉颗粒（`--film.grain_strength=0.0`）比 24.0、26.0、27.4：平面层以外 91.6% 的像素差值 0。带颗粒的 110 帧最大差 2（颗粒种子随真实时间） |
| 交互节奏 | 同一份编排 4.08 秒压到 1.02 秒；引线进度和 u⁴ 对到小数点后三位（两套节奏都是） |
| 自己走 | 没接时钟时走到结尾，1.32 秒后时间停在终点，控制台字不透明度 0 |
| 切镜头 | array_motion_flat → glass_test → array_motion_flat，Flat 的子节点 1 → 0 → 1 |
| 已有镜头 | `array`、`array_0026`、`panel` 像素完全相同；`cassette_frosted`、`cassette_clear`、`glass_test`、`array_motion_quick2` 低通差（σ=6）最大 0.06、0.44、0.53、0.15（0–255），是颗粒种子不同。同一份代码跑两次 `glass_test` 的低通差也有 0.30，单点差也到 20 |
| 帧率 | `array_motion_flat` 528 fps，`array_motion_quick2` 528 fps，平面层没有可测的开销 |

## 留给 R1

- 28.16 起：控制台字 CONFIDENTIALITY: 逐字输入（f110 已经出现 C，在 x≈1210）、盒子上的解密标记和对角线。
- 约 28.5 起的下一条字幕。
- 省略号的循环（串联到 23.84 之前时用）。
- 引线缩走的曲线是四次方近似，想再贴近可以换贝塞尔。
