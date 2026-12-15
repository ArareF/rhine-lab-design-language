# R1 档案幕收尾：28.2s 到 0:46 的粗版

2026-11-07。粗版路线第二步（`docs/PLAN.md`「粗版路线」）：接着定稿的 `array_motion_flat`（23.84–28.2s）做到这一幕结束。镜头 `archive_act`，时间都是原片的秒数。粗版的标准：元素齐、构图和节奏像原片、打光方向对、能连续播，不逐帧对齐。

产物：`captures/archive/r1_vs.mp4`（上原片下我们，h264 yuv420p，25 fps，455 帧）、`captures/archive/r1_sheet.jpg`（24 个时刻的拼图）。

## 分镜（从原片每 0.5s 抽帧看幕结构，转折处按 0.04–0.12s 加密）

原片其实是**一个连续镜头，没有硬切**，到 46.36s 才切到玻璃走廊。PV-MAP 写的"网格爆炸图"也不是爆开：盒内那对环本来就是有高度的实体，相机从正上方倒下来才看出来，高度量出来只有约 170 PC（环半径的三分之一），一直没动过。折纸小件其实是尖针的顶视。

| 段 | 时间 | 画面 | 相机 | 平面层 |
|---|---|---|---|---|
| A 解密线 | 28.2–31.6 | 磨砂抽出盒特写，阵列在下面、白雾里。28.20 起对角线从两个对角往中间长，28.2–28.6 四个角标错开闪进来，29.6 线接上 | 几乎不动，慢慢漂 | 28.18 起 `CONFIDENTIALITY:` 逐字，29.64 起 `BUSINESS USE`，30.9 起淡出、31.5 没了；字幕「保密性:一般商業用途」28.52–30.96 |
| B 揭示 | 31.6–33.4 | 31.64 线从两端往中点收，32.16 只剩一小段，32.9 没了；31.84–32.1 角标错开闪走；32.62 起盖板自上而下变清晰，小环先露出来；阵列往白雾里退 | 31.4 起转到接近正面，同时推近 | 字幕「載入中」（斜体）32.04–32.76 |
| C 清晰盒 | 33.4–35.8 | 清晰盒，下面露四排盒子。34.5 起快速推近，盖板从浅变成米黄，刻线、浮雕字变深，阵列滑出画面（35.3） | 34.4 起推近，36s 盒子撑满并出画 | 字幕「載入成功」（斜体）33.48–34.96 |
| D 只剩内构 | 35.8–37.6 | 盒壳 35.88–36.24 溶解（标签最后没），只剩双环、胶带、折纸小件、细矩形线，纯背景 | 几乎不动，慢慢转 | 字幕「萊茵生命有限公司」36.12–38.08 |
| E 网格爆炸图 | 37.6–46.0 | 相机从正上方倒下来（38.0–39.0 最快，39.36 基本停），网格地面从中心铺开：灰色半透明轮胎、橙色内嵌、白细线、三根尖针。之后绕着慢慢转 | 39.4 以后绕竖轴慢转，透视明显（焦距从 7172 收到 3700） | 字幕「扎根於哥倫比亞」38.08–39.52，「總部位於移動城市特里蒙」39.52–42.76，「是一家廣泛涉及了臨床醫療」42.76–（接到下一幕，切出时刻串联时再定） |
| F 转场 | 45.98–46.36 | 推近加径向运动模糊，46.36 硬切玻璃走廊 | 急推 | 字幕不动 |

字标、页脚全程不动。

## 方案

**一个镜头，一条光照管线**：整段都在 `tone_bypass`（3D 视口里就是显示线性值），和 `array_motion_flat` 同一条管线，接缝才接得上，也不用分成几个场景切。所以没有烘任何新东西，用的都是现成的图集和实时材质。

| 段 | 怎么做的 |
|---|---|
| A | 节点 `ArrayHold` 就是 `ArrayTimeline` 定格在 28.2：同样的图集、盒子高度、淡出、抽出盒的烘焙。`Timeline` 只接着走相机，再加解密线和角标。解密线、角标原来就在 `ArchiveCassette` 上，加了缺口和每个角的不透明度 |
| B | 31.4–32.0 盖板从烘好的光淡到实时玻璃（`glass_cover_act`）：实时玻璃上面盖一层烘好的，透明度慢慢走（`set_cover_mix`）。方块、螺丝还是烘好的，baked 光是视角无关的，相机转过去也能用 |
| C | `clarity` 揭示，内区颜色、刻线深度、浮雕字不透明度走关键帧（`CLEAR_KEYS`，颜色按原片量）。阵列还是那张图集，淡出走关键帧（`ARRAY_FADE_KEYS`），最后只留抽出盒下面一列 |
| D | `set_shell_dissolve` 把盒壳溶解掉，只留盒内部件 |
| E | `ArchiveExploded`：`VtRevolveMesh` 转出轮胎和法兰、`VtRibbonMesh` 做胶带；灰壳是 `xray_shell`（乘法混合，只衰减，和前后顺序无关）；橙色、白线是 `display_solid`。平卷盘先换成乘法贴花（透射比和不透明卷盘连得上），再淡成很轻的一层留点细节 |
| F | `film_finish` 加了可选的 `zoom_blur`，相机急推 |

**时间接口**：`Timeline` 是 `ArchiveActTimeline`，和 `ArrayTimeline` 一样有 `freeze_time`、`sequence_dir`、`time_changed`（平面层跟它走），多了 `seek(秒)` 给串联时从外面调，`sequence_from`、`sequence_to`、`sequence_stride` 截一段。除相机外全部写成一份 `VtChoreography` 时间表，只看时间、不存中间状态。

```
"$GODOT" --path "$ROOT" res://lab/lab.tscn -- --shot=archive_act --node.Timeline:freeze_time=39.52 --capture=<绝对路径> --frames=12
"$GODOT" --path "$ROOT" res://lab/lab.tscn -- --shot=archive_act --node.Timeline:sequence_dir=<目录>     # 约 7 分钟，455 帧，f001 = 28.2s
"$GODOT" --path "$ROOT" res://lab/lab.tscn -- --shot=archive_act --benchmark=4000
```

## 相机（`tools/blender/shots/archive_act.json`，逐帧，唯一来源）

`tools/blender/solve/write_archive_act.py` 把三段接起来：

1. 28.2–35.9：`track_archive.py`，抽出盒角点 LK + PnP，f 7172。28.2 严格等于 `motion_24_27_quick2.json` 最后一帧（差值 0.4s 内淡掉）。叠图看盒子外框、卷盘圆一路贴到 35.8。
2. 35.9–38.4：`track_archive_rect.py`。盒壳溶解以后圆环定不了滚转（第一版滚转错了 3°，细矩形线明显歪），改跟细矩形线的八个拐角（36.52s 手量种子，往两边 LK）。38.4 都还跟得住。
3. 38.8 以后：手量拐角的关键帧（38.8、39.52、41、43、45、45.92，残差 2.4–7.8 px），单独解 f 都在 3500–4000，所以定 3700；37.6–38.7 从 7172 收到 3700（解的时候保持拐角投影不变）。39.36 补一个反推的关键帧，不然样条拖到 40s 才停（原片帧间差 39.36 就落到 0.7）。样条插值，**关键帧之间约差 30 px**。

## 量到的

- **网格周期 100 PC**，原点在 PC (10, 40)：用解出的相机把 39.5–45s 的帧拉到盘面上看周期（`grid_floor.tres`）。线宽约 10 PC，看片定的。
- 盘面在 h≈30（细矩形线那一层）；顶面白线在 h≈190（叠不同高度的圆比出来的）；尖针位置和高度按 39.52s 反投：底 (559,774)、(520,1190)、(706,1247)，节 h≈300–430，尖 h≈560–770。
- **解密线**：线段从两端长，28.76 每段走了约 75%，29.6 接上，用快起慢收（三次）。收回去 31.64 起，32.16 剩约 20%，32.9 没了。中点在对角线 0.501（实测在大环内，不在盒心）。
- **盖板内区**（显示值）：磨砂 (241,236,233)，33.8–34.6 是 (229,222,217)，35.4–35.8 是 (228,218,210)，35.84–36.2 溶回背景。比背景亮的只有磨砂态。
- **控制台字**：比 FILE NUMBER 那行窄，加了字样 `STYLE_CONSOLE_NARROW`。**字幕**「載入中」「載入成功」是斜体，加了 `STYLE_CAPTION_ITALIC`。

## 踩到的

- **地面挡阵列**：地面是不透明的，`opacity` 0 时画成背景色，但还写深度，把阵列在它后面的部分全挡了（左边的盒子整片不见，接缝差 77 级）。没淡入时藏起来。
- **玻璃不用改着色器也能淡**：`GeometryInstance3D.transparency` 对 `glass_cover` 管用。一开始加了 `cover_opacity`，后来退回去了，`glass_cover.gdshader` 只改了一行注释。
- **不透明卷盘只画前面一层**：顶点色开过方（闭合薄环两面各乘一次），不透明通道只算一次，直接用偏淡。`clear_gamma` 要 1.2 才接近（1.8 太深，橙色发红），这是看图定的。
- **`T.solve` 换焦距容易掉进局部解**：第一版样条从 38.0 就开始走，38.2 差了 300 px。改成矩形跟踪走到 38.4。
- **替换字符串撞上子串**：patch 时 `cover_material = ...` 匹配到了 `live_cover_material = ...`，场景文件坏了一次，马上发现修了。

## 验收（2026-11-07）

| 项 | 结果 |
|---|---|
| 接缝 | 28.2 对 `array_motion_flat` 最后一帧：低通 σ6 平均 0.033；差超过 2 级的只在 (1192–1226, 493–532)，就是 `CONFIDENTIALITY` 的第一个字母 C。原片 28.2 也有这个 C（R0 笔记），`array_motion_flat` 没做 |
| 切盖板 | 31.4–32.0 相邻帧差 0.06–0.21，没有台阶（硬切时 31.6 那一帧是 0.41）。切换前后端面变硬、盒面刻线露出来还是看得到一点，相机在转，不明显 |
| 帧率 | 播放 650 fps（`--benchmark=4000`，1080p，跨了循环点）；定格 30.5s 671、34.0s 732、39.5s 1054、44.0s 1044。同时量 `array_motion_flat` 570。全段都远高于 60 |
| 已有镜头 | 对动手前的基线，低通 σ6 平均 / 最大：`array` 0.025/0.16，`array_0026` 0/0，`panel` 0/0，`cassette_frosted` 0.001/0.09，`cassette_clear` 0/0.04，`glass_test` 0.079/0.56，`array_motion_flat` 26.0s 0.025/0.17、28.2s 0/0。都是颗粒水平 |
| 校验和 | `project.godot`、`cassette.blend`、`cassette_r7.blend` md5 不变 |
| 往回跳 | 先跳到 44.0 再回到 30.0、33.2、37.0、39.5，和直接定格低通差（σ3）平均 ≤0.05，最大 0.31，是颗粒 |
| 序列 | 455 帧没有报错。视频解码抽查 40.2s 正常 |

各段对原片的低通差（σ8 灰度）、相邻帧差（我们 / 原片），只用来看方向：

| 段 | 对原片 | 相邻帧差 |
|---|---|---|
| 28.2–31.5 | 1.70 | 0.07 / 0.09 |
| 31.5–33.5 | 3.88 | 0.96 / 0.70 |
| 33.5–35.9 | 3.39 | 1.54 / 1.34 |
| 35.9–37.7 | 3.77 | 0.93 / 0.85 |
| 37.7–39.2 | 12.26 | 4.53 / 3.22 |
| 39.2–45.9 | 12.07 | 2.19 / 1.48 |
| 45.9–46.3 | 19.21 | 8.06 / 11.66 |

## 还差的（按明显程度）

1. **爆炸图的模型是简化的**（38.5s 以后）。原片的轮胎是有形的：顶面有一块凸起和缺口，外缘分段，下层法兰是折线，格栅一格一格立体，胶带从大环前面裹到小环上。我们是规整的回转体，看起来干净、像玻璃，原片更实、更像灰色橡胶。原片比我们亮一点、细节多得多。
2. **爆炸图的橙色偏多偏亮**：外缘那条在我们这里整条露在外面，原片大部分隔着壳和胶带，只有左边一段是亮的；小环里那圈原片是低一层、被壳盖住一点的。
3. **网格比原片硬**：线的对比度高（所以这段相邻帧差比原片大），原片线软、带一点厚度。
4. **38.0–38.8 过渡**：贴花和壳交叉淡的时候环发糊、略深；尖针这段位置和原片有差（原片折纸小件立起来更连贯）。
5. **卷盘比原片糊**（33–38s）：透射比是 3°×3 PC 的极坐标图，原片有硬边和分段，小环有一点偏粉（透射比带的色）。
6. **盖板 35s 前后**：刻线和浮雕字是浅的描边读法，原片更像压进去的深色；右下斜线条我们比原片清楚，螺丝偏暗。
7. **转场**：46.2 以前我们的径向模糊比原片轻，46.32 原片已经只剩光带，我们还看得到环（最后一帧 46.36 还是环，原片已是走廊）。串联时这里要接转场。
8. **33–34.5s 阵列**：只留一列靠淡出，边缘是软的（原片是硬的），偶尔露一点邻排的尖。

## 和说明不同的地方

1. **没有分段切换**：说明写"可以按分镜分成几段内部切换"，实际一个场景走到底。
2. **没有烘任何新东西**：现成的图集和实时材质够了。盖板用的是实时玻璃，不是另外的 tone 管线。
3. **`cassette_frosted`、`cassette_clear` 镜头没直接用**：它们是调色管线（曲线），和接缝的 `tone_bypass` 对不上。用的是它们的配方：抄了一份 `anchor_in = 0`（`vt_tone` 加的，表示不换算）。
4. **`addons/vitrine/materials/` 多了几个只给这个镜头用的配方**（`*_act.tres`、`reel_decal.tres`），运行时时间表直接改它们的参数。和 `*_0026` 配方一样，以后搬库要挑出来。
5. **`addons/vitrine/` 里 `film_finish`、`glass_cover`（只改注释）、`vt_tone`、`VtTokens`、`VtChoreography` 都动了**，都是加可选项；`VtTokens` 的 `variation_transform` 改成 `Vector2(slant, 1.0)`，`slant` 默认 0，和原来的 `Vector2.DOWN` 相等。
6. **`tools/blender/solve/motion_vs.py` 加了 `--t0`、`--sheet-times`**，默认行为不变。

## 没验证的

- **视频只抽帧看了**（拼图、放大、相邻帧差），没有连续看，节奏的感觉要主会话和用户看 `r1_vs.mp4`。
- 编辑器里没跑，只跑了控制台版；新文件的 `.uid` 等编辑器补。
- 没走 lab 的数字键切镜头测试 `archive_act` 切走再切回来（`film_overrides` 里有 `zoom_blur: 0`，按设计会恢复，没实测）。
- 没接到全片串联：`seek` 只在本镜头里用过。没测从 `array_motion_flat` 真的接着播。
- 1440p 没测；帧率是这台机器（RTX 4060 Ti）量的。
- 手调的值都是看图定的，不是解算的：轮胎轮廓、壳的密度、橙色位置和亮度、地面颜色、阵列淡出关键帧、`clear_gamma`。

## 文件

- 新增：`lab/archive_act_timeline.gd`、`lab/archive_exploded.gd`、`lab/shots/archive_act.tscn`、`lab/flat/archive_act_layer.gd`、`.tscn`；`addons/vitrine/mesh/revolve_mesh.gd`、`ribbon_mesh.gd`；`addons/vitrine/shaders/xray_shell.gdshader`、`film_xray.gdshader`、`grid_floor.gdshader`、`display_solid.gdshader`；`addons/vitrine/materials/xray_shell.tres`、`grid_floor.tres`、`solid_orange.tres`、`solid_white.tres`、`reel_decal.tres`、`glass_cover_act.tres`、`cassette_reel_act.tres`、`cassette_film_act.tres`、`cassette_reel_line_act.tres`、`cassette_letter_act.tres`；`tools/blender/solve/track_archive.py`、`track_archive_rect.py`、`write_archive_act.py`；`tools/blender/shots/archive_act.json`。
- 改（只加可选接口）：`lab/archive_cassette.gd`（解密线缺口、角标不透明度、实时盖板、盒壳溶解）、`addons/vitrine/tokens.gd`、`motion/choreography.gd`（`converge_line`、`collapse_line`、`OUT_CUBIC`）、`post/film_finish.gdshader`（`zoom_blur`）、`shaders/include/vt_tone.gdshaderinc`（`anchor_in ≤ 0`）、`shaders/glass_cover.gdshader`（注释）、`tools/blender/solve/motion_vs.py`、`solve/README.md`。
- 文档：本文、`docs/DESIGN.md`、`docs/PV-MAP.md`、`docs/README.md`。`docs/PLAN.md` 留给主会话。

## 复现

```bash
# $S、$PY 见 tools/blender/solve 的约定。f0001 = 28.16s
ffmpeg -v error -y -ss 28.16 -i ../原版视频.mp4 -frames:v 480 "$S/r1/all/f%04d.png"
cd tools/blender/solve
$PY track_archive.py $S/r1/all $S/r1/track.json
$PY track_archive_rect.py $S/r1/all $S/r1/track_rect.json
$PY write_archive_act.py $S/r1/track.json $S/r1/track_rect.json
cd ../../..
"$GODOT" --path "$ROOT" res://lab/lab.tscn -- --shot=archive_act --node.Timeline:sequence_dir=<序列目录>
$PY tools/blender/solve/motion_vs.py <原片帧 f001=28.2> <序列目录> captures/archive/r1_vs.mp4 --t0 28.2 --sheet captures/archive/r1_sheet.jpg --sheet-times 28.48,29.6,31.0,...
```

## 补：标签瞬间消失（2026-11-08）

用户看片指出 35–36 s 左上角的标签是瞬间消失的。盒壳溶解用的是 `GeometryInstance3D.transparency`，它只给着色器的 ALPHA 一个默认值；标签（`cassette_label.gdshader`）和浮雕字（`cassette_letter.gdshader`）自己写 ALPHA，所以溶解对它们无效，满格撑到最后一帧再被藏掉。

- 修法：这两个着色器加可选的实例参数 `shell_dissolve`（默认 0，别的镜头不受影响），`ArchiveCassette.set_shell_dissolve` 同时送进去。溶解时刻按原片改成 35.88 起、0.36 s（原片 36.20 标签还剩一点，36.24 没了；旧的 35.8–36.14 早了约 0.1 s）。
- 验证：35.6–36.4 s 逐帧和原片比，盒壳米色（R−B）每帧差 1.2 以内，标签 36.00 起变淡、36.24 没了，和原片一致；35.8 以前、36.24 以后和旧序列平均差 0.5 以下。全片序列和对比视频没重渲。
