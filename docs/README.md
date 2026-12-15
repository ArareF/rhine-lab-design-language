# 文档索引

| 文档 | 内容 |
|---|---|
| [PLAN.md](PLAN.md) | 已对齐的决策、路线图、当前进度 |
| [PV-MAP.md](PV-MAP.md) | 原片分幕、金帧清单、元件清单 |
| [DESIGN.md](DESIGN.md) | 设计语言规范：材质、光、颜色、排版、动效 |
| [GLASS.md](GLASS.md) | 玻璃渲染的技术方案和实验记录 |
| [LIBRARY.md](LIBRARY.md) | 元件库标准化：什么留在库里、回归办法、库的现状、约定、等用户定的事、还在的缺口 |
| [lab-notes/S1-split.md](lab-notes/S1-split.md) | S1 分家：59 个材质的归类、搬了什么、改了哪些引用 |
| [lab-notes/S2-layout.md](lab-notes/S2-layout.md) | S2 版面收回组件：65 个常量的去向、网格地面配方 |
| [lab-notes/S3-stage-gallery.md](lab-notes/S3-stage-gallery.md) | S3 通用舞台、插件入口、展示场景：舞台的设计、十二页怎么搭的、每个配方的前提、补的颜色属性 |
| [lab-notes/S4-tempo.md](lab-notes/S4-tempo.md) | S4 交互节奏：主任卡由谁驱动、两种节奏的实测秒数、`keys` 的修法、一次触发一份编排 |
| [lab-notes/cassette-model.md](lab-notes/cassette-model.md) | 专辑盒 Blender 重建：结构、实测尺寸、主光方向、盒厚复核 |
| [lab-notes/cassette-godot.md](lab-notes/cassette-godot.md) | 专辑盒接回 Godot：方案、参数、剩余差距 |
| [lab-notes/cassette-bake.md](lab-notes/cassette-bake.md) | 专辑盒烘焙光照：把 Cycles 的光烘到贴图带回 Godot |
| [lab-notes/array-0024.md](lab-notes/array-0024.md) | 解算 0:24 和相机路径：同一个阵列，相机动多少，一套烘焙能撑多远。阶段 B：`array` 镜头改读 24.0 的烘焙光 |
| [lab-notes/cassette-recipe7.md](lab-notes/cassette-recipe7.md) | 配方第七轮：整块发光的导光盒、盒面刻线透出来（白玉纹） |
| [lab-notes/array-motion.md](lab-notes/array-motion.md) | 动画：23.84–28.2s 连续镜头 `array_motion`：相机、阵列变形、抽出盒升起，光跟着走 |
| [lab-notes/R0-foundation.md](lab-notes/R0-foundation.md) | R0 地基：设计常量、平面层组件、双节奏动效，23.84–28.2s 平面层的实测和验收 |
| [lab-notes/R1-archive.md](lab-notes/R1-archive.md) | R1 档案幕收尾：28.2–46.36s 的分镜、`archive_act` 镜头、网格爆炸图、验收 |
| [lab-notes/R2-opening.md](lab-notes/R2-opening.md) | R2 开场：0–23.84s 的分镜、`opening_act` 镜头、Logo 笔画、授权圆环、阵列波浪、验收 |
| [lab-notes/R3-index-founder.md](lab-notes/R3-index-founder.md) | R3 科室索引和创始人：53.48–88.4s 的分镜、`index_founder_act` 镜头、卡片链、验收 |
| [lab-notes/R4-departments.md](lab-notes/R4-departments.md) | R4 科室档案：五科共用的模板（数据驱动）、STRU 和 NRG（88.4–139.52s）的分镜、`department_act` 镜头、多科共用时钟、板子的打光、后面三科怎么套、验收 |
| [lab-notes/R4-eco.md](lab-notes/R4-eco.md) | R4c 第四科 ECO：161.52–182.08s 的分镜、水花（透明液体）怎么做、衔接值、验收 |
| [lab-notes/R4-orig.md](lab-notes/R4-orig.md) | R4c 第三科 ORIG（139.56–161.52s）：分镜、源石（程序碎晶、真受光）、夹层印刷、验收 |
| [lab-notes/R4-scien.md](lab-notes/R4-scien.md) | R4c 第五科 SCIEN（182.08–202.84s）：分镜、地形图（贴在面板上的假地面，单应矩阵加转角）、最后一帧的状态（叠化留给串联）、验收 |
| [lab-notes/R5-infinity.md](lab-notes/R5-infinity.md) | R5 无限环和大 Logo：202.84–239.52s 的分镜、`infinity_act` 镜头、真受光的树脂板、引线标注、大 Logo、RGB 故障、验收 |
| [lab-notes/R7-chain.md](lab-notes/R7-chain.md) | R7 串联：全片运行命令、`FilmChain`（播放表、每幕一张视口、预热）、接缝、叠化、实时帧率、切镜头探针、技术债合并的结论 |
| [lab-notes/R6-dark.md](lab-notes/R6-dark.md) | R6 暗色档案和退出：239.52–308.6s 的分镜、`dark_act` 镜头、暗色模式的配方、素材怎么抠、验收 |
| [lab-notes/R8-final-bake.md](lab-notes/R8-final-bake.md) | R8 正式烘焙：全片快速烘焙产物清单、正式参数、耗时、快速版对正式版的验收、整片重渲和对比视频、切回快速版的方法 |
| [lab-notes/F1-fonts.md](lab-notes/F1-fonts.md) | F1 换开源字体：字体方案、缺字、每个字样和原片比的总宽基线、平面层改了哪些常量、冷启动和帧率、剩余差距 |
| [lab-notes/F2-card-light.md](lab-notes/F2-card-light.md) | F2 卡片统一受光：创始人、五科的卡片链换成真受光（共用散射模型、厚度和侧面、卡片灯）、和原片比的量化、回归、帧率、剩余差距 |
| [lab-notes/F3-infinity-motion.md](lab-notes/F3-infinity-motion.md) | F3 无限环的镜头和 ∞ 的运动：现状和原片的差距、方案、验收指标、结果 |
| [lab-notes/F4-full-diff.md](lab-notes/F4-full-diff.md) | F4 整片差异排查：逐帧比运动差，找漏做的 UI 动画和元素，出事件清单 |
| [lab-notes/F5-missing-animations.md](lab-notes/F5-missing-animations.md) | F5 补漏做的 UI 动画和元素：F4 清单里的 8 条（左栏黑条连闪、DIRECTOR 连闪、卡片链退场、右缘箭头、ECO 波纹、NRG 小玻璃片、开场 Logo 缺口）、验收 |
| [lab-notes/F6-molecule-refraction.md](lab-notes/F6-molecule-refraction.md) | F6 分子的折射：STRU 段分子取不到身后透明层的问题、背景图方案、验收 |
| [lab-notes/F7-molecule-liquid.md](lab-notes/F7-molecule-liquid.md) | F7 分子的液体质感：原片球的结构（薄壳、液体、气泡、颈部环纹）、方案、验收 |
| [lab-notes/F8-molecule-studio.md](lab-notes/F8-molecule-studio.md) | F8 分子的影棚：原片分子的棚光、折射来源、投影、颈上的折射环；方案 B 的实现（透射查影棚、液体受影棚、接影面投影、厚壁圆柱折射）和结果 |
