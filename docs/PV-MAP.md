# 原片地图

原片：`../原版视频.mp4`（项目目录的上一级），308 秒，1920×1080，25fps。

## 分幕

| 时间 | 幕 | 主要元素 |
|---|---|---|
| 0:00–0:20 | 开场 | 白底水印、逐字输入、Logo 笔画、身份确认、授权圆环、WELCOME 黑条扫过。分镜见 `lab-notes/R2-opening.md`（20.84s 起是阵列铺开，一路接到 23.84s） |
| 0:20–0:46 | 档案阵列与解密 | 磨砂树脂阵列波浪、抽取升起、对角解密线、磨砂→清晰、内部双环、网格爆炸图。28.2–46.36s 的分镜见 `lab-notes/R1-archive.md`（一个连续镜头，46.36s 才切玻璃走廊） |
| 0:46–0:52 | 玻璃走廊 | 玻璃建筑内景（不算 UI，最后再定做不做） |
| 0:53.48–1:06.64 | 科室索引 | 浮动黑白方块、科室字标、X 形对角线。走廊硬切到撑满全屏的黑方块（53.48），分镜见 `lab-notes/R3-index-founder.md` |
| 1:06.64–1:28.4 | 创始人 | 剪影、CO-FOUNDER 标签、左侧玻璃卡片螺旋 |
| 1:28.4–3:22 | 五个科室档案 | 倾斜多层玻璃面板 + 3D 物体（分子、太阳球、源石、水花、地形图）+ 主任卡。STRU 88.4–115.32（26.8s），NRG 115.36–139.52（24.2s），ORIG 从 139.56 起（方块进场），ORIG、ECO、SCIEN 同样的结构，SCIEN 182.08 起，约 201.1–202.84 和无限环叠化（`lab-notes/R4-scien.md`）。分镜和模板见 `lab-notes/R4-departments.md` |
| 3:22.84–3:51.4 | 无限环 | 卡片穿行（SCIEN 叠化 200.96–202.6，量的字标对比度，R7；相机沿带子飞，F3 量的）、无限环组织架构、引线标注。分镜见 `lab-notes/R5-infinity.md`，运动见 `lab-notes/F3-infinity-motion.md` |
| 3:51.4–3:59.52 | 大 Logo | 白色 Logo、缺口沿路径走两圈、故障转场；239.52 硬切全黑 |
| 3:59.52–5:00.44 | 暗色机密档案 | 黑底圆环（反相闪）、PROCESSING、C-023 文件框、实拍（259.36）、显微镜（269.36）、拼贴和红墨水（274.6）、暗色线框双环（291.48）。分镜见 `lab-notes/R6-dark.md` |
| 5:00.44–5:08.6 | 退出 | WARNING 框、权限拒绝、退出系统，307.04 收成白线，黑场到片尾 |

## 金帧

金帧是验收质感的基准：同样机位和构图下，叠在原片帧上对比。帧图由 `tools/extract_frames.sh` 生成到 `reference/frames/`。

| 文件 | 时间 | 用途 | 阶段 |
|---|---|---|---|
| `pv_0024.png` | 0:24.0 | V 形槽、发光列 k=−1、盒子之间的标签暗条（`array` 镜头，烘焙光） | P0 |
| `pv_0026.png` | 0:26.0 | 抽出盒和 V 形阵列：端面、通透感、屏幕淡出 | P0 |
| `pv_0031.png` | 0:31.0 | 磨砂盖板、对角解密线 | P0 |
| `pv_0033.png` | 0:33.0 | 清晰盖板、内部双环 | P0 |
| `pv_0138.png` | 1:38.0 | 倾斜玻璃面板、分子、标签条 | P0 |

## 元件清单

状态：`—` 未开始，`实验` 在实验室验证中，`入库` 已进 `addons/vitrine/`。

| 类别 | 元件 | 状态 |
|---|---|---|
| 材质 | 磨砂树脂（阵列、卡片） | 入库 |
| 材质 | 透光树脂板（`resin_plate`，真受背光：解析厚度、穿层衰减、前向散射） | 入库 |
| 材质 | 不受光的纯色面（`flat_gap`，带沿路径的缺口）、小玻璃珠（`resin_bead`） | 入库 |
| 材质 | 磨砂↔清晰玻璃盖板（含揭示过渡） | 着色器入库（`glass_cover.gdshader`，待统一调色管线）；跟档案盒模型走的配方在 `lab/materials/`（`glass_cover`、`glass_cover_act`）；不依赖那只模型的通用版在库里：`VtRevealCover` + `addons/vitrine/materials/reveal_cover.tres` |
| 材质 | 厚透明玻璃面板（倒角高光、蚀刻纹） | 入库（待改：厚度边暗线）；多层错位见 `VtGlassStack` |
| 材质 | 浅青色玻璃内片（`glass_pane`）、磨砂膜（`frost_film`）、清透玻璃珠（`glass_bead_clear`） | 入库 |
| 材质 | 半透明内构（双环、分子球） | 实验 |
| 材质 | 透明薄壳（`vein_shell`：太阳球，前后两层壳、细纹、放射花、轮廓折射，可出倒影） | 入库 |
| 材质 | 不透明碎晶（`shard_crystal`：源石，真受光的切面、缝隙的自发光，`shard_shadow` 软影、`shard_glint` 发光件） | 入库 |
| 材质 | 黑色颗粒方块 | — |
| 光与氛围 | 高调暖白影棚、面光逆光、暖雾、景深、光晕 | 入库（灯位和景深随镜头） |
| 光与氛围 | 暗色模式（黑底网格、线框、橙色） | 入库（`COLOR_DARK_*`、`STYLE_DARK_*`，`xray_shell_dark`、`grid_floor_dark`、`solid_orange_dark`） |
| 后期 | 颗粒、色散、暗角 | 入库 |
| 后期 | 转场径向运动模糊（`film_finish` 的 `zoom_blur`） | 入库 |
| 后期 | 定向运动模糊（`film_finish` 的 `directional_blur`，带清晰带） | 入库 |
| 后期 | RGB 故障（`film_finish` 的 `glitch_*`，平面层用 `VtGlitchGroup`） | 入库 |
| 排版 | 宽体无衬线大写、拉开的字距、反白排字 | 入库（`VtTokens` 字样，开源字体 Arimo、Montserrat、Noto Sans TC，见 `docs/lab-notes/F1-fonts.md`；反白排字未做） |
| 平面层 | 品牌字标、页脚、左侧竖轨与黄绿指示块、控制台小字、角标框、引线、字幕 | 入库（`VtWordmark`、`VtFooterMark`、`VtSideRail`、`VtFlatText`、`VtCornerMarks`、`VtLeadLine`） |
| 平面层 | 笔画图形、圆弧与轨道点、字距动画的字、黑条反白字、低频底色、双螺旋底纹、整块虚焦 | 入库（`VtStrokeMark`、`VtRingArc`、`VtTrackedText`、`VtSweepLabel`、`VtGradientBackdrop`、`VtHelixWatermark`、`VtDefocusGroup`）；Logo 路径只在本地 |
| 信息组件 | 反白/描边标签条 | 入库（`VtLabelStrip`，只有 `panel` 镜头用，3D 文字，字体由 `font` 属性外部传入，没传时是引擎默认字体，没接 `VtTokens`） |
| 信息组件 | 科室方块（`VtFloatTile`）、科室卡（同一个类，带标签和点）、人物名牌（`VtNameTag`）、小标签（`VtTagChip`）、点列（`VtDotPager`） | 入库（字标、照片都是占位槽） |
| 信息组件 | 引线标注（`VtLeadCallout`） | 入库 |
| 信息组件 | 方框条（`VtPrintBox`：标签条、名字条、INFO 板、进度条都用它）、斜线块（`VtHatchBlock`）、小圆环（`VtRingRow`）、左栏（`VtConsoleColumn`）、蜂窝底纹（`VtHexField`） | 入库 |
| 信息组件 | 进度条（两个 `VtPrintBox`）、暗色文件框（`VtFileBox`）、WARNING 框（`VtWarningBox`）、噪点条（`VtNoiseBar`） | 入库 |
| 后期 | 全屏故障层（`VtScreenGlitch`：切条、分离、拖影、扭曲、反相闪、收成横带） | 入库，和 RGB 故障（`glitch_*`）有重叠 |
| 3D 元件 | 3D 面上的版面（`VtPrintSheet`）、多层面板（`VtGlassStack`）、带印刷的玻璃片（`VtGlassPane`）、卡片链的传送带模式（`VtCardChain.build_conveyor`） | 入库 |
| 动效原语 | 逐字输入、文字切换、线条伸缩、淡入淡出、黑条扫过、闪烁 | 入库（`VtChoreography`，原片 / 交互两套节奏） |
| 动效原语 | 解密线（两端往中间长 `converge_line`、往中点收 `collapse_line`） | 入库（`VtChoreography`） |
| 动效原语 | 方块落定 `settle`、字标弹出 `pop_in` | 入库（`VtChoreography`） |
| 动效原语 | 关键帧 `keys`（笔画绘制、授权圆环都用它） | 入库（`VtChoreography`） |
| 动效原语 | 数字滚动、波浪传播、抽取升起、面板分层入场、焦点拉动 | —（波浪现在写在 `lab/opening_act_timeline.gd`，是镜头专用的） |
| 3D 主体 | 档案阵列、档案盒与双环、网格爆炸图、卡片螺旋、无限环、分子、太阳球（`lab/departments/object_sun.gd`）、源石（`lab/departments/object_orig.gd`）、水花（`lab/departments/object_eco.gd`）、地形图、暗色线框双环 | 实验（档案盒、阵列、分子、网格爆炸图的粗版 `lab/archive_exploded.gd`） |
| 3D 元件 | 回转网格、带子网格（`VtRevolveMesh`、`VtRibbonMesh`）；X 光壳（`xray_shell`）、透射片（`film_xray`）、网格地面（`grid_floor`）、显示值色块（`display_solid`） | 入库 |
| 图像槽 | 立绘、剪影（`VtImageSlot`，`cutout_halftone` 网点、运动模糊） | 入库（图只在本地） |
| 图像槽 | 拼贴、实拍照片、显微镜图（`VtImageSlot`、抽帧序列 `VtImageSequence`） | 入库（图只在本地 `assets/local/dark/`） |
| 背景 | 网格和十字星（`VtGridField`） | 入库 |
| 3D 元件 | 全屏底板（`VtScreenPlate`，3D 物体挡住、透出平面层）、卡片链粗版（`VtCardChain`，真受光的 `card_resin`：有厚度、露侧面，和 `resin_plate` 共用散射模型 `vt_resin_scatter`，见 `lab-notes/F2-card-light.md`） | 入库 |
| 3D 元件 | 卡片带（`VtCardRibbon`，真 3D 沿闭合路径排、拧，可叠两道波，从后往前排序）、平带子网格（`VtStrokeBandMesh`） | 入库 |
| 声音 | 打字声、玻璃碰撞声、电子提示音 | — |
