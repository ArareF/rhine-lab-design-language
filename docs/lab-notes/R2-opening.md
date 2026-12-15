# R2 开场：0:00 到 23.84s 的粗版

2026-11-07。粗版路线（`docs/PLAN.md`「粗版路线」）：做到接上定稿的 `array_motion_flat`（23.84s 第一帧）。镜头 `opening_act`，时间都是原片的秒数。

## 分镜（每 0.5s 抽帧看结构，转折处逐帧；一帧 0.04s）

原片这一段除了 13.38 和 16.68 两处硬切，都是同一张白底。

| 段 | 时间 | 画面 | 字幕 |
|---|---|---|---|
| A 黑场淡入 | 0.04–0.64 | 全黑淡到底色 | |
| B 请求 | 0.72–2.96 | 中间逐字 `ACCESS PERMISSION REQUIRED`（1.40 打完），2.88–2.96 快速淡出。底色上一直有极淡的 DNA 水印，缓慢漂 | 請求訪問 1.16–3.32 |
| C Logo 笔画 | 3.04–4.48 | 无限符号一笔画出：起点在右环右侧，逆时针过右环顶、沿对角线穿过中心到左环，绕左环一圈再沿另一条对角线到右环，绕回右环顶部。线尾也在走，3.88 停在对角线上，留一个缺口。3.20–4.08 字母逐个出现；3.80 起 + 和 · 长出来；4.16 · 拉成 −，+ 转 90°（4.48 停） | |
| D 进系统 | 4.40–7.44 | 4.40–5.75 Logo 左移 295px；5.04/5.12/5.20 字标三行错开从右边滑到位（6.2 停）；5.08–5.72 页脚右对齐逐字（字从左往右多，块往左长）；5.16 起右边控制台字：`- ID CONFIRMED` 5.72 打完，5.88 `:`，6.72–7.44 `JOYCE MOORE` | 身份資訊確認:JOYCE MOORE 5.04–7.88 |
| E 处理 | 8.52–13.38 | 8.52 硬切 `REQUEST RECEIVED`（9.36 完），10.80 硬切 `START PROCESSING`（11.52 完），省略号循环（11.72、11.92、12.12，12.68 清空，13.28 一个点） | 接收訪問需求 8.48–9.76；開始讀取權限 10.80–12.08 |
| F 授权圆环 | 13.40–16.64 | 13.38 硬切，Logo、控制台字没了（字标、页脚不动）。`PERMISSION AUTHORIZED` 字母乱序闪进来，字距从 690 宽收到 310 宽。一黑一白两条大弧从画外收进来（半径 1000 → 246、700 → 224），带圆头，黑的逆时针、白的顺时针，15.7 闭合只剩顶部小缺口。两条内弧顺时针转 270° 后停在上下。两个橙点逆时针绕着收到正上正下。15.76–15.92 字闪退，圆心黑盘连闪（半径 45 ↔ 5），两侧长出小圆弧，16.0–16.4 圆心周围冒出 6 个小点 | 讀取完畢, 核驗通過 13.40–15.44 |
| G WELCOME | 16.68–20.0 | 16.68 硬切黑块白字，16.72–16.96 闪：黑块 / 空 / 灰块 / 字 / 黑块 / 空 / 淡字 / 字。17.44 第二行和小 Logo 出现，第二行闪两下，17.60–18.2 黑条从左扫到右（字在条里反白）。18.96 第三行 `INTERNAL DATABASE` 闪进来 | 歡迎訪問萊茵生命內部資料檔案 16.72–20.36 |
| H 过曝 | 19.96–20.84 | 底色一路提到纯白（20.56），中间那块往里缩、虚焦、偏青（20.56 深蓝，20.72 青，20.84 没了）。字标、页脚不受影响 | |
| I 阵列出现 | 20.84–21.4 | 白底退回暖灰（21.2）。阵列一块一块铺开：每一排盒子从左往右出现，上下两排错开，边是软的；盒子接近竖直（相机在阵列正上方偏前）。竖向运动模糊很重。`SELECTING FILES` 逐字（20.88 起，21.84 完，比平时慢），第一个字母偏蓝。引线从右往左长（21.0–22.5）。角标错开闪 | 選擇存檔文件 21.2–22.72 |
| J 波浪 | 21.4–22.2 | 高度波沿阵列扫过，竖向糊，亮的走道和暗的盒面交替。21.9–22.2 相机快转，盒子从竖直倒成斜的 | |
| K 平稳段 | 22.2–22.8 | 相机几乎不动，一排排方块连成横带。右边几列盒子被挤出深色细缝（22.4–22.8）。省略号循环 | |
| L 选中走过 | 22.8–23.84 | 亮的一列（导光）从左往右走。相机第二次快转（22.9–23.3），盒面变成 45° 斜线。排与排之间高度拉开，锯齿沿排移动（23.2–23.6）。23.4 起右下角变暗、四周淡出，23.84 落到 V 形槽，接 `array_motion_flat` | |

PV-MAP 原来写开场到 0:20，实际 20.84 才切到阵列；0:20 那会儿 WELCOME 还在过曝。

## 方案

**平面层**（0–20.84 全在这里，`lab/flat/opening_layer.gd`）：底色是九宫格渐变（量的，四角略暗，比阵列段的 `#EBE6E3` 暗 3–9 级），盖住 3D；水印是 4 条程序化双螺旋。过曝用相加的矩形，1 的时候底色正好到纯白；字标、页脚排在它上面，不受影响。这个矩形 20.84 以后还在，盖在阵列上，暗处只抬一点，所以盒子不像蒙了一层白纱（`BLEND_MODE_ADD`，20.88 系数 0.5，21.2 没了）。WELCOME 这一块包在 `VtDefocusGroup` 里缩放、虚焦、偏青。

**Logo**：路径和 +、− 的尺寸在 `assets/local/opening/logo.json`（`make_logo.py` 按两个圆和切线算的，量自 4.12s、9.0s），不进仓库。`lab/flat/opening_logo.gd` 读它，文件没有时画占位圆环。库里 `VtStrokeMark` 只画外部给的折线。线头、线尾都走关键帧（`keys`）。

**圆环**：黑圈、白圈、内弧、橙点、圆心黑盘、两侧小圆、小点都是 `VtRingArc`，半径和方位都从原片量的关键帧（`keys`）。字母 `VtTrackedText`。

**阵列**（20.84 起，`lab/opening_act_timeline.gd`，一个场景走到底）：

- `Array` 是定稿的 258 块排布，`Extra` 是外扩的 936 块（定稿里没有或没烘的，`write_opening_array.py` 写）。`ArrayHold` 是定格在 23.84 的 `ArrayTimeline`（抽出盒、标签、图集位置）。抽出盒 23.7 才出现，之前那个位置是 `Extra` 的一块普通盒子（否则会看到一块比别人亮的）。
- **相机是看片定的关键帧，不是解算**（`write_opening_array.py` 的 `KEYS`）：焦距和 23.84 一样，每个关键帧给盒面长边的灭点、盒距像素、参考点屏幕位置，相机绕长边的滚转取"世界竖轴在屏幕上竖直"，23.0 以后慢慢转到定稿那一帧。最后一帧严格等于 `motion_24_27_quick2.json` 第一帧。结果：21–21.7 灭点约在画面正上方（盒子成扇形），21.9–22.2 第一次转，22.9–23.3 第二次转。
- **高度**按时间现算：排与排的基础差（横带间距量的），主波（`WAVE_*`，21.4–22.2 沿 k 扫过去）、右边几列交替差开（`SLIT_*`）、锯齿（`SAW_*`）、最后 23.2–23.82 混到定稿的 V 形。铺开是每排从左往右逐块放进来（没铺到的放到画外）。这些幅度、频率都是看图定的，不是量的。
- **光**：干净图集 `assets/local/opening/bake_clean.png` 来自平排布（`shots/opening_flat.json`）快速烘的 8 块盒子（tile 256、160 采样，50 秒）。平排布用定稿那套灯烘出来偏暗 2.3 倍，原片这一段灯明显更亮（DESIGN 说过灯光是动画的），没改灯重烘，显示线性值乘增益、收反差、封顶（`CLEAN_GAIN_BGR` 等，22.44s 对原片盒面的百分位）。这一步是修图不是物理。2026-11-08 按正式标准重烘了这 8 块（tile 512、128 采样，增益不变，`write_opening_array.py --final` 出 `bake_clean_final.png`），全片用 `opening_act_final`，见 `R8-final-bake.md`。23.4–23.8 从干净图集混到定稿 V 图集，右下的暗就是这时候出来的，原片也是这个节奏。没烘的面（盒背）填盒面色。
- **亮的一列**：`baked_light` 加了可选的 `highlight_k`（在图集上相加，默认 0），22.66–23.76 从 k=−19 走到 k=−6 附近，23.8 交给 V 图集里烘好的导光。
- **运动模糊**：`film_finish` 加了可选的 `directional_blur`（竖向，中间有清晰带）。原片那种每块盒子各糊各的做不了，是整屏同一个量。

**时间接口**：`Timeline` 是 `OpeningActTimeline`：`freeze_time`、`sequence_dir`（`sequence_from`、`sequence_to`、`sequence_stride`）、`seek(秒)`、`time_changed`、`seek_probe`。除相机和盒子高度外都在平面层的 `VtChoreography` 里，只看时间。

```
"$GODOT" --path "$ROOT" res://lab/lab.tscn -- --shot=opening_act --node.Timeline:freeze_time=22.44 --capture=<绝对路径> --frames=20
"$GODOT" --path "$ROOT" res://lab/lab.tscn -- --shot=opening_act --node.Timeline:sequence_dir=<目录>     # 约 6 分钟，597 帧，f001 = 0.0s
```

## 量到的

- **逐字**：`ACCESS PERMISSION REQUIRED` 38 字/秒（和 R0 一样）；ID 那行分三截：`ID CONFIRMED` 21 字/秒，停，`:`，停到 6.72，`JOYCE MOORE` 15 字/秒；`REQUEST RECEIVED` 19 字/秒；`SELECTING FILES` 只有 15.6 字/秒。不是一个常数。
- **页脚逐字是右对齐的**：字从左往右多，块贴着右端往左长，短横一直在最右（`VtFooterMark.reveal`，新加）。
- **Logo 左移**：4.6s 走 17%、4.8s 56%、5.0s 79%、5.4s 97%，一个缓入加长缓出（两段 ramp）。
- **黑条**：不是平滑曲线，17.48 只盖住一个 R，17.60 已经 53%，闪一下，之后慢慢走完（18.24）。闪烁表见 `opening_layer.gd`。
- **圆环半径**：黑 1250 → 246，白 900 → 224，15.2 以后还在慢慢缩。黑圈头是逆时针走、白圈头是顺时针走。内弧走 270°。
- **底色**：0.8–19.5s 一点不变，水印缓慢漂。这一段的渐变和阵列段的 `#EBE6E3` 不是一个底。

## 踩到的

- **CanvasGroup 算不到文字的范围**：只有文字的时候只画出中间一小块（R3 也踩到）。`fit_margin` 给到 700。
- **`const` 里写嵌套数组转 `Array[PackedColorArray]` 悄悄失败**，底色画成 `#EBE6E3`，没报错。改成运行时转换。
- **灭点不能只看结构张量**：方块的竖边把方向拉向竖直，第一版灭点太远。用横带间距反推（盒距、排距、竖直分量）才对上，第一版为了凑间距把排高差写成了负的，端面露不出来，没有"齿"。
- **灭点定不了滚转**：第一版最后一帧有跳变（相邻帧差 4.2，原片 1.8），加了结尾前转到定稿滚转。
- **`--plates` 没烘的面是黑的**：相机一转就露出来成黑条。干净图集里填盒面色。
- **文档是 CRLF，脚本是 LF**：按字符串打补丁时注意。

## 验收（2026-11-07）

产出：`captures/opening/r2_vs.mp4`（上原片下我们，h264 yuv420p，25 fps，597 帧）、`captures/opening/r2_sheet.jpg`（30 个时刻）。

各段对原片的低通差（σ2 灰度，1/4 分辨率）、相邻帧差（我们 / 原片），只用来看方向：

| 段 | 肉眼 | 对原片 | 相邻帧差 |
|---|---|---|---|
| A 黑场 0–0.68 | 一样 | 3.51 | 14.23 / 14.21 |
| B 请求 0.68–3.04 | 一样，字形不同 | 1.22 | 0.01 / 0.04 |
| C Logo 3.04–4.48 | 笔画走向、时机对得上 | 1.29 | 0.10 / 0.13 |
| D 进系统 4.48–5.80 | 滑入、页脚逐字都像 | 1.94 | 0.80 / 0.83 |
| E 处理 5.80–13.38 | 一样，字形不同；水印比原片规整 | 1.55 | 0.01 / 0.05 |
| F 圆环 13.38–16.68 | 像，字母闪入略晚 | 1.92、1.39 | 1.14 / 1.21、0.16 / 0.17 |
| G WELCOME 16.68–19.96 | 闪烁、黑条的节奏对得上 | 1.63、1.86 | 4.92 / 4.84、0.10 / 0.14 |
| H 过曝 19.96–20.84 | 像，20.72 比原片略实 | 2.05 | 1.51 / 1.44 |
| I 铺开 20.84–21.40 | 结构像，块更小、更实 | 9.22 | 5.23 / 5.88 |
| J 波浪 21.40–22.20 | 颜色、盒子角度像，波形简单 | 15.83 | 5.04 / 9.50 |
| K 平稳 22.20–22.80 | 最像，横带、斜线、齿都对；缺深色细缝 | 14.07 | 1.31 / 2.41 |
| L 选中 22.80–23.84 | 亮列走法、转向、右下变暗都对；锯齿弱 | 10.16、7.90 | 3.02 / 5.48、2.90 / 3.72 |

（阵列段盒子不是一块块对齐的，所以低通差大，这里只作方向。）

| 项 | 结果 |
|---|---|
| 接缝 | 23.84 对 `array_motion_flat` 第一帧：低通 σ6 平均 0.025、最大 0.13，就是颗粒水平。23.80→23.84 相邻帧差 2.04（原片 1.77），前面几帧 2.3–3.0（原片 2.1–4.0），没有跳 |
| 帧率 | 播放 502 fps（`--benchmark=3000`，1080p，只走到前面的平面段）；定格 9.0s 1515、15.0s 1425、20.7s 1190、21.8s 280、22.4s 270、23.3s 248。同时量 `array_motion_flat` 516。全段高于 60，阵列段慢一半（多 936 块、标签、每帧算高度） |
| 已有镜头 | 对动手前的基线，低通 σ6 平均 / 最大：`array` 0/0，`array_0026` 0.025/0.16，`panel` 0/0，`array_motion_flat` 23.84s 0.024/0.14、26.0s 0.024/0.12，`archive_act` 34.0s 0.024/0.12。颗粒水平 |
| 校验和 | `project.godot`、`cassette.blend`、`cassette_r7.blend`、`bake_motion_v_quick_lf.png` 没有改动（只读） |
| 往回跳 | 先跳到 23.8 再回 22.0、先跳到 23.0 再回 9.0，和直接定格低通差 0 |
| 序列 | 597 帧没有报错。视频 h264 yuv420p 25 fps，1920×2160 |


## 还差的（按明显程度）

1. **21.4–22.2 波浪**：节奏和方向像，但波形是一条正弦。原片是几条不规则的带，亮暗交替更密（走道里的白和盒面的棕），局部还有硬边碎块。这段对原片差最大。
2. **运动模糊**：整屏同一个量。原片每块盒子各糊各的（走得快的糊），21.6–22 尤其明显。
3. **22.2–22.9 右边的深色细缝**：原片是几条很深的棕色细缝，我们只有浅的。因为干净图集没有深度，是平的。
4. **铺开**（20.88–21.2）：原片是几个大的矩形块，边是软的、整体更糊；我们块更小、更实。
5. **23.0–23.5 锯齿**：原片一排高一排低的柱子很清楚（23.32 尤其），我们弱，这段高度是看图定的。
6. **字体**：`WELCOME TO`、控制台字原片是几何无衬线，占位 Segoe UI 偏窄偏方（和 R0 同一个问题）。第一个字母偏蓝没做。
7. **Logo 字母**、水印：水印是程序化的，原片细节多（横档），形状只是接近。
8. **小盒块偏白**：23.0 以前方块比原片亮一点。
9. 13.48–13.8 字母闪入比原片晚一点（伪随机）。

F5 补了这一幕原来没记的一件：「START PROCESSING」期间（10.96–13.38）Logo 笔画上的开口沿路径往前走，像加载动画（`VtStrokeMark` 的 `gap_from`、`gap_to`，见 `F5-missing-animations.md`）。

## 和说明不同的地方

1. **相机不是解算的**，是看片定的关键帧（粗版够了，波浪段也解不了）。
2. **用了一次新的快速烘焙**（8 块）；又给它乘了增益，是修图。说明里写的"不做低频修正"指的是对帧拟合，这一步只是全局增益，但性质接近，如实记下。
3. **改了 `lab/` 以外的共用文件**，都是加可选项，默认不变：`VtTokens`（颜色、字样）、`VtChoreography`（`keys`、`IN_QUAD`）、`VtFooterMark`（`reveal`）、`baked_light.gdshader`（`highlight_*`）、`film_finish.gdshader`（`directional_blur`）。`lab/` 里的镜头专用文件都是新增。
4. **波浪**没有做成 `VtChoreography` 原语，写在镜头里：现在的形状是这一段专用的。后面哪幕也要用再提。
5. **新元件是 Control**（`VtRingArc` 等），DESIGN 提醒中心放的元件用 Node2D。这里圆心都在屏幕内，又不在 CanvasGroup 里（Logo 在，已加大 `fit_margin`），没问题；以后中心出屏要换。

## 没验证的

- **视频只抽帧看了**（拼图、放大、相邻帧差），没有连续看，节奏的感觉要主会话和用户看 `r2_vs.mp4`。
- 没接到全片串联：`seek` 只在本镜头里用过，没真的从 `opening_act` 接着播 `array_motion_flat`。
- 交互节奏没测（`opening_layer` 固定原片节奏；`Timeline` 的 3D 部分没有交互节奏，这段本来就只复刻用）。
- 编辑器里没跑，只跑了控制台版；lab 数字键切走再切回没测（`film_overrides` 写了 `directional_blur` 归零）。
- `assets/local/opening/logo.json` 删掉时的占位圆环没实跑。
- 1440p 没测。

## 文件

- 新增库：`addons/vitrine/components/stroke_mark.gd`、`ring_arc.gd`、`tracked_text.gd`、`sweep_label.gd`、`gradient_backdrop.gd`、`helix_watermark.gd`、`defocus_group.gd`，`addons/vitrine/shaders/canvas_defocus.gdshader`。
- 新增镜头：`lab/opening_act_timeline.gd`、`lab/shots/opening_act.tscn`、`lab/flat/opening_layer.gd`、`.tscn`、`lab/flat/opening_logo.gd`。
- 新增工具：`tools/blender/solve/write_opening_array.py`、`write_opening_flat.py`，`tools/blender/shots/opening_array.json`、`opening_flat.json`。
- 本地（不进仓库）：`assets/local/opening/make_logo.py`、`logo.json`、`bake_clean.png`、`.json`、`bake_clean_extra.png`、`.json`；`assets/local/cassette/bake_opening_flat*`。
- 改（只加可选）：`addons/vitrine/tokens.gd`、`motion/choreography.gd`、`components/footer_mark.gd`、`shaders/baked_light.gdshader`、`post/film_finish.gdshader`。
- 文档：本文、`docs/DESIGN.md`、`docs/PV-MAP.md`、`docs/README.md`、`tools/blender/solve/README.md`。`docs/PLAN.md` 留给主会话。

## 复现

```bash
# $S、$PY 见 tools/blender/solve 的约定
$PY assets/local/opening/make_logo.py
$PY tools/blender/solve/write_opening_flat.py
L=tools/blender/shots/opening_flat.json
"$BL" -b assets/local/cassette/cassette_r7.blend -P tools/blender/bake_shot.py -- --layout $L --aux --scale 1
"$BL" -b assets/local/cassette/cassette_r7.blend -P tools/blender/bake_shot.py -- --layout $L --plates "1,-12 1,-11 1,-10 1,-9 2,-12 2,-11 2,-10 2,-9" --samples 160 --scale 1 --clamp 100
"$BL" -b -P tools/blender/bake_shot.py -- --layout $L --assemble
$PY tools/blender/solve/write_opening_array.py
"$GODOT" --path "$ROOT" res://lab/lab.tscn -- --shot=opening_act --node.Timeline:sequence_dir=<序列目录>
$PY tools/blender/solve/motion_vs.py <原片帧 f001=0.0> <序列目录> captures/opening/r2_vs.mp4 --t0 0 --sheet captures/opening/r2_sheet.jpg --sheet-times 0.4,1.2,...
```
