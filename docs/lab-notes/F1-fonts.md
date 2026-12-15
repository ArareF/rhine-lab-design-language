# F1 换开源字体

2026-11-07。粗版走完后的第一步细修。把平面层的系统字体占位换成进项目的开源字体，每个字样重新量宽度。

## 字体

都放在 `addons/vitrine/fonts/`，来源是 Google Fonts 官方仓库（`google/fonts` 的 `ofl/`），协议 SIL OFL 1.1，协议原文放在同目录。文件只改了文件名，字体本身没动，所以不碰保留字体名条款。

| 文件 | 替换 | 对应原片 | 选它的理由 |
|---|---|---|---|
| `Arimo-VF.ttf` | `FONT_SANS`（Arial） | Helvetica 系 | 字宽和 Arial 相同，字标、页脚的版面基本不用动 |
| `Montserrat-VF.ttf` | `FONT_CONSOLE`（Segoe UI 拉宽） | 几何无衬线（像 Gotham） | 开源里最接近的几何宽体，差距最明显的就是这一档 |
| `NotoSansTC-VF.ttf` | `FONT_CJK`（微软正黑） | 思源黑体繁中 | 同一套字形 |

都是可变字体，字重走 `wght` 轴。

后来加的（2026-11-24，用户定）：`NotoSansSC-VF.ttf`（`FONT_CJK_SC`），同一个来源和协议。它只排在 `FONT_FALLBACKS` 的最后补字：中文照旧先用 Noto Sans TC，它没有的简体字才用这一套，所以片子的画面不变。

## 方案

只改 `VtTokens`：

1. `FONT_SANS / FONT_CONSOLE / FONT_CJK` 从字体族名换成字体文件路径。`TEXT_STYLES` 里的 `family` 引用不变。
2. `text_font()` 用 `FontFile`（`load` 导入的资源）做底，字重走 `FontVariation.variation_opentype` 的 `wght`；`hinting` 仍然是 none；字距和拉伸仍然在外面的 `FontVariation` 上。
3. 缺字退回：拉丁字体缺的字（已知 `DIαBOLIC` 的 α，Montserrat 可能没有希腊字母）走 `fallbacks`，先 Arimo 再 Noto Sans TC。先用 `Font.has_char` 查全片实际用到的字符，把缺的列出来。
4. 每个字样重量总宽：`stretch`、`spacing` 是给窄的占位字体凑的，换成 Montserrat 以后大多要收回来。**目标是和原片的总宽、基线对上**；不要为了凑宽度把字形拉变形，`stretch` 尽量回到 1.0 附近。

## 约束

- 不改组件接口，不改文案，不改版面位置常量（除非某行换字体后确实要改，并记下来）。
- 库里不放品牌字样，不引用 `assets/local`。
- 不改 `project.godot`。不下载任何东西。不硬删文件，要删的移回收站（`Recycle-Bin` 或同等方式，不用 `rm`）。
- 不动用户开着的 Blender（PID 18192）和 Godot 编辑器（PID 43908）。
- 只改字体，不碰 3D、材质、光照、时间表。

## 验收

- 每幕至少一张和原片并排的图（字最多的时刻），确认字形、总宽、基线。必看：24.5s 控制台字、开场 `WELCOME TO`、创始人名牌、一科的面板小字、无限环标注、暗色 `DIαBOLIC`、`C-023`、字幕（含斜体的载入中）。
- 字样清单和量到的总宽记在这份文档下面，更新 `docs/DESIGN.md`「排版与平面层」的占位表，更新 `THIRD_PARTY_NOTICES.md`、`docs/PV-MAP.md` 相关行。
- 3D 部分不变：回归时只看平面层以外的区域，差异应该在颗粒水平（低通 σ6 约 0.025，`panel` 约 0.07）。
- 全片 `--full=0` 不用跑，主会话最后统一跑。冷启动字体加载和帧率各量一次：字形光栅化有没有造成换幕卡顿。

## 结果（2026-11-07）

三个字体都接上了，`text_font()` 按任务书的方案改：`FontFile` 做底，字重走 `wght`，`hinting` 关，字距、拉伸、加粗在 `FontVariation` 上。多加了一条任务书没写的：`allow_system_fallback` 关掉，缺字不会因机器不同长得不一样。退回字体同样带字样的字重、字距、拉伸。

总览图 `captures/fonts/f1_sheet.jpg`（1920×12820，每项上原片下我们，覆盖七幕和验收里的必看项）。

### 缺字

用 `Font.has_char` 查了 `lab/`、`addons/vitrine/` 字符串字面量里的 543 个字符（靠正则从源码抽的，不是运行时收集）：

| 字体 | 缺什么 | 处理 |
|---|---|---|
| Montserrat | 拉丁字符里只缺 `α`，用在 `DIαBOLIC` | 走退回到 Arimo，画面确认显示出来了 |
| Arimo | 拉丁字符不缺（中文本来不用它） | |
| Noto Sans TC | `关图对导层带帧录摆数时热环约线质载键镜项预`，全是实验室调试 HUD 的简体字 | 片子里不用，HUD 也不走 `VtTokens`，不处理 |

### 字样清单

字距单位 px。`dark_callout` 现在没有地方用，只把字距和拉伸收回来了，没对原片。

| 字样 | 字体 | 字重 | 字号 | 字距 | 拉伸 | 占位时（字号/字距/拉伸） |
|---|---|---|---|---|---|---|
| wordmark_title | Arimo | 700 | 48 | 1 | 1.0 | 48/1/1.0 |
| wordmark_line | Arimo | 400 | 20 | 0 | 1.0 | 20/0/1.0 |
| wordmark_sub | Arimo | 400 | 36 | 2 | 1.0 | 36/2/1.0 |
| wordmark_sub_bold | Arimo | 700 | 36 | 2 | 1.03 | 36/2/1.03 |
| footer | Arimo | 400 | 18 | 0 | 1.0 | 18/0/1.0 |
| footer_bold | Arimo | 700 | 18 | 1 | 1.0 | 18/1/1.0 |
| console | Montserrat | 700 | 28 | -1 | 1.0 | 28/1/1.04 |
| console_wide | Montserrat | 700 | 28 | 0 | 1.0 | 28/2/1.1 |
| console_narrow | Montserrat | 700 | 23 | -1 | 1.0 | 23/0/1.0 |
| caption | Noto | 700 | 25 | 0 | 1.0 | 25/0/1.0，加粗 0.25 |
| caption_italic | Noto | 700 | 25 | 0 | 1.0，斜 0.2 | 25/0/1.0，加粗 0.25 |
| console_light | Montserrat | 400 | 21 | -1 | 1.0 | 21/1/1.04 |
| console_light_large | Montserrat | 400 | 23 | -1 | 1.0 | 24/0/1.04 |
| headline | Montserrat | 700 | 58 | -2 | 1.0 | 58/2/1.04 |
| headline_light | Montserrat | 600 | 52 | -3 | 1.0 | 字重 400，54/0/1.04 |
| headline_sub | Montserrat | 600 | 36 | 0 | 1.0 | 字重 700，35/3/1.04 |
| mark_caption | Arimo | 700 | 15 | 21 | 1.0 | 15/21/1.0 |
| chip | Montserrat | 700 | 15 | 0 | 1.0 | 15/0/1.04 |
| chip_micro | Montserrat | 700 | 7 | 0 | 1.0 | 8/0/1.04 |
| micro | Montserrat | 700 | 3 | 1 | 1.0 | 7/1/1.04 |
| status | Montserrat | 700 | 19 | -1 | 1.0 | 19/0/1.04 |
| tab | Montserrat | 500 | 26 | -1 | 1.0 | 字重 400，26/0/1.04 |
| name | Montserrat | 700 | 52 | 0 | 1.0 | 52/0/1.04 |
| tag_name | Montserrat | 700 | 52 | -4 | 1.0 | 新增（名牌的大名字） |
| role | Montserrat | 500 | 23 | 0 | 1.0 | 字重 400，23/0/1.04 |
| tag_role | Montserrat | 500 | 23 | -1 | 1.0 | 新增（名牌的身份行） |
| degree | Montserrat | 500 | 17 | 0 | 1.0 | 字重 400，18/0/1.04 |
| degree_bold | Montserrat | 700 | 17 | 0 | 1.0 | 18/0/1.04 |
| mark_micro | Arimo | 700 | 7 | 5 | 1.0 | 7/5/1.0 |
| ghost_letter | Arimo | 700 | 38 | 0 | 1.0 | 38/0/1.0 |
| dark_wordmark_*、dark_footer* | Arimo | 同亮色 | 同亮色 | 同亮色 | 同亮色 | 没变 |
| dark_label | Arimo | 400 | 22 | 0 | 1.0 | 22/0/1.0 |
| dark_file | Arimo | 400 | 17 | 0 | 1.0 | 17/0/1.0 |
| dark_status | Arimo | 400 | 21 | 0 | 1.0 | 21/0/1.0 |
| dark_headline | Montserrat | 650 | 118 | 5 | 1.0 | 字重 700，118/0/1.25 |
| dark_headline_mid | Montserrat | 600 | 72 | -1 | 1.0 | 72/0/1.2 |
| dark_no | Montserrat | 700 | 36 | -1 | 1.0 | 34/0/1.1 |
| dark_number | Montserrat | 700 | 56 | 0 | 1.0 | 56/0/1.2 |
| dark_tag | Montserrat | 400 | 31 | 0 | 1.0 | 31/0/1.1 |
| dark_tag_sub | Montserrat | 400 | 24 | 0 | 1.0 | 24/0/1.08 |
| dark_callout | Montserrat | 700 | 32 | 0 | 1.0 | 32/1/1.06 |
| dark_serif_note | Arimo | 400 | 20 | 0 | 1.0 | 20/1/1.0 |
| dark_scale | Arimo | 400 | 12 | 0 | 1.0 | 12/0/1.0 |
| dark_chip | Montserrat | 700 | 34 | 2 | 1.0 | Arimo，34/4/1.04，加粗 0.3 |
| dark_thin_bar | Montserrat | 400 | 33 | -2 | 1.0 | 33/0/1.06 |
| dark_warning | Arimo | 400 | 51 | 0 | 1.0 | 53/0/1.0 |
| dark_log | Arimo | 400 | 14 | 0 | 1.0 | 15/0/1.0 |
| photo_title | Montserrat | 700 | 30 | -1 | 1.0 | 31/0/1.1 |
| photo_note | Montserrat | 700 | 28 | -1 | 1.0 | 29/0/1.0 |
| callout_chip | Montserrat | 700 | 13 | 0 | 1.0 | 13/0/1.04 |
| callout_title | Montserrat | 700 | 28 | -1 | 1.0 | 29/-1/1.08 |
| callout_body | Montserrat | 500 | 12 | 0 | 1.0 | 字重 400，14/0/1.04 |
| value_bar | Montserrat | 600 | 16 | 0 | 1.0 | 16/1/1.04 |

### 量到的总宽和基线

方法：同一帧、同一搜索框里，原片和我们各取墨迹 bbox（阈值是背景到墨色的一半）。差 = 我们 − 原片，单位 px。斜放的面板字先按斜率摆平再量。视频压缩会把原片的字糊宽 1px 左右，所以 ±2 以内当对上。

| 幕 | 行（帧） | 原片宽 | 我们宽 | 差 | 基线差 |
|---|---|---|---|---|---|
| 开场 | `ACCESS PERMISSION REQUIRED`（1.8） | 323 | 323 | 0 | 0 |
| 开场 | `ID CONFIRMED : JOYCE`（7.0，打字中，字数相同） | 238 | 228 | -10 | -1 |
| 开场 | `REQUEST RECEIVED`（9.6） | 202 | 199 | -3 | 0 |
| 开场 | `START PROCESSING..`（12.0） | 212 | 203 | -9 | -2 |
| 开场 | `PERMISSION AUTHORIZED`（15.4） | 319 | 325 | +6 | 框里混进了圆环，没读数 |
| 开场 | `WELCOME TO`（19.6） | 398 | 402 | +4 | 0 |
| 开场 | `RHINE LAB.LLC.`（19.6） | 380 | 377 | -3 | +1 |
| 开场 | `INTERNAL DATABASE`（19.6） | 397 | 398 | +1 | -1 |
| 串联段 | `SELECTING FILES...`（24.2） | 257 | 255 | -2 | 0 |
| 串联段 | `FILE NUMBER: X-001`（25.5） | 303 | 293 | -10 | 0 |
| 档案 | `CONFIDENTIALITY:`（30.4） | 205 | 208 | +3 | +1 |
| 档案 | `BUSINESS USE`（30.4） | 154 | 161 | +7 | +1 |
| 字幕 | `該實驗室…焚毀`（276） | 523 | 523 | 0 | 0 |
| 字幕 | `編號:C-023`（250.5） | 129 | 124 | -5 | +1 |
| 字幕斜体 | `海頓製藥一號實驗室`（243） | 225 | 223 | -2 | +1 |
| 字幕斜体 | `已退出系統`（305.5） | 123 | 122 | -1 | +1 |
| 索引创始人 | `SECTION`（75） | 104 | 107 | +3 | -1 |
| 索引创始人 | `CO-FOUNDER/CONTROL`（75） | 274 | 269 | -5 | +1 |
| 索引创始人 | `KRISTEN WRIGHT`（75） | 423 | 419 | -4 | +1 |
| 索引创始人 | `PHD IN PARTICLE PHYSICS`（75） | 229 | 232 | +3 | +1 |
| 一科 | `STRUCTURAL SECTION` 状态行（111） | 207 | 206 | -1 | 0 |
| 一科 | `STRUCTURAL STUDIES`（98） | 344 | 349 | +5 | 0 |
| 一科 | `AHRENS PARVIS`（111） | 464 | 463 | -1 | -1 |
| 一科 | `PERSONAL INFORMATION LOADED`（111） | 300 | 299 | -1 | |
| 一科 | `■ STRU-001`（111） | 113 | 112 | -1 | 0 |
| 一科 | `CAPRINAE`（111） | 109 | 108 | -1 | +2 |
| NRG | `ORIGINIUM`（118.5） | 266 | 265 | -1 | +1 |
| ORIG | `ORIGINIUM`（144） | 413 | 419 | +6 | 0 |
| ORIG | `PRINICPLES & APPLICATION`（144） | 265 | 265 | 0 | 0 |
| ORIG | `DOROTHY FRANKS`（158.5） | 520 | 523 | +3 | |
| ECO | `ENVIRONMENT`（168） | 300 | 305 | +5 | |
| ECO | `MUELSYSE`（179） | 268 | 270 | +2 | |
| SCIEN | `SCIENTIFIC INVESTIGATION SECTION`（188） | 218 | 218 | 0 | |
| 无限环 | `BUSINESS SECTION`（220） | 263 | 268 | +5 | +1 |
| 无限环 | `ENGINEERING SECTION`（220） | 325 | 321 | -4 | -1 |
| 无限环 | `HUMAN RESOURCES`（220） | 282 | 287 | +5 | -1 |
| 无限环 | `INVESTIGATION SECTION`（220） | 346 | 343 | -3 | -1 |
| 无限环 | `MECHANICAL DESIGN…EQUIPMENT`（220） | 363 | 364 | +1 | +1 |
| 无限环 | `SERVICES SECT.`（220） | 109 | 106 | -3 | -1 |
| 无限环 | `RHINE LAB.LLC.` 长条（220） | 129 | 127 | -2 | -1 |
| 暗色 | `LAB-1 OF HAYDN PHARMACEUTICALS`（243） | 436 | 437 | +1 | 0 |
| 暗色 | `PROCESSING`（247） | 137 | 137 | 0 | -1 |
| 暗色 | `FILE NUMBER: C-023`（258.5） | 154 | 168 | +14 | 0 |
| 暗色 | `CONFIDENTIALITY: HIGHLY CONFIDENTIAL`（258.5） | 315 | 317 | +2 | -1 |
| 暗色 | `HAYDN PHARMACEUTICALS`（262） | 416 | 418 | +2 | -1 |
| 暗色 | `INVESTED BY RHINE LAB, LLC.`（267） | 405 | 411 | +6 | 0 |
| 暗色 | `NO.`（276） | 62 | 62 | 0 | 0 |
| 暗色 | `C-023`（276） | 170 | 162 | -8 | 0 |
| 暗色 | `CONFIDENTIAL`（290） | 555 | 552 | -3 | |
| 暗色 | `RHINE LAB.LLC.` 框（296） | 302 | 302 | 0 | -1 |
| 暗色 | `TRANSFERRED THE SUBJECT`（296） | 444 | 446 | +2 | 0 |
| 暗色 | `WARNING`（305.5） | 238 | 240 | +2 | -1 |
| 暗色 | `ILLICIT ACCESS DETECTED`（305.5） | 185 | 184 | -1 | 0 |
| 字标 | `RHINE LAB`（220） | 264 | 263 | -1 | 0 |
| 字标 | `SYNTHESIZE INFORMATION`（220） | 265 | 267 | +2 | 0 |
| 字标 | `ANALYSIS`（220） | 186 | 185 | -1 | -1 |
| 页脚 | `POWERED BY RHINE LAB`（220） | 237 | 234 | -3 | 0 |

**目测、没有读数的**：`DIαBOLIC`、`CRISIS`（275.2，版面有噪点条和碎片，框出不来；右端差约 3–6px）；`FERDINAND CLOONEY`（框量失败，图上和原片差约 2px）；左栏小字（太小）。

**量的数不可信、已从上表去掉的**：`PUBLIC AFFAIRS…`、`LAB-1`、`DIRECTOR`，框里混进了引线、背景或条边，只在总览图上目测过。

### 除了 `tokens.gd`，还改了什么

| 文件 | 改动 | 为什么 |
|---|---|---|
| `addons/vitrine/components/name_tag.gd` | 大名字、身份行改用新字样 `tag_name`、`tag_role`，接口不变 | 字距是绝对像素。`name`、`role` 还被面板上 12–100 号的字共用，名牌要的 -4 不能放在它们上面 |
| `addons/vitrine/components/tag_chip.gd` | `BASELINE_RATIO` 0.72 → 0.85 | 小标签的字高出黑条上沿，占位时就这样，这次顺着基线一起对了。影响所有 `VtTagChip`，现在只有左栏在用 |
| `lab/departments/{stru,nrg,orig,eco,scien}.gd` | 约 60 条文字的字号、拉伸，见下 | 这些数是给占位字体凑的 |
| `lab/flat/opening_layer.gd` | `COMPANY_TEXT_POSITION.y` 520 → 517，`DATABASE_BASELINE.y` 567 → 569，`AUTH_TRACKING_KEYS` 每格减 0.5 | 前两个基线本来差 3–4px；字距动画的数是按占位字体量的 |
| `lab/flat/dark_layer.gd` | `DIABOLIC_POSITION`、`CRISIS_POSITION` x 166 → 174；`NOTE_POSITION` y 518 → 521；`NO_POSITION_A/C`、`NUMBER_POSITION_A/C` 的 y 各 +1 到 +2 | 去掉 1.25 倍拉伸后左边距变了；其余基线本来就差 1–3px |
| `VtTokens.CAPTION_ANCHOR` | x 965 → 961 | Noto 的字比占位靠右约 4px，所有字幕左右都偏 |

**面板文字的规律**：大多数 `stretch` 收回 1.0，字号乘回去（`RHINE LAB.LLC.` 20 → 24、`ORIGINIUM` 44×1.28 → 56、`DIRECTOR` 22 → 25、`RACE/HEIGHT/POB` +2）。**留着拉伸的有 5 组，是量出来原片确实更宽**：`ENVIRONMENT` 37×1.22、`MUELSYSE` 46×1.2、`FERDINAND CLOONEY` 47×1.07、`DOROTHY FRANKS` 52×1.07、`STRUCTURAL` 那块 52×1.12（字样从 `name` 改成 `role`，原片笔画更细）；另外 `■ XXX-001` 是 24×1.1，原片那组字更宽。字高、总宽都和原片对过，单靠加大字号字会太高。

### 没做到、差距

1. **`-` 太短**：原片是长横，Montserrat 的连字符短约 7–10px。`FILE NUMBER: X-001` 差 -10、`C-023` 差 -8、-9 主要是它。Montserrat 的短破折号 `–` 长度接近，但那是改文案，没动。
2. **`0` 没有斜杠**：原片 `STRU-001` 这组是带斜杠的 0，字母也更宽；`■` 比 Montserrat 的大。总宽靠拉伸对上了，字形没对上。`ORIG-001` 仍然窄约 16px（目测）。
3. **`α` 偏小**：原片的 α 接近大写高度，Arimo 的只有小写高度。总宽靠字距补了。
4. **显微镜那行原片是衬线体**：项目里没有衬线字体，`dark_serif_note` 仍是 Arimo，总宽差 -12，字形不一样。这行原片还带故障。
5. **字距只能取整数**：一档就是（字数 − 1）px，所以有几行差得比别的大：`BUSINESS USE` +7、`ID CONFIRMED` -10、`START PROCESSING` -9、`INVESTED BY` +6。同一个字样的不同文字没法各调各的。
6. **`FILE NUMBER: C-023` 宽 14px（9%）**：Arimo 和 Arial 同宽，占位时也一样。同框另外两行差 5px 内，不知道原片这一行为什么窄。
7. **面板上的小字比原片细一点**：`role` 已从 400 提到 500，3D 版面上采样以后还是略淡。没有再加。

### 回归

3D 不变，差异在颗粒水平。旧字体基线和新字体同一帧比，只看平面层以外的矩形，低通 σ6：

| 镜头 | 区域 | 均值 | 最大 |
|---|---|---|---|
| `array` | 全画面 | 0.025 | 0.171 |
| `panel` | 全画面 | 0.073 | 0.426 |
| `opening_act` 22.7 | 阵列 | 0.024 | 0.124 |
| `archive_act` 40 | 爆炸图 | 0.024 | 0.138 |
| `index_founder_act` 75 | 卡片 | 0.026 | 0.101 |
| `department_act` 98 | 卡片 | 0.024 | 0.127 |
| `infinity_act` 220 | 环右半 | 0.024 | 0.105 |
| `dark_act` 296 | 双环 | 0.023 | 0.147 |
| `array_motion_flat` 25.5、`dark_act` 255 | 3D 和暗底 | 0.000 | 0.000 |

印在 3D 面板上的字会跟着变，这是预期内的，不算回归，所以面板区域没有比。`lab/tests/flat_probe.tscn` 跑完退出码 0，没有报错输出。

### 冷启动和帧率

字体加载（`load` 三个文件，含 Noto 的解压）：Arimo 2.9 ms、Montserrat 6.5 ms、Noto Sans TC 39.7 ms，合计 78.5 ms。

一条全新字幕第一次光栅化（描边三层加实心）：新字体 21 字 15.0 ms、29 字 24.3 ms；旧的系统字体 21 字 8.2 ms、29 字 39.1 ms。两边是同一量级。第二次画 0.04 ms。

实时帧率（`--full_measure=1`，关垂直同步，1920×1080，RTX 4060 Ti，编辑器和 Blender 开着，GPU 没有独占）：

| 段 | 加载 + 预热（旧 → 新） | 平均 fps（旧 → 新） | 换幕最差帧 ms（旧 → 新） | 除第一帧外最差 ms（旧 → 新） | 第一帧 ms（旧 → 新） |
|---|---|---|---|---|---|
| 16–30 | 8.2+1.9 → 7.7+1.8 s | 451 → 439 | 2.8、2.8 → 2.6、2.2 | 8.0 → 7.5 | 17.5 → 23.4 |
| 86–104 | 1.2+5.3 → 1.2+5.4 s | 298 → 293 | 3.9 → 4.2 | 9.0 → 9.0 | 13.0 → 21.9 |
| 239–256 | 0.7+3.8 → 0.8+3.8 s | 751 → 748 | 1.9 → 1.9 | 8.6 → 4.8 | 17.1 → 13.1 |

结论：换幕和字幕切换处没有卡顿，这三段播放中间最差帧都在 10 ms 内。每段第一帧 13–23 ms，新旧都有，差别在两边的波动范围内，没有单独查原因。**这三段合计 49 秒，不是全片**，全片留给主会话。直接跑单个镜头没有预热，新字第一次出现会有上面那 15–24 ms。

### 复现

```
"$GODOT" --headless --path "$ROOT" --import                                  # 新字体第一次要导入，.import 留在 fonts/ 旁边
"$GODOT" --path "$ROOT" res://lab/lab.tscn -- --shot=<镜头> --node.Timeline:freeze_time=<秒> --capture=<绝对路径> --frames=6
"$GODOT" --path "$ROOT" res://lab/lab.tscn -- --full=86 --full_to=104 --full_measure=1 --full_log=<路径>
```

量字、拼图的脚本是一次性的，没有进项目。

### 验收后补的一条：长横

Montserrat 的 `-` 比原片短 7–10px，主会话验收时把控制台字和 `LAB-1` 那行的 `-` 换成了 `–`（U+2013）：`FILE NUMBER: X–001`、`LAB–1 OF HAYDN…`、`LAB–1`、`C–023`、`CO–FOUNDER/CONTROL`、面板的 `■ XXX–001`。字幕和 `FILE NUMBER: C-023`（Arimo）原片就是短横，没换。上面表里的宽度是换之前量的，换完抽看了 25.5、75、243、276s，长横和原片对得上，总宽没有重新逐行量。
