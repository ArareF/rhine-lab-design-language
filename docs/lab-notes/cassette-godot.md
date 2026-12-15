# 专辑盒接回 Godot：方案和记录

用户原话："已经很好了，先接回godot看看吧"。

目标：把 Blender 里重建的盒子（`docs/lab-notes/cassette-model.md`）换进 Godot 实验室，把打光和材质的结论带回来，看 00:26、0:31、0:33 的实时效果。第一版求的是"一眼是同一个盒子"：结构、比例、机位准确，通透感和明暗关系对。Cycles 里的数字不要求逐点达到。

先读：`docs/GLASS.md` §3–§7（Godot 里怎么分层、舞台、截图、环境事实）；`docs/lab-notes/cassette-model.md` §1、§4、§5、§6、§7、§8。

## 影响范围

- 改：`lab/archive_cassette.gd`、`lab/archive_array.gd`、`lab/shots/array.tscn`、`cassette_frosted.tscn`、`cassette_clear.tscn`、`glass_test.tscn`、`addons/vitrine/shaders/glass_cover.gdshader`、`frosted_resin_translucent.gdshader` 和对应的 `materials/*.tres`。
- 新增：`tools/blender/export_glb.py`、`assets/local/cassette/cassette.glb`（不进仓库）、`lab/shots/array_0026.tscn`、相机脚本。
- 不动：`lab/shots/panel.tscn` 的观感（改了共用着色器后要截图确认没变）；`tools/blender/` 的配方和 `cassette.blend`；用户开着的 Blender；`project.godot`（要改走 MCP）；`assets/third_party/`（旧 GLB 留着，不引用了就在笔记里说一句，删不删用户定）。

## 第 1 步：导出 GLB

新建 `tools/blender/export_glb.py`，用命令行跑，不存 .blend：

```bash
"C:/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b assets/local/cassette/cassette.blend -P tools/blender/export_glb.py
```

输出 `assets/local/cassette/cassette.glb`。内容是 `Cassette` 集合下的 `CST_Body`、`CST_Details`、`CST_Internals`、`CST_IP`，切割体不要。

- **盖板 `Cover`**（有 Bevel 修改器，导出时要应用）：删掉内腔的壁和顶底（`cst_ceil`，以及 `cst_flat` 里 y>200 的面）。方块安装槽的壁要留，它们也带 `cst_flat`，导出后要看图确认没有破洞。Godot 里盖板只画外表面。
- **面属性烘到顶点色 COLOR_0**：Cover 的 R=`cst_line`、G=`cst_dark`、B=`cst_edge`。卷盘 `Reel_*` 的透射比在面拐角属性 `cst_T`，直接作为 COLOR_0。`M_Film` 的物件透射比在 `Object.color`（平方根存的，见 `build_cassette.py` 的 `film()`），烘进顶点色。
- **材质**：配方是 Cycles 节点，glTF 读不懂。导出前换成同名的简单 Principled（`M_Resin`、`M_Block`、`M_Label`、`M_Screw`、`M_ScrewSlot`、`M_Film`、`M_ReelFilm`、`M_ReelWhite`、`M_Letter`），Godot 按材质名替换。`M_Label` 要带 `label.png`（嵌进 GLB）。
- 脚本先检查导出的面数和包围盒，错了直接报错。

Godot 坐标：Blender (x, y, z) → Godot (x, z, −y)。盒宽 5（x ±2.5），盒高 10/3（y 0→3.333），厚 0.25（z −0.125→+0.125），正面朝 +Z。PC 坐标（盒面左上为原点，h 是距盒背的高度，1 PC = 1/600 单位）对应局部坐标：x = PC_x/600 − 2.5，y = (2000 − PC_y)/600，z = (h − 75)/600。

## 第 2 步：ArchiveCassette

- 模型改读 `res://assets/local/cassette/cassette.glb`。这个文件不进仓库，不能 `preload`：运行时 `load`，没有就 `push_error` 写清楚怎么生成。`addons/vitrine` 不能依赖 `assets/local`，只有 `lab/` 可以。
- 删掉 `MODEL_THICKNESS_SCALE`、`thickness_scale`、`_apply_thickness`。这个缩放的依据已被推翻（`cassette-model.md` §2）。
- 按新材质名建映射，配方放 `addons/vitrine/materials/*.tres`，代码里不写颜色。元件库不放原片衍生贴图：标签贴图从 GLB 里取，运行时塞给材质。
- 卷盘和薄膜要留在不透明通道，否则进不了屏幕纹理，盖板透不到（GLASS.md §3）。做法：不受光，`EMISSION` = 透射比 × 背景的场景值。调色管线的曲线是非线性的，透射比是在显示线性空间实测的，要先按曲线反算（Naka–Rushton，锚点 2.0→0.83，见 `film_finish.gdshader`）。磨砂态透射比要压向 1（`T^0.6`、薄膜 `T^0.3`，见 `cassette_materials.py`）。
- 浮雕字、刻线：磨砂态几乎看不到，清晰态才显（`LETTER['frost']`、`LINE`）。
- 解密线和四个角标：按新盒面重新定位，从 pv_0031 反投影量。
- `reveal_top` 改成 3.333。

## 第 3 步：ArchiveArray

- 外壳不再用圆角盒拼：直接用 GLB 的 `Cover`（有方块安装槽和接缝）+ `Block` + 两颗螺丝，和 Blender 的 `UNIT_PARTS` 一样。删掉 `thickness_scale`、`_scale_depth`、`rounded_shell`、`corner_block_rise` 这些旧路径，不要留两套。`VtRoundedBoxMesh` 是库的元件，别动。
- 排布两种来源：现有的网格 + 波浪（`array`、`glass_test`、0:31、0:33 的背景阵列继续用）；新增读 `tools/blender/shots/0026.json`。JSON 是唯一来源，不抄进 tscn。每块的局部位置，相对抽出盒：`((dx−dP.dx)/600, −(dy−dP.dy)/600, −(dz−dP.dz)/600)`，`dP` 是 JSON 的 `pulled`。r=1、k=0 不存在（那是抽出盒自己）。
- 每块盒子的 `INSTANCE_CUSTOM` 存它的 k（或到抽出盒的距离），着色器用。
- 导光盒：r=2、k=0 的盒子带发光条和细亮线（`build_shot_0026.py` 的 `CORE`、`CORE_LINE`），可以先用已有的 `amber_light_strip` 做。

## 第 4 步：镜头

- **新镜头 `lab/shots/array_0026.tscn`**：对 00:26。金帧要先抽：`tools/extract_frames.sh 26.0 pv_0026`，并把这一行加进脚本的金帧表和 `docs/PV-MAP.md`。内容是抽出盒（原点）+ 阵列（JSON）。
- **相机不再手填**：写一个小脚本读解算结果，`shots/0026.json`（`rvec`、`tvec`、`f_px`）和 `shots/holdout.json`（键 `27`、`28`、`31`、`33`、`35`）。`rvec`、`tvec` 是 OpenCV 约定，世界坐标是 PC 坐标 `(x, y, −h)`，换算看 `tools/blender/shot_common.py` 和 `build_shot_0026.py`；竖直 fov = `2·atan(540 / f_px)`（00:26 是 8.61°）。写完拿 `tools/blender/solve/align_plates.py` 或叠图验证，抽出盒的角点误差要在 2 px 内。Blender 的结果可以对照：`Cam_0026` 位置 (−36.61, −17.76, 13.90)。
- **`cassette_frosted`（pv_0031）**用 holdout `31`；**`cassette_clear`（pv_0033）**用 holdout `33`。盒子相对相机准确，背景阵列没有解算数据，目测放到金帧的大致位置。
- **`array`（pv_0024）**：这一幕的盒距是 0.85、通道距 5.1（P0-A 对过金帧），不改排布，只跟着换外壳。确认没有明显退步。
- 00:26 不用 `FocusHaze` 和景深（f/4 基本没虚化）。淡出用下面的屏幕空间超椭圆。

## 第 5 步：材质和光

Godot 没有真透射和体积散射，下面这些结论要用着色器表达。结论和证据都在 `cassette-model.md` §5。

- **主光从正后方（Godot −Z）接近水平打过来，比环境光冷**；环境光偏暖。Cycles 里的比例是穹顶 0.80 (1.055,1,0.86)、主光 7.6 (0.814,1,1.392)、补光 1.29 (1.15,1,0.90)，只作方向和冷暖的参考，强度要按 Godot 重调。
- **有光处几乎是白的，暖色来自光走过的层数**。抽出盒单层 R−B 16–18，阵列深处 R−B 43。单盒（0:31）R−B 8，和背景差不多。
- **通透感来自光从端面进到板里**，这是最重要的一条：靠近端面的板面跟着亮，端面和板面的转角不要读成"贴了一条纸"。用 `exp(−x/L)` 这样的衰减从端面往里加发光。
- **端面的剖面是确定的**：`COLOR.b` 标记端面。沿 h：h 42–72 比其余高约 10 级，到接缝 h≈78 一步降回去，前半层平的，接缝没有暗线。沿 y：顶带（y<100）暗，往下越来越亮，到 y≈500 平。沿 k：`|k|` 越大越暗。颜色 R−G 23、G−B 18，粉白，不要奶黄。目标表见 `cassette-model.md` §6 的"端面沿 y"。不要用噪波。
- **淡出是屏幕空间的超椭圆，只作用于阵列，抽出盒不淡**：中心 (0.525, 0.37)（Window 坐标，y 向上）、半轴右 0.63、左 0.72、竖 0.416、p=2.72、r0 0.279、r1 1.103，smoothstep，混向背景色。Godot 的 spatial 着色器可以写内置 `FOG`（查 4.7 文档确认）。Cycles 是在线性辐射度里混的，Godot 曲线不同，参数可能要重调。
- **方块**：顶面接近白（(221,203,189)），前脸 (182,164,148)。
- **盖板（`glass_cover`）**：磨砂时几乎和背景同色、卷盘只剩淡影；清晰时能看到卷盘和橙色。顶带比内区暗约 5 级。`COLOR.g` 标记的深线、斜线条在清晰态显出来，磨砂态只留上半截粗条和底部小点。端面在抽出盒上也是亮的（(245,235,217)）。抽出盒右端几乎融进背景。
- **灯光是动画的**，不同时刻亮度不同（标签 26s 比 28s 亮 1.18 倍），所以各镜头自己定灯，不要强求一套。

## 验收

用户看图判断，这几张要能直接拿给用户：`captures/array_0026_vs.jpg`、`cassette_frosted_vs.jpg`、`cassette_clear_vs.jpg`、`array_vs.jpg`，再加一张 00:26 的放大（裁切 x 500–1000、y 300–800，放大 1.6 倍，左金帧右截图，存 `captures/array_0026_zoom.jpg`）。

可以量（对 00:26，这些脚本吃任意 1920×1080 的图，帧路径写死在 scratchpad 里，能直接跑）：

```bash
S="<本地临时目录>"
PYTHONIOENCODING=utf-8 PYTHONUTF8=1 "$S/venv/Scripts/python.exe" tools/blender/solve/light_scan/evalx.py captures/array_0026.png
```

同目录还有 `teeth.py`、`yprof.py`、`end_h_profile.py`、`pullface.py`，`solve/align_plates.py` 量错位。数字只用来找方向。放大图和金帧差得远时，量点过了也不算过：这个项目已经因为只看量点翻过几次车。

性能：`--benchmark` 测一下 array_0026，低于 60fps 要写出来。

## 约束

- GDScript 带类型，注释和文档用简体中文。颜色、尺寸不硬编码在代码里，配方在 `materials/*.tres`。
- 原片帧和衍生素材不进仓库。不 commit。
- 新增资源后要让 Godot 导入：编辑器开着就用 godot-ai MCP 的 `filesystem_manage` `scan`，没开就 `--headless --import`。
- 不改 `project.godot`，不改 `addons/godot_ai/`。
- 临时文件放 scratchpad。

## 记录

日期 2026-11-05。第一版（第 1–4 步，没调色）存在 `captures/cassette_godot_v1/`，最终版见上面验收那几张图。

### 结论

- 五个镜头（`array_0026`、`cassette_frosted`、`cassette_clear`、`array`、`glass_test`）都能跑，没有报错。模型缺失时报错并写明怎么生成（实测过）。
- **几何**：`align_plates.py` 量 r=1 排 |du|、|dv| 都在 1 px 内。抽出盒的方块、螺丝、盒角叠图重合，2 px 内是叠图目测的，没有单独量角点。r=0、r=−1 排它报 dv −5…−10，是边缘匹配锁错了边，叠图看是重合的（Godot 和 Blender 用的是同一份摆放）。0:31、0:33 的盒面、卷盘、标签也和金帧重合。
- **00:26 量点**（`evalx.py`，验收改完后）：53 个里 9 个超过 ±10：`mid` −12,−16,−20；k=2 顶面 +7,+12,+18；k=4 板面 −3,−13,−18；k=6 顶面 −5,−10,−15；faceB k=3 −3,−9,−11；k=1 方块顶面 +6,+12,+15；k=8 方块前脸 +8,+6,+11；k=8 端面下部 +4,+8,+11；`scrA` +12,+6,+3。这些量点直接按原片给的显示值，不代表光更对。
- **00:26 全图**（遮掉 UI 文字）：|dL| 均值 6.3，P5…P95 −15…+14，R−B 差均值 +0.4。验收前是 8.2、−15…+24、−3.0。
- **0:31 量点**（`probes3.py`）：全部在 ±4 内，孔减环 5（原片 9）。
- **帧率**（RTX 4060 Ti，1080p，MSAA 4x + TAA，`--benchmark=500`，编辑器开着）：`array_0026` 229、`cassette_frosted` 69、`cassette_clear` 72、`array` 63（原来 95；新外壳每块 8230 三角形 × 432 块，加抖动阴影，没有单独查是不是它）、`panel` 347（原来 348）。都在 60 以上，`array` 压线。
- `panel` 没用到改过的着色器，vt_glass 只加了函数，帧率和截图都没变（截图和 `p0_summary.jpg` 平均差 1 级，是 JPEG 和颗粒）。

### 和方案不同的地方

1. **模型不走 `load()`**：`assets/local` 有 `.gdignore`（里面有 .blend 和贴图，不让编辑器导入），`load()` 读不到。改成运行时 `GLTFDocument` 读 GLB，`ArchiveCassette.model_meshes()`，抽出盒和阵列共用一份。不用 `--import`，不用改 `.gdignore`。
2. **内腔按连通分量删**：Cover 正好是外壳（3207 面）和内腔（67 面）两个壳，删带 `cst_ceil` 的那个壳。比按 `cst_flat` + y 筛干净，Bevel 生成的小面也一起走了。安装槽的壁在外壳上，看图没有破洞。
3. **主光不靠阴影**：第一轮用了抖动阴影算层数，噪，还要 TAA，分不出层数（各层镂空的是同一批像素）。改成解析层数：n = y_pc / 97.3 + 3.5 × max(k, 0)，平行光乘 `layer_tint^n`。k<0 一侧身后的盒子更低，顶部直接见光，这一条把 k<0 的亮（225/16）和 k>0 的暗暖（165/45）一起解释了，比按 k 乘系数好。主光只有这一盏，色温和 Cycles 一样比环境光冷。
4. **玻璃在显示线性空间合成**：见 GLASS.md §4.2。场景值里怎么调环影对比度都差一倍。
5. **方块、螺丝、标签不走光照**：方块前脸、顶面差 3 倍，一盏灯解不出来（要仰角 70°，纸又不够亮）。金属在这个机位没有亮的东西可反射。走光照时标签的字被曲线抬成灰的。各时刻一份配方（灯光是动画的，Cycles 里也是三组底色）。
6. **淡出没写内置 `FOG`**：按引擎的实现，写了 `FOG` 的着色器不再算环境深度雾（没有单独实测），共用着色器不敢冒险，手动混：`ALBEDO`、`SPECULAR` 乘 1−f，`EMISSION` 混向雾色。参数不能照搬，Cycles 是显示线性里拟合的，Godot 按原片重新拟合（`fade_*`，见下面「验收时的修改」）。
7. **0:31、0:33 的背景阵列也读 `0026.json`**：方案说网格 + 波浪继续用，但盒距 0.85 在这两帧差一倍。试了 JSON，只下移（y −2.95、−3.0），盒距、V 形、导光带位置都和金帧对上了，就是同一个阵列。0:24 没有解算，按方案没动。
8. **0:31、0:33 的灯**：BackLight、FillLight、Kicker、FrameCard、ArrayFill、TransmitSun 全删，只留一盏 KeyLight（和 00:26 同向），环境光用纯色（`ambient_light_source` 2）。`frame_layers` 删了。
9. **阵列不再抖动透明**（00:26、0:31、0:33，`face_alpha` = 1）：抖动 + TAA 把端面的结构糊掉，第一轮看到就是这个问题。TAA 留着，给盖板的磨砂噪声积分（噪声改成逐帧换）。0:24 还是抖动。
10. **盖板的折射只留清晰态**，0.002。磨砂态 0.006 时嵌在盒面的螺丝旁边错出一个影子。

### 参数

配方都在 `addons/vitrine/materials/`。主要的（`array_cover_0026`、`glass_cover_0026` 这两行是第一版的记录：00:26 已改用烘焙光，这些配方和只有它们用的着色器项已经移除，见 `cassette-bake.md`）：

| 配方 | 用在 | 要点 |
|---|---|---|
| `array_cover_0026` | 00:26 阵列 | 反照率 (0.82,0.712,0.6)，朝上的面 (0.84,0.75,0.68)；`deep_tint` (0.96,0.905,0.82)、长度 2.5；`layer_tint` (0.8,0.77,0.745)、`layer_k_weight` 3.5、`transmit_top` 0.28；遮蔽 0.6、深度 1.0、曲线 0.45；`band_gain` 0.92；端面 near/far 见文件，k 长度 4.5/6，亮条 +8%；`end_glow_front` 0.4、长度 70 PC；`edge_rim` 0.12、28 PC；`streak_amount` 0.22；发光条 (1,0.88,0.68)，线 8、带 1.2；淡出中心 (0.574,0.374)、半轴右 0.55、左 0.757、竖 0.42、p 3.395、r 0.319→1.059、曲线 2.125 |
| `array_cover_box` | 0:31、0:33 阵列 | 同一个着色器，更亮更低反差，没有淡出（用 `FocusHaze`） |
| `glass_cover` | 28–33s 盒身 | 磨砂透射 0.74、散射 (0.304,0.3,0.28)；半径 0.02 + 0.8×间距，上限 0.16；清晰透射 0.86、散射 0.15 |
| `glass_cover_0026` | 26s 盒身 | 散射 (0.32,0.27,0.24)、远处 0.75；端面 (243,233,218)→(252,232,196)；左下暖光 0.9 |
| `cassette_reel`、`cassette_film` | 卷盘、薄膜 | 磨砂指数 0.52、0.3；清晰指数 0.72、0.8；卷盘磨砂态再乘 (1,0.965,0.93) |

镜头：

| 镜头 | 环境光（纯色） | 主光（方位 180°、仰角 8°） | 其他 |
|---|---|---|---|
| `array_0026` | (1,0.995,0.985) × 0.58 | (0.8,0.88,1) × 3.7 | 雾距 300→400（背景还是雾色），`fog_light_color` (0.922,0.902,0.878)，泛光阈值 30，标签 ×(1.146,1.203,1.318)，导光盒 "2,0" 1.0、"0,0" 0.231 |
| `cassette_frosted` | (1,0.985,0.965) × 1.05 | (0.9,0.94,1) × 1.6 | 雾距 45→56，焦外焦点 38.4、清晰 ±6；阵列 y −2.95 |
| `cassette_clear` | 同上 × 0.85 | 同上 | `clarity` 0.5（原来 0.65，看图定的）；雾距 39→42.5，焦外焦点 37.2；阵列 y −3.0，没有发光条；标签 ×(1.125,1.18,1.318) |
| `array` | 共用环境 | 原来的灯 | 阵列抬高 0.367，`strip_height` 2.933，让顶面留在原来的高度；只跟着换了外壳 |

解密线（pv_0031 反投影）：角标中心 PC x 223/2715、y 220/1778，边长 46；线从左下到右上 0.045→0.957，宽 12。

`SolvedCamera` 按 `shots/*.json` 摆相机，`solve_key` 选时刻。文件是唯一来源，场景里没有抄数字。

### 坑

1. **`light_color`、`ambient_light_color` 是 sRGB**，渲染器要转线性。Cycles 的主光 (0.814,1,1.392) 归一化后的线性值要写成 (0.8,0.88,1)，直接写线性值偏蓝很多，k<0 的板面 R−B 变成 −13。
2. **`source_color` 的颜色也是 sRGB**。反照率 (0.6,0.47,0.34) 线性后是 (0.32,0.19,0.095)，比想的饱和得多，一开始阵列是赤陶色。
3. **掠射时背后的倒角最亮**：倒角法线朝主光，没乘层数时每块盒子顶上一条白线。层数要乘在漫反射和透射上，不能只乘透射。局部灯（导光条）不乘，用 `LIGHT_IS_DIRECTIONAL` 分开。
4. **按片元中心混远景会抠硬边**：卷盘和背后的深度差很大，片元级的遮罩把模糊后的环影切成硬边，看起来像没磨砂。改成逐抽样点混之后半径也要收：0.32 时环影完全没了，0.16 刚好。
5. **盒身斜看时到卷盘的深度差不是 0.17**：00:26 方位 64°，沿视线到卷盘有 0.4，`far_start` 要大过盒子沿视线的厚度（0.25 / cos 64° ≈ 0.57），否则卷盘也被当成远处。
6. **端面显示值接近 1 时场景值爆掉**：0.97 反算是 13，直接泛光。上限 0.95，泛光阈值提到 30。
7. **接缝槽的壁在端面上是暗线**：壁不带 `cst_edge`。按 h≈78、法线朝 ±z 补标记；顶面上的接缝把法线转回朝外。
8. **没有顶点色的网格 `COLOR` 是白的**，方块、螺丝如果开 `end_strength` 整块都算端面。
9. **GLB 的贴图运行时没有 mipmap**，标签小字锯齿，要 `generate_mipmaps` 再建纹理；默认 mip 又把细字平均成灰，`mip_bias` −1。
10. **灯的朝向**：`OrbitMount` 方位 180° 才是从 −Z 打过来（相机方位 0° 在 +Z）。
11. 这台机器 bash 里裸 `python` 会挂住（商店占位），用 venv 的完整路径。

### 剩余差距

看 `captures/array_0026_zoom.jpg`、`array_0026_vs.jpg`：

- **抽出盒不够通透**：结构、亮度对了，但原片里透得到身后的板和盒内的影，还有左下浮雕字、一条条端面亮带；我们这是一片平的奶白，卷盘在这个角度基本看不到。L2 看不到别的 L2，透得到的只有不透明阵列，已经尽量混了。
- **板面的色带太规整**：原片是不规则的，有弯曲和分叉；我们是沿盒长的平行带。
- **端面是平的多边形**：亮条位置、y、k 的变化都对，但原片各段之间是软过渡，隔着端面能隐约看到后面的东西，我们边界硬。
- **导光条没有光晕**：颜色和亮度接近了，但为了不让端面泛光把泛光关了，周围没有晕开。
- **淡出读成一个椭圆**：场景值里混雾色时，对比度比亮度先没（曲线在亮端很压），阵列上方和右边缘的结构比原片少。显示线性空间混要在后期做，这一版没做。k>0 上方（x 1200–1680、y 360–540）还偏暗 12–18 级，重新拟合淡出也没变化，是这里的光不对。
- **阵列左下**（r=2、k<0）偏平，板和板分不太开。
- **螺丝**是平色（颜色已经跟着周围变暖），原片有金属高光和深色孔。
- **0:31**：环影还是比原片淡（孔减环 5 对 9）；原片背景阵列更有层次，左上那排齿我们很淡。
- **0:33**：清晰度 0.5 和 `clear_gamma` 是看图定的，不是解算的；浮雕字比原片白；螺丝不对。
- **0:24**：比 P0-A2 退步了一点：方块和顶面齐平，不再凸起；导光带也弱了。原片里的错落看起来是 V 形阵列造成的，不是方块凸出来，这一幕很可能和其他幕是同一个阵列，盒距 0.85 也可能是错的。解算一次才知道，没动。
- 灯光是分时刻的配方，没有动画；26→28→33 的过渡现在连不起来。

### 验收时的修改

主会话分格量了对比度和差值（量点没暴露这些问题）：

1. **去掉 `far_glow`**：差值图里每个台阶脚下的板面都亮一块，来源是这个远端发光，原片这里是暗的。这一排分格的对比度比（我们 / 原片）从 0.66–0.76 回到 0.72–1.05。
2. **重新拟合淡出**：关掉淡出截一张，离线在场景值里混雾色、和原片比（和着色器同样的算法），拟合结果写进四份配方。
3. **`deep_tint`**：k>0 的板面 R−B 比原片少 10，亮度高 10–14。环境光是这里的主要来源，所以乘在反照率上，随 k 渐变，暖度和亮度一起回来。
4. **导光条**：颜色淡到 (1,0.88,0.68)，强度提高。先试的 (1,0.76,0.5) 读成橙色；曲线保色相，发光和底色相加后饱和度不会被高光压掉。
5. **阵列的螺丝**：原来是白片加黑叉，改成接近周围的暖色。
6. **0:31、0:33 标签的字发灰**：根因是 `FocusHaze`。标签不写深度，雾层在它的像素上读到的是身后远处的深度，叠了 `far_max`，场景值里 12% 的雾就把黑字抬成灰。`label_paper` 的 `render_priority` 改成 2，和解密线一样排在雾层之后。
7. **盒面左下两个小刻痕**（`TICKS`）：和斜线条同样标 `cst_dark`，但原片几乎看不出来。`export_glb.py` 烘顶点色时权重压到 0.12。

### 没验证的、要用户定的

- godot-ai MCP 这次没连上编辑器，没跑 `scan`。新文件没有 `.uid`，编辑器下次获得焦点时会自动补，命令行运行不受影响。
- 帧率是编辑器开着测的；1440p 没测。主会话验收后复测：`array_0026` 232、`array` 64。
- 技术债：`fade_*` 在四份 `*_0026` 配方里各存一份，改要一起改。分时刻的配方（`*_0026`、`array_cover_box`）放在 `addons/vitrine/materials/`，以后搬库要挑出来。
- 用户同意后已移到回收站：旧模型 `archive-cassette.glb`（连同 `assets/third_party/rhinelabui/`）；配方 `cassette_frame_resin`、`optical_diffuser`、`inner_glass`、`amber_inlay`、`inner_ceramic`、`index_inlay`；着色器 `frosted_resin`、`inner_glass`。`VtRoundedBoxMesh` 阵列不用了，但它是库的元件，面板还在用。
