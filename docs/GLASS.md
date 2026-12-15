# 玻璃渲染技术方案（P0 交接文档）

目标：在 Godot 4.7 Forward+ 里实时做出原片的几种玻璃观感，RTX 4060 Ti 上 1920×1080 跑满 60 帧。验收以金帧为准（见 `PV-MAP.md`），颜色基准见 `DESIGN.md`。

## 1. 仿制版为什么失败（别重蹈）

参考仿制品 RhineLabUI（Three.js）的档案盒看起来像正面打光的白石膏块，代码层面有四个原因：

1. **衬板不透明**：每个档案盒里有一块不透明衬板（阵列里还是深棕色），磨砂盖板透过去只能看到这块板，所以读起来是实心块。
2. **只能透出背景，光透不进去**：屏幕空间透射只是把背后的画面折射、模糊一下，光进不到材质内部散射，所以逆光也照不亮它。原片的核心观感恰恰是光从内部透出来、边缘发亮。
3. **屏幕空间透射只有一层**：玻璃后面的玻璃看不见，原片那种多层叠透做不出来。
4. **布光和后期不对**：顶光加 SSAO 造成硬暗影；没有泛光；磨砂模糊被限制在盖板高度的 1.6%，几乎看不出磨砂。

## 2. 原片观察（逐张金帧）

- **pv_0024 阵列**：档案盒像奶白偏暖的半透明树脂，一条条竖立排成通道。顶边受光处 `#D3C0AF`，盒间深处 `#A38D75`，暗部是暖棕色而不是灰黑。远处融进暖雾；景深很浅，只有中段清晰。有一道金色光带穿过阵列（选中列的导光条）。几乎没有硬阴影。
- **pv_0031 磨砂盖板**：抽出的档案盒竖在阵列上方。盖板几乎和背景同色（`#EDE8E5` 对比背景 `#EBE6E3`），内部双环只透出极淡、极模糊的灰影。模糊半径实测约为盖板高度的 1–2%（P0-B），而且物体离玻璃越远越模糊。一条黑色细对角线（解密线）连着两个角标方块。螺丝只有右上、左下两颗，左上角有标签贴纸（盒子的完整结构和实测尺寸见 `docs/lab-notes/cassette-model.md`）。卷盘离盖板正面约 105 PC，所以斜看时剪影有明显视差，边缘 10%–90% 的过渡宽 60–120 PC。
- **pv_0033 清晰盖板**：盖板变清晰后，内部双环清楚可见：浅灰半透明玻璃环，带橙色内嵌环。盖板边缘和机加工刻线有细亮高光。
- **pv_0138 科室面板**：一块厚玻璃大面板向右后方倾斜约 20°。外层几乎透明，靠倒角上的长条高光和厚度边显形；内层是一块磨砂白板（`#EDEDEA` 左右）；右侧有淡淡的六边形蚀刻纹。面板前悬着玻璃分子（透明球 + 连杆）。黑底白字标签条贴在面板前（STRUCTURAL STUDIES、RHINE LAB.LLC. 等）。面板的较暗部分约 `#D0CAC2`。

## 3. 分层模型：Godot 里怎么做多层玻璃

Godot 的 `hint_screen_texture` 在不透明通道之后拷贝，只包含不透明物体。所以按"谁要被谁透过去看"分三层：

| 层 | 内容 | 做法 |
|---|---|---|
| L0 背景 | 背景色、地面、远处物件 | 普通渲染 |
| L1 不透明的"透光体" | 阵列档案盒、盒内卷盘和薄膜、面板内层白板 | 不透明材质，用透射、背光、边缘自发光表现透光。它们会进屏幕纹理，能被 L2 透过去看到 |
| L2 真透明玻璃 | 抽出档案盒的盖板、科室面板外层、分子球 | 采样屏幕纹理做折射和磨砂模糊。分子球（`glass_bead`）可选改读一张背景图（`use_backdrop`、`backdrop_tex`），或者按折射方向查影棚（`studio_transmit`），见下 |

限制：L2 看不到别的 L2；L1 看不穿自己。如果某个镜头确实需要玻璃叠玻璃，再上"多视口分层"：每层一个同机位的 SubViewport，前一层的输出作为后一层的背景纹理。P0 先不做。

F6 给 STRU 的分子做了一层（`lab/departments/object_molecule.gd`，`docs/lab-notes/F6-molecule-refraction.md`）：分子单独一个渲染层，一台跟随主相机的相机不拍这一层，半分辨率画到离屏视口（和主画面共用世界、`use_hdr_2d` 跟主视口，所以和屏幕纹理同一色彩空间），玻璃珠从它取身后。只在分子看得见时画；98.0 定格慢约 6%。限制：背景图按渲染层分，同一张网格上的东西要么全进要么全不进。所以 STRU 把在分子后面的印刷放在夹层印刷上，分子前面的悬浮印刷单独一层，背景图不拍它。

F7 给玻璃珠加了可选的液体模式（`liquid_enabled`，默认关，`docs/lab-notes/F7-molecule-liquid.md`）：物体空间里解析求视线和壳（球；管和颈按片元高度的圆柱近似）、和噪声推过的内液面的交点。壳和液面之间那圈照旧走透射（含背景图），液体里是受灯的乳白反照率加一点自身亮，按路长算遮盖；液面法线带噪声鼓包，`NORMAL` 往它混，场景原有的灯打出团块明暗；气泡是实例参数，在着色器里求交画暗圈和亮点。逐部件的形状、种子、气泡由 `GlassMolecule` 设实例参数，颈的环纹是它的可选几何（`neck_rings`，`ringed_necks` 点名哪几根颈做完整环纹、其余只留领子）。只给 STRU 的配方 `glass_bead_clear.tres` 打开；98.0 定格再慢约 3%。

F8 给玻璃珠加了可选的透射查影棚（`studio_transmit`，默认关，`docs/lab-notes/F8-molecule-studio.md`）：透射不再取身后的画面，球按实心球两次折射、管和颈（液体模式）按厚壁圆柱带壁内反射算出射方向，去查影棚（§5 的 `studio_env.gdshaderinc`），乘 `studio_exposure`；液体再按液面法线查影棚（`studio_liquid_gain`）。影棚的数值有两种来源：写在配方里（include 的同名 uniform，STRU 分子用这个：分子自己一套无缝白背景、主光左上的影棚，F8 第二轮），或者配置 `studio_from_sky` 打开时由宿主脚本从场景天空材质同步（`object_molecule.gd` 的 `_sync_studio()`）。共用天空管全场的反射，不为分子改它。第二轮还加了 `studio_liquid_through`（液体按穿过球的方向查影棚）、`tube_clear`（管壁透出身后）、`shell_wobble`（壳面低频起伏：顶点位移加法线，物体空间）。第四轮加了 `studio_transmit_spread`（透射查影棚时在小锥里取平均，轻磨砂）和 `tube_clear_edge`（管壁透明到轮廓的过渡）。第三轮加了 `studio_reflect`（壳面反射影棚：场景天空按全场环境光校、很暗，掠射处只反射它会让轮廓成一圈灰线）和实例参数 `tube_ends`（管、颈两端的球，厚壁圆柱求交里光路走进球或出射后打到球，就看透过那个球的影棚）。STRU 的分子改用它，不再建 F6 的背景图（98.0 帧率回到约 159）；颈的几何环纹关掉。同时分子在身后的面板上投软影子：只投影的不透明替身（透明材质不进阴影图）+ 接影面（`shadow_catcher.gdshader`，乘法混合，受光处乘 1）+ 一盏只照接影面、只拿替身投影的平行光。

## 4. 材质配方

所有着色器放在 `addons/vitrine/shaders/`，公共函数放在 `addons/vitrine/shaders/include/`。材质配方分两处：通用质感的在 `addons/vitrine/materials/*.tres`；跟着原片某一幕、某份烘焙贴图、档案盒模型走的在 `lab/materials/*.tres`（它们用的着色器仍在库里）。怎么分见 `docs/LIBRARY.md`「什么留在库里」。

### 4.1 磨砂树脂

> **2026-11-05 更新**：外壳换成 Blender 重建的 Cover（不再是圆角盒）。`frosted_resin_translucent.gdshader` 新增几组默认全关的参数，0:31、0:33 的阵列用（配方 `array_cover_box`，不抖动，`face_alpha` = 1）：
> - **主光按层数衰减**（`layer_tint`、`layer_step`、`layer_k_weight`）：主光从盒背水平打来，穿过身后的盒子。片元身后的层数 n = y_pc / 97.3 + 3.5 × max(k, 0)（阵列是 V 形，k<0 一侧身后的盒子更低，顶部直接见光），平行光乘 `layer_tint^n`。有光处几乎是白的，暖色来自层数。
> - **端面**（`end_*`）：`COLOR.b` 标记，按原片剖面直接给显示值，沿 y、沿 k、沿 h 都是确定的函数，不用噪波。
> - **导光**（`end_glow_*`、`edge_rim`）：靠近端面、棱的板面跟着亮，通透感主要靠它。
> - **色带**（`streak_*`）：只在大面上的低幅噪波，每块不同，树脂的质感靠它。
> - **发光条**（`core_*`）：`INSTANCE_CUSTOM.z`，L1 看不穿自己，直接画在表面上。
> - **平色**（`flat_*`）：方块、螺丝不走光照，直接给显示值。
>
> 细节和参数见 `docs/lab-notes/cassette-godot.md`。00:26 后来改用烘焙光（§4.5），只有它用的配方（`array_*_0026`、`glass_cover_0026`、`cassette_block_0026`）和着色器项（`deep_tint`、屏幕淡出、`warm_spot`）已经移除。
>
> **2026-11-04 更新**：阵列已经改用 `addons/vitrine/shaders/frosted_resin_translucent.gdshader`，做法是自定义 `light()`（逆光透光项加带色包裹）、缝隙遮蔽、逐帧抖动的真透光（不透明度 0.85），必须开 TAA；外壳换成圆角盒。下面这套基于内置次表面的不透明配方是 P0-A 的旧方案，已被它取代，只作参考。细节见 `docs/lab-notes/P0-A2.md`。

- `render_mode diffuse_lambert_wrap, specular_schlick_ggx`：包裹光让明暗交界更软。
- 内置量：`SSS_STRENGTH`（屏幕空间次表面，产生奶白的柔化）、`SSS_TRANSMITTANCE_COLOR / DEPTH / BOOST`（光穿透薄处，**依赖灯光开阴影**）、`BACKLIGHT`（背光包裹）、`RIM / RIM_TINT`、`CLEARCOAT / CLEARCOAT_ROUGHNESS`。
- 用菲涅尔项做边缘自发光，模拟光在厚边里传导。
- 按物件局部高度做颜色渐变：顶部亮而偏奶白，底部暗而偏暖（对应 `#D3C0AF` → `#A38D75`）。顶点着色器里把局部坐标传给片元。
- 次表面的质量和尺度在运行时用 `RenderingServer.sub_surface_scattering_set_quality()` 和 `sub_surface_scattering_set_scale()` 设定。

### 4.2 玻璃盖板（L2，透明）

- `render_mode blend_mix, depth_draw_always, cull_back`。需要时加 `fog_disabled`，因为背后的画面已经带了雾。
- **折射**：`SCREEN_UV + 视空间法线.xy * 强度`。
- **磨砂**：`textureLod(屏幕纹理, uv, lod)` 外加 8–12 点盘形抖动采样，消除 mip 的块状感；lod 和抖动半径都由磨砂程度决定。磨砂半径随"物体离玻璃的距离"增大：贴着玻璃的东西几乎不糊，离得越远越糊。pv_0031 实测约为盖板高度的 1–2%，上限 4–7%（P0-B，`glass_cover` 的 `frost_radius_min / frost_spread / frost_radius`）。
- **深度剔除**：采样点的场景深度如果在玻璃前面（比如盖板上贴的标签），不计入模糊，避免前景渗进磨砂里。
- **合成（2026-11-05 改）**：透射比和原片颜色都是显示线性空间的量，场景值里加减和曲线对不上（环影对比度差一倍多）。所以把背后的场景值按曲线换到显示线性（`vt_tone.gdshaderinc`），`显示值 = 背后 × 透射 × (1 − F) + 散射`，再反算成场景值写 `EMISSION`。`ALBEDO = 0`，镜面反射交给 Godot。磨砂态透射 0.74、散射约 0.30（28–31s）；33s 还带一层散射（`clear_scatter`）。
- **远处**：粗糙透射把盒外的东西糊成一片，屏幕纹理的有限半径做不到，所以离玻璃远的抽样点混向背景色（`far_*`，`vt_frosted_sample_far`）。必须逐个抽样点混，按片元中心混会把卷盘的轮廓抠成硬边。
- **盒面分区**：顶带实心、亮度乘 `band_gain_*`；端面、顶面直接读原片的显示值（`edge_*`、`top_*`）；刻线、窄深槽按顶点色（`line_*`、`pit_*`）。
- **揭示**：按局部 y 做羽化前沿，`clarity` 从 0 到 1 时自上而下变清晰。羽化宽度约为高度的 24%。卷盘、浮雕字用同一个遮罩（`vt_reveal_mask`）。
- **盒内卷盘、薄膜**（L1，`film_transmit.gdshader`）：不真透明，不受光，显示值 = 透射比 × 背景，再反算成场景值。透射比是 35s 量的，磨砂态压成 `T^frost_gamma`，33s 用 `clear_gamma` 0.72。
- **标签**（`cassette_label.gdshader`）：透明通道，排在盖板之后。在显示空间里乘纸的亮度（`ArchiveCassette.label_gain`，各镜头不同），走光照的话字会被曲线抬成灰的。

### 4.3 内构玻璃（L1，不透明）

> 2026-11-05：盒内卷盘改成透射片（`film_transmit`，见 §4.2），`inner_glass` 和 `amber_inlay` 目前没有镜头引用，配方留着，删不删用户定。

盒内双环、连接带：浅灰、低粗糙度，菲涅尔边缘提亮，带一点次表面。橙色内嵌环用莱茵橙，轻微自发光。P0 不追求真正透视。

### 4.4 厚玻璃面板

- 网格：程序化圆角盒 `addons/vitrine/mesh/rounded_box_mesh.gd`（`VtRoundedBoxMesh`）。每个面是网格，倒角带内加密（按 `tan` 分布让弧角均匀）；顶点 `p' = inner + normalize(p − inner) × r`，其中 `inner = clamp(p, −(h−r), h−r)`，法线取 `normalize(p − inner)`，是解析值。Godot 的正面是顺时针绕序，生成时逐个三角形对照解析法线校正。接口和细节见 §8「P0-C1 圆角盒网格」。
- 着色：沿用 4.2 的玻璃，磨砂调轻、厚度调大；厚度边在 pv_0138 里是一条**暗线**：沿厚边方向看，路径长、吸收多，所以发暗；只有光射进来的地方才会发亮（P0-C 发现，原先写的"侧面提亮"是错的）；六边形蚀刻用局部坐标在着色器里程序化生成，蚀刻处更磨砂、更白。

### 4.5 烘焙光（`baked_light`）

> 2026-11-05 新增。00:26（`array_0026`）的阵列和抽出盒都改用它，方案、参数、实测见 `docs/lab-notes/cassette-bake.md`。

Godot 没有真透射，软影、光在树脂里散开、透过端面看到后面都只能近似。机位固定的镜头可以把 Cycles 的光烘到每块盒子的贴图上，直接显示：

- **烘**（`tools/blender/bake_shot.py`，命令行，不存 .blend）：朝解算机位的出射光（`view_from = ACTIVE_CAMERA`），只关屏幕淡出。tile 是 `.npy`（线性辐射度），可以断点续烘。拼图集时去萤火虫、OIDN 降噪（带颜色辅助图，近端面、方块、螺丝再加法线；四周镜像），存 8 位 sRGB PNG（显示值）。图集只放外框在画内的盒子，`bake_0026.json` 记每块盒子的 tile 序号。
- **UV**（`tools/blender/bake_layout.py`）：应用 Bevel 之后按离外平面最近分块，烘焙和导出共用一个函数。GLB 里是 TEXCOORD_1（Godot 的 UV2）。看不到的面（背面、底面、远端面、内腔）退化成一个点，倒角夹到块边。
- **显示**（`addons/vitrine/shaders/baked_light.gdshader`）：`unshaded`，读图集得显示线性值，直接输出，不反算成场景值。`INSTANCE_CUSTOM.a` 是 tile 序号。图集运行时传入（`ArchiveArray.bake_file`、`ArchiveCassette.bake_file`）。
- **导光盒**（2026-11-05，配方第七轮，`docs/lab-notes/cassette-recipe7.md`）：k=0 这一列每排的那块盒子整块亮了，不是一根灯条。Cycles 里贴盒背放一片透明的发光面，只朝盒面发光（`build_shot_0026.py` 的 `GOLD_SHEET`、`cassette_materials.GOLD`），抽出盒那片只亮下部。光烘进图集，Godot 不加东西。
- **盒面的线**（同上）：不进 Cycles。盒面的刻线太浅，加深又烘不下来（槽壁比 texel 窄），改在拼图集时按到线的距离乘一个软的比例（`tools/blender/bake_lines.py`、`bake_lines_0026.json`，`bake_shot.py --lines`），调线不用重烘。比例用到屏幕淡出系数，淡出重新拟合后要重跑这一步。
- **白玉纹和顶面剖面**（同上，阶段 3）：也在 `--lines` 这一步乘，不重烘。色带是一个三维的场（盒面坐标转约 7°，沿走向很长、垂直走向窄，第三维是相邻盒子），在棱上连续，正面为主。顶面另有一条量出来的固定剖面，h≈72 一条细暗线、两边亮带，暗谷里成对的细线就是它。都在 ln 线性值里乘，按量到的斜率带冷暖（暗的更暖），先除掉淡出的压缩（f 大的地方往 0 收）。
- **世界光和散射**（阶段 5）：暖的穹顶加一盏很大的冷背光（正后方、锥 30–75°，只给 `W_Shot`），加走道灯；阵列散射 0.75，单块 1.5，光才进得到盒子深处，正面才不会上亮下暗。解法见 `cassette-recipe7.md` 阶段 4、5。
- **屏幕淡出**：`out = 背景 × (光 / 背景)^(1 − f)`，显示线性值按几何平均混向背景，f 是分上下左右半轴的超椭圆。按线性混时对比度、暖色先没，全图读成一个椭圆穹顶。形状和颜色都在 Godot 配方里，用 `light_scan/baked_fade_fit.py` 直接对原片拟合，不用重烘。
- **镜头整个在显示线性空间**：`film_overrides` 开 `tone_bypass`（`film_finish` 不做曲线，只编码），雾的能量 1（背景就是显示值），标签同样直接输出显示值。这样 MSAA 按显示线性值解析，边缘和离线渲染一致。在场景值里解析时，挨着很亮的端面的边缘像素被曲线抬亮（R 差 37 级），读成一串橙色虚线。代价是这个镜头不能再有走光照的物件。

结果：传递本身（线性淡出、参数同 Cycles）对 Cycles 第六轮全图 |dL| 0.91；换淡出后对原片 |dL| 5.46（第一版 6.28）；约 580 fps（第一版 232）。第七轮阶段 5（新光、线、色带）|dL| 4.95，575 fps。抽出盒部分淡出（`fade_strength` 0.3，形状同阵列），这是补偿，标签不淡出。00:26 的图集之后再按原片低频修正（`tools/blender/bake_lf.py`，用户决定用，是修图不是物理，暗谷靠它），|dL| 2.89。00:24（`array` 镜头）同一份配方单独烘，物理版 4.89，修正后 2.86，588 fps。

限制：光和视角都烘死了，只对这一个机位准（相机转 3° 实测还对得上，再大没测）。盒身不再是 L2，这个镜头不用 TAA，也没有东西要读屏幕纹理。配方、光改了要全部重烘（约 55 分钟）。

## 5. 影棚

- `WorldEnvironment`：
  - `background_mode = BG_COLOR`（值 1），背景色校准到输出 `#EBE6E3`。开着深度雾时背景会被雾整个盖住（`fog_sky_affect = 1`），看到的其实是雾色，所以实际校准的是 `fog_light_color × fog_light_energy`；`background_color` 取同一颜色备用。注意两者换算不同：雾的线性值是 `linear(颜色) × 能量`，`BG_COLOR` 背景是 `srgb_to_linear(颜色 × 能量)`（能量在编码空间里乘，白色 × 2 得到 4.95）。
  - `ambient_light_source = AMBIENT_SOURCE_SKY`（值 3），`reflected_light_source = REFLECTION_SOURCE_SKY`（值 2）。天空做环境光时 `ambient_light_energy` 不起作用，环境光强弱改天空着色器的 `gradient_energy`；`background_energy_multiplier` 会同时放大天空给的环境光和反射，保持 1（P0-B 曾按镜头提到 2.0，P0-D 去掉了，白色部件的亮度改由材质自发光和按层补光给，见 `docs/lab-notes/P0-D.md`）。
  - `sky` 用 `addons/vitrine/sky/studio_sky.gdshader`：上下渐变加几块柔光箱矩形，只用来提供反射和环境光，镜头里看不到。影棚函数和参数在 `studio_env.gdshaderinc`（F8 抽出），玻璃珠的 `studio_transmit` 也引用它。天空的数值只在天空材质里；分子另有一套写在它的配方里（F8 第二轮，不改共用天空）。`radiance_size = RADIANCE_SIZE_1024`（值 5），`process_mode = PROCESS_MODE_QUALITY`（值 1）。
- 色调映射：**调色管线已是默认**（P0-A2 定，P0-D 起共用环境默认就是它，所有镜头都用）。实测和对比见 `docs/lab-notes/P0-A2.md`、`captures/array_ab.jpg`，各镜头重校见 `docs/lab-notes/P0-D.md`。
  - 共用的 `studio_environment.tres` 用线性映射（`tonemap_mode` 取默认值 0），不开 `adjustment`。lab.gd 看到线性映射，就让 3D 视口开 `use_hdr_2d`、`film_finish` 开 `hdr_grade`（两者的默认值也都是开），由 `film_finish` 做保色相的色调映射（§6）。镜头里不用再写这些覆盖。
  - 雾色直接写目标背景色 (0.922, 0.902, 0.890)，`fog_light_energy` = 2.0 / 0.8308 = 2.407。曲线锚点把场景值 2.0 映射到 0.8308，背景就精确落在 `#EBE6E3`。别的背景色按同一条曲线反算能量：面板段 `#ECEAE6` 用雾色 (0.9255, 0.9176, 0.902)、能量 2.541。
  - 曲线在高光端压得很厉害：显示值 0.9 要场景值约 3.7，0.957（8 位 249）要约 8.9。比背景亮一点的白东西（磨砂盖板、面板白板）要给到背景场景值的 1.2–4.5 倍。
  - **旧管线只留作对照**：镜头或命令行把 `tonemap_mode` 覆盖成 4（AgX，原来还加 `adjustment_saturation` 2.0）时，lab.gd 自动退回由 3D 视口做色调映射。
    - AgX 会把高亮处的暖色压成中性，改白点几乎没用，只能靠饱和度补色，代价是中间调发焦糖色。
    - 内置的 Filmic、ACES、Reinhard 不补色时，画面都是灰米色。
- 泛光：`glow_enabled`。阈值 `glow_hdr_threshold` 要高过背景的场景值（约 2.0），否则整片背景都会泛光。
  - 调色管线必须用 ADD（值 0）。线性 HDR 里 SCREEN 等于 `c + g(1 − c)`：亮于 1 的地方反而变暗、通道反相（金色导光带的芯会变蓝）。SOFTLIGHT 对亮于 1 的地方没有效果。
  - 共用环境默认：ADD、阈值 2.6、强度 0.6、层级 3/4/5 = 0.6/0.6/0.4（层级 2 保持默认 0.8），只有导光带和高光点泛光。
  - 画面里有整块远亮于背景的面时，在镜头里把阈值提到它之上。面板白板的场景值有 4–9，所以面板镜头用 12。
  - 旧管线（对照）用 SCREEN（值 1），阈值 2.4。非 MIX 泛光在色调映射之后、在显示空间里混合，没有问题。
- 雾：`fog_mode = FOG_MODE_DEPTH`（值 1），颜色接近背景，`fog_depth_begin / end` 按机位距离调，各镜头用 `LabShot.environment_overrides` 覆盖。近处融进高调雾靠 `addons/vitrine/post/focus_haze.gdshader`（深度雾只会越远越浓）。它的 `focus_tilt` 让焦点距离随画面位置线性变化，清晰带就变斜（pv_0024 左侧整片虚掉）；雾色和能量要和环境雾一致。
- 景深：`CameraAttributesPractical` 的 `dof_blur_far_* / dof_blur_near_* / dof_blur_amount`；质量用 `RenderingServer.camera_attributes_set_dof_blur_quality()` 提到最高。
- 灯：
  - `AreaLight3D`（4.7 新增）做后上方的逆光和前方的弱补光。成员：`area_size`（Vector2）、`area_range`、`area_attenuation`、`area_normalize_energy`、`area_texture`。朝本地 −Z 发光；`area_normalize_energy = false` 时能量按面积放大，大面光会直接过曝，保持默认 true。
  - 需要次表面透射时，加一盏开阴影的 `DirectionalLight3D`，因为透射靠阴影贴图估算厚度，`shadow_transmittance_bias` 可调。
  - 只给某块接影面投影（F8 分子的影子）：被摄物多一个只投影的替身放单独一层，灯的 `shadow_caster_mask` 只选这一层、`light_cull_mask` 只选接影面那层；场景里别的开阴影的灯 `shadow_caster_mask` 去掉替身层，别的灯 `light_cull_mask` 去掉接影面层。`shadow_to_opacity` 在 4.7 里 alpha 被环境光 × 反照率封顶，暗场景里影子出不来，接影面改用乘法混合。
  - 只给某个部件补光（产品摄影的白卡）：把部件多放一个渲染层，灯的 `light_cull_mask` 只选这一层（P0-D 用过，档案盒镜头现在不用了）。
  - 档案盒镜头（0:31、0:33）只有一盏主光：平行光，方位 180°（从盒背来）、仰角 8°，比环境光冷；环境光用纯色（`ambient_light_source` 2）。各时刻亮度不同，各镜头自己定，见 `docs/lab-notes/cassette-godot.md`。注意 `light_color`、`ambient_light_color` 按 sRGB 解读。00:26 的光是烘好的（§4.5），场景里的灯不起作用。
- 抗锯齿：3D 视口 `msaa_3d = MSAA_4X`（值 2），可加 `screen_space_aa = SCREEN_SPACE_AA_SMAA`（值 2）。用抖动透明的材质（`frosted_resin_translucent`，`face_alpha` < 1）时要开 TAA：在镜头的 `viewport_overrides` 里写 `{"use_taa": true}`，可以和 MSAA 同时开。

## 6. 舞台、后期和截图

- 结构：这套叠法在库里，`addons/vitrine/stage/stage.tscn` + `stage.gd`（`VtStage`，对外的成员和用法写在 `stage.gd` 文件头）。`lab/lab.tscn` 继承它，`lab/lab.gd` 是 `extends VtStage`，所以 `View3D`、`Stage`、`Stage/Film`、`Stage/Flat`、`Display` 这些节点就在实验室场景的根下面。
  - 3D 在一个 1920×1080 的 SubViewport（`View3D`）里渲染，默认开 `use_hdr_2d`（`stage.tscn` 里就开着，镜头退回旧管线对照时 lab.gd 把舞台的 `graded` 关掉），视口纹理是未截断的线性浮点（4.7 实测）。
  - 2D 合成是另一个 1920×1080 的 SubViewport（`Stage`），按层叠放：TextureRect（显示 3D，挂后期着色器）→ 平面层 → 叠加层（实验室的对照层加在这里）。它始终是 SDR：后期着色器在 SDR 画布里采样 HDR 视口，拿到的就是线性 HDR 值，输出 sRGB 编码的显示值；平面层照旧按 sRGB 叠加。
  - 根窗口等比显示舞台。
  - 截图取 `Stage` 的图像（`VtStage.grab()`），所以一定是 1920×1080，而且带后期。
  - 次表面、景深、软阴影的全局质量由舞台在 `_ready` 里设；调色管线的判断规则是 `VtStage.is_graded(环境)`。
- 后期着色器 `addons/vitrine/post/film_finish.gdshader`（canvas_item）：径向色散（只在画面边缘）、暗角、12Hz 颗粒，全部可调，默认轻。`tone_bypass`（默认关）给全是烘好的光的镜头用，见 §4.5。
  - `hdr_grade` 默认开（调色管线；lab.gd 按镜头环境自动设置，只有旧管线对照时关）。开的时候先在线性光里做调色，再编码，最后加颗粒。顺序：
    1. 白平衡加光晕底。
    2. 暗角，在线性光里乘。
    3. 保色相曲线：只压 RGB 最大分量，三个通道等比缩放。曲线是 Naka–Rushton `x^c / (x^c + k)`，k 由锚点 `anchor_in → anchor_out` 解出，默认 2.0 → 0.83，反差 1.0。
    4. 饱和度。
    5. 高光去饱和：显示值超过 0.85 后逐渐混向白。
    6. sRGB 编码。
  - 关的时候和原来逐行一致。
- 镜头：`lab/lab.tscn` 是主场景，`--shot=<名字>` 加载 `res://lab/shots/<名字>.tscn`。镜头场景是 Node3D，自带内容和 Camera3D，并导出它对应的金帧文件名。
  - `LabShot.viewport_overrides` 按镜头覆盖 3D 视口的属性（如 `use_taa`），切走时恢复。
  - `LabShot.film_overrides` 按镜头覆盖 `film_finish` 的参数（如 `grain_strength`），切走时恢复。
  - A/B 实验可以不改文件，用命令行覆盖：`--view.`、`--env.`、`--film.`、`--node.<路径>:<属性>`、`--mat.<材质>.<参数>`。
  - `--benchmark=<帧数>` 关垂直同步测帧率；`--orbit=<度每秒>` 让相机匀速转，用来看运动中的拖影。写法见 lab.gd 文件头。
- 命令行截图：`tools/capture.sh <镜头名>` 调用控制台版 Godot 运行 `lab/lab.tscn`，参数是 `-- --shot=<名字> --capture=<绝对路径> --frames=N`。脚本等 N 帧，让 TAA、次表面、泛光稳定下来，再存 PNG 并退出。
- 对照层（给用户在编辑器里运行时用）：按键切换金帧，分屏擦除、半透明叠加、差值三种看法。帧图运行时从 `reference/frames/` 用 `Image.load_from_file()` 读取。这个目录有 `.gdignore`，不会被导入，也不会进导出包。
- 对比时省上下文：用 ffmpeg 把金帧和截图左右拼接，缩到 1280 宽再看。

## 7. 已核实的环境事实

- Godot：`D:\work\Godot\Godot_v4.7.2-stable_win64_console.exe`（命令行用控制台版），标准版，没有 .NET。
- 项目根（也是 git 根）：`<项目根>`。Forward+，Windows 下用 D3D12。
- 编辑器一直开着，godot-ai MCP 已连接（会话名"莱茵生命"）：
  - 新增资源文件后，调用 `filesystem_manage` 的 `scan` 让编辑器导入，也会刷新 `class_name` 表。
  - **不要直接改 `project.godot`**：编辑器会覆盖它。项目设置走 MCP 的 `project_manage settings_set`。
- 4.7 官方类参考已导出为 XML：`<本地临时目录>\godot-doc\doc\classes\`。查 API 用它，不要猜字段名。
- Blender 5.2.3：`C:\Program Files\Blender Foundation\Blender 5.2\blender.exe`，命令行 `-b --python` 可用，Cycles 能用 OptiX 调 4060 Ti。Blender MCP 也已连接。
- 档案盒模型：`assets/local/cassette/cassette.glb`（原片衍生，不进仓库），Blender 重建（`docs/lab-notes/cassette-model.md`），`tools/blender/export_glb.py` 导出。
  - 宽 5（x ±2.5）、高 10/3（y 0→3.333）、厚 0.25（z ±0.125），正面朝 +z。PC 坐标：x = PC_x/600 − 2.5，y = (2000 − PC_y)/600，z = (h − 75)/600。
  - `assets/local` 带 `.gdignore`，`load()` 读不到，`ArchiveCassette.model_meshes()` 运行时用 `GLTFDocument` 读，抽出盒和阵列共用。
  - 24 个物件，按材质名换配方：

| 材质名 | 物件 | 层 | 配方（在 `lab/materials/`；`frosted_resin`、`frosted_resin_corner` 在 `addons/vitrine/materials/`） |
|---|---|---|---|
| M_Resin | Cover（只有外表面）、Slider | L2 玻璃 | `glass_cover`；阵列是 L1：`array_cover_box`、`frosted_resin`；00:26 烘焙：`baked_light_*` |
| M_Block | Block | L1，不走光照 | `cassette_block`、`cassette_block_clear`；阵列 `array_block_box`、`frosted_resin_corner`；00:26 烘焙：`baked_light_*` |
| M_Screw、M_ScrewSlot | Screw_TR、Screw_BL | L1，不走光照 | `fastener_metal`、`fastener_slot`；00:26 烘焙：`baked_light_*` |
| M_ReelFilm、M_Film、M_ReelWhite | Reel_*、Tape_*、Fin*、ThinLine、细圆线 | L1，不走光照 | `cassette_reel`、`cassette_film`、`cassette_reel_line`（`film_transmit`） |
| M_Label | Label | 透明通道，盖板之后 | `label_paper`（贴图运行时从 GLB 取） |
| M_Letter | Lettering | 透明通道，盖板之后 | `cassette_letter` |

  - Cover 的顶点色 COLOR_0：R=`cst_line` 刻线、G=`cst_dark` 窄深槽、B=`cst_edge` 左右端面。卷盘和薄膜的 COLOR_0 是透射比（显示线性，读回核对过，Godot 不改值）。
  - Cover、Block、两颗螺丝多一层 TEXCOORD_1（Godot 的 UV2），是烘焙贴图的 UV（§4.5）；00:26 这四个部件的配方都是 `baked_light_*`，卷盘、薄膜、滑块不画。
- 旧模型 `archive-cassette.glb`（RhineLabUI）已删除，比例和结构都不对（`cassette-model.md` §2）。
- 仿制版测得的阵列参数（只作历史记录）：卡片宽 5、高 3.7；同一通道内相邻档案盒间距 0.62；相邻通道中心距 5.2。原片实测是盒距 257 PC（0.428）、排距 3298 PC（5.5），见 `shots/0026.json`。

## 8. 实验记录

### 汇总（主会话维护）

| 子任务 | 结论 | 详细笔记 |
|---|---|---|
| P0-A 舞台与阵列 | 舞台、截图、对照层、玻璃公共函数可用；树脂配方已被 P0-A2 取代 | 本节下方 |
| P0-C1 圆角盒网格 | `VtRoundedBoxMesh` 可用；圆弧倒角在玻璃材质下看不出软折线 | 本节下方 |
| P0-A2 阵列透光与调色 | 线性映射 + HDR 2D + 保色相曲线；自定义 `light()` + 抖动真透光 + TAA；84.6fps | `docs/lab-notes/P0-A2.md` |
| P0-B 档案盒 | 磨砂、清晰、揭示过渡都对上金帧（±3 级）；内环还不够通透 | `docs/lab-notes/P0-B.md` |
| P0-C 面板 | 倾斜厚玻璃、蚀刻、分子、标签条组件 `VtLabelStrip`；358fps；缺多层错位，分子球不够通透 | `docs/lab-notes/P0-C.md` |
| P0-D 统一管线 | 新调色管线设为默认；~~档案盒按金帧实测调薄到 0.48 倍~~（已推翻，真实盒厚 0.25，见 `cassette-model.md` §2）；面板厚 0.35→0.2（主会话已接受）。fps：阵列 95、磨砂盒 61、清晰盒 63、面板 348；档案盒的瓶颈在景深，1440p 下会低于 60，留待画质分档时处理 | `docs/lab-notes/P0-D.md` |
| 专辑盒接回 Godot | Blender 重建的盒子换进实验室，新增 00:26 镜头 `array_0026`；相机读解算结果，几何和金帧 1–2 px；主光按穿过的层数算（`layer_tint^n`），玻璃在显示线性空间合成，端面按原片剖面给。fps（编辑器开着）：00:26 229、磨砂盒 69、清晰盒 72、阵列 63、面板 347 | `docs/lab-notes/cassette-godot.md` |

以下是各子任务原始记录。

每个子任务完成后在这里追加一节：做了什么、关键参数、和金帧比还差什么。

### P0-C1 圆角盒网格

- 接口：`addons/vitrine/mesh/rounded_box_mesh.gd`，`class_name VtRoundedBoxMesh`，`@tool` 的 `PrimitiveMesh` 子类（4.7 的 PrimitiveMesh 提供虚函数 `_create_mesh_array()`），改属性立即重建。
  - `size: Vector3`：完整尺寸，各分量下限 0.001。
  - `radius: float`：倒角半径，生成时钳到最短边的一半。属性本身保留输入值，这样不受加载顺序影响，尺寸缩小再放大后半径也能恢复。小于 1e-5 按直角盒处理。
  - `edge_segments: int`：每条 90° 倒角弧的分段数，2–32，默认 16。相邻两面各负责 45°，奇数向上取偶。
  - 继承的 `material` 照常可用。
- 算法要点：
  - 三根轴各算一组采样坐标，六个面共用。倒角带内第 k 点取 `flat + r·tan(45°·k/n)`，弧上每段角度相等（默认 5.625°）；平面区只有两个端点。最外点直接取 ±h：`tan(45°)` 的浮点值略小于 1，拿它算会让接缝两侧差一位。
  - 顶点和法线按 §4.4 的公式解析计算。接缝两侧由同一个尖角盒表面点算出，位置和法线逐位相同，不用焊接顶点。
  - UV 按尖角盒的面做平面投影，每面铺满 0–1。从面外看 u 向右、v 向下，正背面都不镜像，和 BoxMesh 同约定。切线取 u 方向在切平面上的投影，w = 1。
  - 绕序：Godot 正面顺时针，即 `(b−a)×(c−a)` 指向内侧。每个三角形拿它和三个顶点法线之和比对，反了就交换。四个象限的对角线互为镜像。
- 顶点数：每面 `(2·⌈n/2⌉+2)²`，某轴平面区退化时该轴少一个采样点。默认 16 段为 1944 顶点、3468 三角形，GDScript 生成约 3 ms；上限 32 段为 6936 顶点。
- 验证：
  - 无头数值自检 9 组尺寸（含 r=0、半径超限、奇数段、近退化）：顶点到圆角盒 SDF 的误差 ≤ 5e-7；法线等于解析梯度；接缝两侧法线差为 0；按位置合并后每条有向边恰好出现一次（水密、朝向一致，欧拉数 2）；绕序和切线约定与 BoxMesh 实测一致。改属性会触发 `changed` 并重建。
  - 测试场景 `lab/tests/rounded_box_test.tscn`：镜面金属（metallic 1，roughness 0.1）、ProceduralSky、一盏平行光。四块盒子：面板 16×10×0.35 r0.08、细长条 7×0.35×0.35 r0.12、近立方体 2.2×2×1.8 r0.35、半径超限的卡片 4×2.5×0.3 r1.0（钳到 0.15）。除 `CamOverview` 外另有 4 个近景机位。拼图 `captures/p0c1_rounded_box_sheet.png`：倒角长条高光连续，没有面片、翻面，接缝处没有断裂；MCP 返回的 AABB 与 size 一致。
- 坑：
  - 4.7 类参考 XML 的描述被裁掉了，查不到绕序约定。改用 BoxMesh 实测：`(b−a)×(c−a)` 与外法线的点积全为负；副切线 `cross(N, T)·w` 指向 −v。
  - 圆弧倒角只有切线连续（G1）：平面区和倒角交界处曲率从 0 跳到 1/r，镜面材质下能看到一条软折线。这是几何本身的性质，不是网格问题；以后嫌它硬，得换成曲率连续的倒角轮廓。
  - PrimitiveMesh 是虚类，编辑器存盘时会把基类属性连同默认值全部写进 .tscn（`script` 行在基类属性之后、脚本属性之前），加载正常。
  - godot-ai 改不了场景内嵌资源的属性：`node_set_property` 不支持 `mesh:radius`，`set_resource_properties` 只改 .tres。要用 MCP 调参，就把网格存成 .tres。
  - `editor_screenshot` 的 cinematic 沿用编辑器视口的宽高比（目前是竖幅）；view_target 按 AABB 自动取景，拍不了细倒角的近景。近景用场景里的近景机位加命令行渲染。
- 已知限制：不生成 UV2；六个面的 UV 各自铺满 0–1、互相重叠，不能直接烘光照贴图。
- 和金帧比：这里只有网格，玻璃观感要等 §4.2、§4.4 的着色器；面板的倒角半径和厚度还没对 pv_0138 标定。

### P0-A 舞台与阵列

- 舞台：`lab/lab.tscn` + `lab/lab.gd`，已设为主场景，命令行和编辑器 F5 都能跑（F5 默认镜头 array）。
  - 结构按 §6：View3D（1920×1080，MSAA 4x，镜头挂这里）→ Stage（Film 挂 `film_finish` → Flat 平面层（空）→ Compare 对照层）→ Display 在根窗口等比显示。截图取 Stage 的图像。
  - 按键：1–9 切镜头（`lab/shots/*.tscn` 按文件名排序）；C 切对照模式（关 / 跟随鼠标的擦除 / 半透明 / 差值）；`[` `]` 切金帧。左上角提示条不进截图。
  - 截图：`tools/capture.sh <镜头名> [帧数，默认 60]` → `captures/<镜头名>.png`；镜头导出了金帧时，再出 `captures/<镜头名>_vs.jpg`（金帧左、截图右、1280 宽）。一次约 7 秒。
- 镜头用到的三个脚本：
  - `lab/shot.gd`（`LabShot`，镜头根节点）：`golden_frame`；`sss_scale / sss_depth_scale`（加载时设给 RenderingServer）；`environment_overrides`（按镜头覆盖 Environment 属性，如雾距，会复制一份环境，不改共用资源）。
  - `lab/orbit_mount.gd`（`OrbitMount`，挂在相机或灯上）：注视点 + 方位角 + 仰角 + 距离，节点 −Z 朝注视点；相机可填 `frame_height`（注视点处的取景高度）推出 fov。
  - `lab/archive_array.gd`（`ArchiveArray`，MultiMeshInstance3D）：见下面的阵列。
- 影棚约定：相机朝 −Z 看，主柔光箱和逆光在 −Z 一侧的后上方，补光在 +Z 一侧。镜头要换角度时转内容，不转相机，这样天空里的柔光箱位置不用跟着改。
- 背景校准（截图实测 `#EAE5E1`，目标 `#EBE6E3`）：雾色 = 背景色 = (0.93, 0.90, 0.88)，`fog_light_energy` 2.35，`background_energy_multiplier` 1.0，AgX `tonemap_agx_white` 4.0，`adjustment_saturation` 2.0，泛光阈值 2.4，天空 `gradient_energy` 0.45。
- 后期：`film_finish` 默认色散 1.2px（只在半径 0.55 以外）、暗角 0.12、颗粒 0.018 @12Hz。
- 焦外雾化（新增 `addons/vitrine/post/focus_haze.gdshader`）：金帧里近处（画面底部）和远处都洗成高调暖白，只有中段清晰，深度雾做不出近处这一半。做法是相机下挂一个全屏 QuadMesh，读深度纹理，按到焦点的距离把画面混向雾色；在透明通道最后画（`render_priority` 1），景深模糊在它之后，雾化部分照样会虚。雾色要等于环境雾的颜色 × 能量。试过"波峰在焦点带 + 高度雾"：焦点带内缝隙和相邻通道的顶面几乎同高，高度雾分不开二者，放弃了。
- 玻璃公共函数：`addons/vitrine/shaders/include/vt_glass.gdshaderinc`，接口见本节末尾。测试镜头 `lab/shots/glass_test.tscn`：背后是阵列，左板磨砂（frost 1，半径 0.2）、右板清晰，磨砂板前贴一条深色标签。磨砂处只剩平滑的色块，放大看没有 mip 块状感，标签周围没有深色晕（深度剔除生效）；清晰板锐利透出阵列，边缘有轻微折射。
- 阵列 `lab/shots/array.tscn`：
  - 网格：从 glb 按材质名取 Frosted_Polymer、Ivory_Edges、Index_Inlay、Titanium_Fasteners，合成 4 个表面的 ArrayMesh，再用 MultiMesh 排阵列。模型里的角块只是正面上 0.004 厚的贴片，pv_0024 里是立在顶边上的小方块，所以按贴片的宽高范围生成一个贯穿盒厚、凸出顶边 0.15 的方块（`corner_block_rise`，≤ 0 时保留原贴片）。螺丝在模型里只有右上、左下两颗。
  - 排布：9 通道 × 48 盒，通道中心距 5.1，盒距 0.85；阵列绕 Y 转 51°。仿制版测的盒距 0.62 对不上金帧：取 0.85 和取景高 9.1 时，沿通道的盒间距（约 85px）和沿盒宽的通道距（约 458px）这两个独立量同时吻合。
  - 波浪：跨通道 cos 幅度 0.5、波长 30；沿通道 sin 幅度 0.8、波长 24、相位 0.5。
  - 机位：方位 0°、仰角 31°、距离 38、取景高 9.1（fov 约 13.7°）。景深：近 35 / 过渡 3，远 40 / 过渡 6，amount 0.25。深度雾 40→56。焦外雾化：焦点 38、清晰半宽 4、近侧 3.5 内升到 0.85。
  - 灯：逆光 AreaLight3D 40×12、能量 1.7、方位 180° 仰角 45°；补光 AreaLight3D 0.1；透射用 DirectionalLight3D 1.0，开阴影，`light_angular_distance` 2°。
  - 材质：盖板、框架、角块共用 `addons/vitrine/materials/frosted_resin.tres`（着色器 `shaders/frosted_resin.gdshader`），螺丝用 `lab/materials/fastener_metal.tres`。树脂配方：顶色 (0.84, 0.78, 0.72)、底色 (0.36, 0.29, 0.23)，局部 y 2.9→3.7 渐变；roughness 0.55，SSS 0.85（镜头 `sss_scale` 0.35），透射色 (1, 0.88, 0.76)、深度 0.6，背光 (0.5, 0.44, 0.38)，rim 0.3，边缘自发光 0.25。
  - 性能（4060 Ti，1080p，MSAA 4x，不锁帧）：阵列约 100fps，玻璃测试约 160fps。
- 和 pv_0024 还差什么（对比图 `captures/array_vs.jpg`，迭代 10 轮后停）：
  1. 透光感不够。金帧像内部发光的磨砂亚克力棒，圆润、反差低；我们的更像哑光塑料，盒体棱角偏硬。这是 L1 不透明假透光的上限。下一步可以试：外壳顶边倒圆、按厚度加自发光、自定义 `light()` 做更宽的包裹。
  2. 颜色略偏焦糖：焦点带均值 `#B79A7E`、暗部 `#9E7C5C`，金帧是 `#AB9680` / `#8C7257`。AgX 加饱和度 2.0 让中间调偏橙。
  3. 构图：金帧的清晰带是斜的，左侧整片虚焦；我们的清晰带基本水平。
  4. 缺元素：没做金色导光带；盒面刻线、压纹等深色小细节没做，因为只取了外壳。通道交界处的角块和螺丝比金帧显眼。
- 坑（Godot 4.7）：
  1. 天空做环境光（`ambient_light_sky_contribution` = 1）时 `ambient_light_energy` 不起作用，调多少都一样；环境光强弱只能改天空本身的亮度。前几轮调光就是被它误导的：所有灯关掉，盒体照样亮。
  2. `background_energy_multiplier` 同时放大天空给的环境光和反射。为了提亮背景把它设成 2.35，盒体直接过曝。
  3. 深度雾配 `fog_sky_affect = 1` 会把背景整个盖住，改背景能量没有任何效果，看到的其实是雾色。
  4. AgX 把高亮暖色压成中性：雾色输入 `#EBE6E3`、亮度对上时（能量 2.3）输出 `#E9E8E7`，暖色几乎没了。白点从 16.29 降到 2 也只从 195 提到 204，靠 `adjustment_saturation` 补色。
  5. 着色器里的 `PROJECTION_MATRIX[1][1]` 是负数（渲染后端的 y 翻转）。拿它换算磨砂半径要取绝对值，否则半径为负，退化成单点采样，看上去完全没磨砂。
  6. 清漆粗糙度在 4.7 里叫 `CLEARCOAT_ROUGHNESS`，旧名 `CLEARCOAT_GLOSS` 不通过编译（§4.1 已改）。
  7. AreaLight3D 朝本地 −Z 发光。`area_normalize_energy` 保持 true；改成 false 后能量按面积放大，40×12 的面光直接过曝。
  8. 3D SubViewport 不开 `own_world_3d` 时，`get_viewport().world_3d` 是 null，实际的世界要用 `find_world_3d()` 取。
  9. 手写 .tscn 时 Transform3D 按行序列化：绕 Y 转 θ 写成 `(cosθ, 0, sinθ, 0, 1, 0, −sinθ, 0, cosθ, …)`。
- 给 P0-B、P0-C：
  - 公共函数：`#include "res://addons/vitrine/shaders/include/vt_glass.gdshaderinc"`。采样器由宿主声明后传进来：`screen_tex` 要带 `hint_screen_texture, filter_linear_mipmap`（否则 lod 不起作用），`depth_tex` 要带 `hint_depth_texture`。
    - `vec3 vt_frosted_sample(sampler2D screen_tex, sampler2D depth_tex, vec2 screen_uv, float radius_uv, float glass_depth, mat4 inv_projection, vec2 frag_coord)`：12 点 Vogel 盘形抽样，加 textureLod，逐像素旋转，比玻璃近的采样点不计入。`glass_depth` 传 `-VERTEX.z`，`frag_coord` 传 `FRAGCOORD.xy`。
    - `float vt_world_to_screen_uv(float world_size, float view_depth, mat4 projection)`：世界尺寸换算成占屏高的比例，模糊半径就能跟着物体走。
    - `vec2 vt_refract_uv(vec2 screen_uv, vec3 view_normal, float strength)`
    - `float vt_fresnel(float n_dot_v, float f0)`
    - `vec3 vt_beer_lambert(vec3 tint_per_unit, float thickness, float n_dot_v)`：`tint_per_unit` 是走 1 个单位后的透射色。
    - `float vt_linear_depth(sampler2D depth_tex, vec2 screen_uv, mat4 inv_projection)`
    - 最小用例：`lab/shots/glass_test_plate.gdshader`。磨砂半径 = frost × 最大半径（世界单位），再用 `vt_world_to_screen_uv` 换算。
  - 新镜头：根节点挂 `lab/shot.gd`，填 `golden_frame`；WorldEnvironment 用 `studio_environment.tres`，雾距写在 `environment_overrides` 里；相机和灯挂 `lab/orbit_mount.gd`；按影棚约定让相机朝 −Z。
  - L2 玻璃加 `fog_disabled`，背后的画面已经带雾。焦外雾化最后画，会盖在玻璃上。
