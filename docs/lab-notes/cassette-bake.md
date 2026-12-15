# 专辑盒烘焙光照：方案和记录

用户对 Blender 第六轮的评价是"已经很好了"，对 Godot 第一版的最大不满是不够通透（目标原话："很透明的磨砂白玉色"）。Godot 没有真透射，软阴影、光在树脂里散开、透过端面隐约看到后面，这些都靠着色器里手调的近似项，已经到头了（`cassette-godot.md` 的"剩余差距"）。

做法：**把 Cycles 里的光烘到每块盒子的贴图上，Godot 直接显示。** 目标是在 00:26 的机位上，Godot 和 Cycles 第六轮几乎一样。

**为什么不用实时路径追踪（2026-11-06 复查）**：Godot 4.7.2 只有底层接口（`RenderingDevice` 的 BLAS、TLAS、光追管线），没有现成的路径追踪或光追全局光照。本机实测 RTX 4060 Ti 在 Vulkan 下支持光追管线，项目用的 D3D12 不支持。NVIDIA 分支（`NVIDIA-RTX/godot`，默认分支 `nvidia-pt-dlss`，11-03 还在推送，没有发布版）有路径追踪和体积雾，但没有透射：`raytracing_closest_hit_common_inc.glsl` 里 `transmissivness = 0.0`，issue #11（8 月开的，还开着）说玻璃渲成不透明。那里的社区补丁加了折射和吸收，没合入，也不含材质内部的体积散射，而树脂的通透靠的就是这个。以上是读代码和 issue 得到的，没有实际跑过。官方路径追踪发布或者透射合入以后再看。

先读：`docs/GLASS.md` §3–§7（分层、舞台、截图）；`cassette-godot.md`（现状、坐标、坑）；`cassette-model.md` §1、§5、§6、§8（模型和配方）；`tools/blender/render_shot.py`、`build_shot_0026.py`、`export_glb.py`、`look.py`；`cassette_materials.py` 的 `_fog_group`、`_fogged`。

## 影响范围

- 新增：`tools/blender/bake_layout.py`（UV 规则，烘焙和导出共用）、`tools/blender/bake_shot.py`、`addons/vitrine/shaders/baked_light.gdshader` 和配方、`assets/local/cassette/bake_0026*`（不进仓库）。
- 改：`tools/blender/export_glb.py`（加 UV2）、`lab/archive_array.gd`、`lab/archive_cassette.gd`、`lab/shots/array_0026.tscn`。
- 不动：`cassette_materials.py`、`look.py`、`build_*.py`、`cassette.blend`（烘焙在命令行进程里改内存，不存盘）；用户开着的 Blender；`project.godot`；`addons/godot_ai/`；0:24、0:31、0:33、面板、`glass_test` 的观感（改完截图确认）。旧配方（`array_*_0026`、`glass_cover_0026`、`cassette_block_0026`）和着色器里的近似项先留着，验收后主会话清理。

## 第 0 步：参考帧

从保存的文件渲一张 Cycles 参考，这是传递是否忠实的标准：

```bash
"C:/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b assets/local/cassette/cassette.blend -P tools/blender/render_shot.py -- --scene Shot_0026 --samples 128 --out captures/cassette/v6_26.png
```

## 第 1 步：UV 规则

在**应用 Bevel 之后**的网格上按面法线的主轴分块（Bevel 新面的 UV 插值会跨块，不能先分 UV 再应用）。规则写在 `bake_layout.py`，烘焙和导出调同一个函数，保证 Godot 查到的和烘的是同一个位置。

一块盒子一个 tile，tile 里分块，都用 PC 坐标（见 `cassette-godot.md` 第 1 步）。参考密度：

| 块 | 范围 | 密度 |
|---|---|---|
| 正面（+h） | x 0–3000、y 0–2000 | 约 12 PC/texel |
| 顶面（y=0 这一面） | x、h | x 12、h 6 |
| 近端面（x=0）、远端面（x=3000） | y、h | y 8、h 6 |
| 方块、两颗螺丝 | 各分一小块 | 约 6 PC/texel |

背面、底面、内腔（`cst_ceil` 那个壳）这个机位看不到，不占空间，UV 指到 tile 里一个不用的角。块之间留边，`bake.margin` 往外扩，防止双线性和 mip 串色。

`export_glb.py` 把同样的 UV 写进 GLB 的 TEXCOORD_1。GLB 的盖板删了内腔，烘焙时内腔要留着（光要穿过它）。

## 第 2 步：烘焙

`tools/blender/bake_shot.py`，命令行跑，不存 .blend：

- 场景 `Shot_0026`。`-b` 时窗口场景是 `Box`，要切过去。设备按 `render_shot.py` 用 OptiX（只改这个进程的偏好，不存回去）。
- **每块盒子建一个真物体**：把 Cover（应用 Bevel）、Block、两颗螺丝合成一个网格，所有盒子共用这份数据，位置和原来的实例一样，`pass_index = 1`。部件都在局部原点，配方用的 Object 坐标不变。把 `Shot_ArrayUnit` 里的这些部件去掉，免得重复。发光条（`GoldCore*`、`GoldLine*`）留着。
- **关掉屏幕淡出，只关这一项**：把节点组 `FX_CameraFog` 里 Map Range 的 `To Max` 改成 0。不能动 `scene['fog']`（它还管端面散射层、腔壁、不透明件底色），也不能动 `pass_index`（它管吸收）。
- 每个相关材质（`M_Resin`、`M_Block`、`M_Screw`、`M_ScrewSlot`）加一个不连线的贴图节点设为活动，每块盒子烘之前把图换成它的 tile。图用浮点、不做色彩转换。
- 设置：`type='COMBINED'`，pass 全开，`scene.render.bake.view_from = 'ACTIVE_CAMERA'`（朝解算机位的出射光，透射的方向才对）。第 4 步会比较它和 `ABOVE_SURFACE`。
- 每个 tile 存成 `.npy`，**可以断点续烘**。全部烘完再拼成图集。
- Bake 不走降噪器。噪点先看实际情况再定：多采样、拼图前按块做一点模糊，或者用 OIDN。
- 色彩：第六轮是 `Standard` 视图，曝光 0，所以显示线性值 = 辐射度 clamp 到 1。图集存 8 位 sRGB PNG（显示值，精度够），`assets/local/cassette/bake_0026.png`，旁边一个 JSON 记网格、tile 大小、盒子数。

阵列共 234 块（`shots/0026.json`）。**先只烘 5 块**（比如 r=1 的 k=1–3、r=2 的 k=1–2）做第 3 步的可行性验证，走通再全烘。全烘放后台，写日志。

## 第 3 步：Godot

- **新着色器 `baked_light`**：`unshaded`。读图集得显示线性值；屏幕淡出在显示线性空间混（`cassette_materials.FOG` 的参数可以直接用，不用重拟合，混向 `FOG_COLOR`）；再 `vt_display_to_scene` 输出。这样也解决了现在"淡出先吃掉对比度"的问题。着色器不提品牌，图集运行时传入。
- **`ArchiveArray`**：加 `bake_file`。非空时用 `Image.load_from_file` 读（`assets/local` 有 `.gdignore`），建贴图，塞给材质；`INSTANCE_CUSTOM.a` 存 tile 序号（`plates` 的顺序）；不建点光。文件没有或盒子数对不上就 `push_error` 写清楚怎么生成，不留回退路径。
- **`array_0026.tscn`**：阵列所有表面都用新配方。先不动抽出盒，把阵列的传递验证完。

**可行性判断（5 块）**：裁放大图并排看 Godot 和 `v6_26.png`，再量 `grid_eval.py`。颜色、软影、端面都对得上（差 5 级以内）就继续。差得多先查原因（色彩转换、bake 和 render 的差异、UV 错位）。如果这条路走不通，**停下来报告原因，不要退回去继续调近似项**。

## 第 4 步：全烘和抽出盒

1. 比较 `ACTIVE_CAMERA` 和 `ABOVE_SURFACE`：5 块各烘一次，在 00:26 比，再把相机挪几度比一次（`--node.Camera:...` 覆盖，或 `--orbit`）。挑结果好的，理由写进记录。
2. 全烘 234 块。
3. **抽出盒**：Cover、Block、螺丝用同样方式烘到单独一张图（密度高 3–4 倍，`pass_index` 保持 0，`bake_0026_pulled.png`）。Godot 里这个镜头的盒身用 `baked_light`（`fade` 关掉）；卷盘、薄膜已经烘在里面，隐藏；标签照旧走 `label_paper` 画在最上面；`Lettering` 看图决定。盒身不再是 L2，这个镜头没有别的磨砂噪声就关掉 TAA。`ArchiveCassette` 的改动保持最小，其他镜头的走法不变。

## 第 5 步：可选的细节

都看放大图和原片比，更接近才留：

- **板面的色带**：原片像白玉，有弯曲、分叉的纹。Cycles 第六轮没有。可以在 `baked_light` 里乘一层低幅度（±3% 以内）的扭曲噪声，每块不同，只在大面上。
- **颗粒**：`film_finish` 的 `grain_strength` 0.018 比原片明显（空白背景 std 1.4，原片 0.3–1.1，放大后是一层麻点）。如果要改，给 `LabShot` 加镜头级覆盖，面板不能变。

## 验收

- `captures/array_0026_stack.jpg`（上原片、下 Godot，各 1280×720）、`array_0026_zoom.jpg`（裁 x500–1000、y300–800，×1.6，左原片右 Godot）、`array_0026_vs_cycles.jpg`（同样裁切，左 Cycles 右 Godot）。
- 量（`S` 是下面的 scratchpad）：

```bash
PYTHONIOENCODING=utf-8 PYTHONUTF8=1 "$S/venv/Scripts/python.exe" tools/blender/solve/light_scan/grid_eval.py captures/array_0026.png captures/cassette/v6_26.png --diff "$S/diff_cycles.jpg"
PYTHONIOENCODING=utf-8 PYTHONUTF8=1 "$S/venv/Scripts/python.exe" tools/blender/solve/light_scan/grid_eval.py captures/array_0026.png
```

  对 Cycles 的目标：全图 |dL| 3 以内，阵列区分格对比度比 0.85–1.15。对原片：不差于现在（|dL| 6.3）。放大图和参考差得远时，数字过了也不算过。
- `--benchmark=300`：`array_0026` 不低于现在的 232 太多，低于 60 要写出来。其他镜头截图和改动前比，`array`、`glass_test` 带抖动，低通后比。

## 约束

- GDScript 带类型，注释和文档用简体中文。颜色、尺寸不硬编码，配方在 `materials/*.tres`。元件库不依赖 `assets/local`，只有 `lab/` 可以。
- 不 commit。不开新子代理。不用 Blender MCP。不改 `docs/PLAN.md`（主会话改）。不硬删文件。
- scratchpad：`S="<本地临时目录>"`，Python 用 `$S/venv/Scripts/python.exe`（cv2 不认中文路径：`np.fromfile` + `imdecode`，`imencode` + `open`）。这台机器裸 `python` 会挂住。
- 截图 `tools/capture.sh <镜头名>`；命令行覆盖见 `lab/lab.gd` 头注释。

## 记录

日期 2026-11-05。

### 结论

走通了，第 0–5 步都做了（第 5 步的色带试过没留）。00:26 的阵列和抽出盒现在显示的就是 Cycles 第六轮的光，放大比基本看不出差别：`captures/array_0026_vs_cycles.jpg`。

这一节的数字是换淡出之前量的（当时淡出和 Cycles 同一份），验证的是光传得准不准。换淡出之后的结果见下面的"主会话验收"。

- **对 Cycles**（`grid_eval.py`，遮 UI）：全图 |dL| 0.91，P5…P95 −1.7…+2.3，R−B 差 +0.24。分格对比度比：阵列区 0.91–1.14，只有含标签的一格 1.23（标签走 `label_paper`，比 Cycles 锐，Cycles 的标签被像素滤波和降噪器糊了一点）；最上一排是空白背景，1.05–1.12 是颗粒。每格 dL 都在 ±1 内。
- **对原片**：|dL| 6.12，P5…P95 −12.3…+15.3，R−B 差 −3.5（Godot 第一版 6.3、+0.4；Cycles 对原片 6.10、−3.8）。亮度分布和 Cycles 一样，所以这些差距都是第六轮自己的。比第一版冷一点：第一版的暖度是按原片的显示值给的。
- **帧率** 592 fps（RTX 4060 Ti，1080p，MSAA 4x，不开 TAA，`--benchmark=1000`，Godot 编辑器和用户的 Blender 都开着）。原来 232。不受光、没有屏幕纹理、实例从 234 降到 136。
- **可行性判断**（5 块，第 3 步）：第一次传过来就是 |dL| 1.80、P5…P95 −3…+4、R−B 30.7 对 30.5、对比度比 0.97，软影、端面都对得上。后面的工作都在修放大才看得见的问题（坑 3–5、8，和方案不同的第 1、5 条）。修完 1.05（关颗粒量的）。
- **其他镜头**（低通 σ2 后和改动前的截图比）：`cassette_frosted`、`cassette_clear`、`panel` 平均差 0.00；`glass_test` 0.00；`array` 0.23（抖动，最大 3.7）。切镜头后 `film_finish` 的覆盖恢复，`panel` 没变（实测，先加载 `array_0026` 再加载 `panel`）。
- 文件没有、盒子数对不上都按方案报错，不回退（实测）。

用法（从项目根目录，`blender` 是完整路径）。**第七轮改了三处**：当时的正式文件是副本 `cassette_r7.blend`（现在已换回 `cassette.blend`）；`--assemble` 默认出 `bake_0026_base.png`，再 `--lines` 乘刻线才是 Godot 读的 `bake_0026.png`；第二遍的盒子按新的淡出重新选过。下面这段是第六轮的原样，第七轮的命令见 `cassette-recipe7.md` 的阶段 2。

```bash
blender -b assets/local/cassette/cassette.blend -P tools/blender/export_glb.py                         # UV 规则变了才要
blender -b assets/local/cassette/cassette.blend -P tools/blender/bake_shot.py -- --aux --scale 2
blender -b assets/local/cassette/cassette.blend -P tools/blender/bake_shot.py -- --plates visible --samples 128 --scale 2 --clamp 100
blender -b assets/local/cassette/cassette.blend -P tools/blender/bake_shot.py -- --plates "<中间 69 块>" --samples 128 --scale 2 --clamp 100 --seed 1000 --tiles assets/local/cassette/bake_0026_tiles2
blender -b -P tools/blender/bake_shot.py -- --assemble --extra-tiles assets/local/cassette/bake_0026_tiles2
blender -b assets/local/cassette/cassette.blend -P tools/blender/bake_shot.py -- --pulled --aux --scale 4
blender -b assets/local/cassette/cassette.blend -P tools/blender/bake_shot.py -- --pulled --samples 256 --scale 4 --clamp 100
blender -b -P tools/blender/bake_shot.py -- --assemble --pulled
```

中间 69 块（1 − f ≥ 0.7，f 是盒子画内部分淡出最少处的淡出值）：`2,8 2,7 2,6 2,5 2,4 2,3 2,2 1,10 1,9 1,8 1,7 1,6 1,5 1,4 1,3 1,2 1,1 0,6 0,5 0,4 0,3 1,11 0,7 2,9 0,2 2,1 0,-3 0,-2 0,1 0,-4 0,8 0,-1 0,-5 2,10 2,0 1,12 1,-1 0,-6 0,0 1,-2 0,9 0,-7 1,-3 2,-1 0,-8 2,11 1,-4 1,13 0,10 1,-5 0,-9 2,-2 1,-6 0,-10 1,-7 2,12 0,11 1,-8 0,-11 2,-3 1,-9 1,14 0,-12 1,-10 0,12 0,-13 2,-4 2,13 1,-11`。

配方、光改了要全部重烘（约 55 分钟），图集不会自动失效，也没有检查。

### 和方案不同的地方

1. **镜头整个在显示线性空间，`baked_light` 不反算成场景值**（方案是 `vt_display_to_scene` 输出）。5 块的量化已经过了，但放大看挨着亮端面的边上有一串橙色虚线：MSAA 在 3D 视口里解析，用的是场景值，部分覆盖的像素按场景值平均后再过曲线，比显示线性里平均亮得多（实测 (241,204,169) 对 Cycles (204,186,168)，R 差 37 级）。改法：`film_finish` 加 `tone_bypass`（不做曲线，只编码），`baked_light` 和标签直接输出显示线性值，雾的能量 1。边缘和 Cycles 一样按显示线性混了。代价：这个镜头不能再放走光照的物件。
2. **远端面不烘**。相机在 x≈−36.6，所有盒子的远端面（x=3000）都背对相机（量过，0 块看得到）。它和背面、底面、内腔一起退化成一个点，tile 从 280 高省到 256。
3. **图集只放外框在画内的盒子**：234 块里 136 块，每块 512×512，图集 12×12 = 6144²。`bake_0026.json` 的 `tile_of_plate` 按 `plates` 的顺序记 tile 序号，没烘的 −1，`ArchiveArray` 不画它们（实例也从 234 降到 136）。方案是 234 个 tile 按 `plates` 顺序排。
4. **密度比参考高一倍**（`--scale 2`：正面 6、顶面 x 6 h 3、近端面 y 4 h 3、方块 3、螺丝 2 PC/texel）。12 PC/texel 时端面的接缝、亮条糊掉。这个密度在屏幕上约 1–2 px/texel。抽出盒 `--scale 4`（正面 3 PC/texel）。
5. **Bevel 不烘**：倒角只有 1.5 PC，比 texel 窄，texel 中心正好压在倒角边界上时一会儿在倒角上、一会儿在平面上，边缘是虚线。块的范围从平面算起（去掉两头 1.5 PC），倒角的点夹到块边上，显示紧挨着的平面的颜色。倒角在屏幕上不到半个像素，放大比没看出缺东西。
   方块朝 −X 的侧面也不单独烘，归到方块顶面。它藏在盖板里，只从安装槽倒角的缝里露一点；Cycles 里盖板是透的，看不出来，Godot 里盖板不透，它又暗（`side_shot` 0.5），读成方块边上一串暗点。
6. **降噪走 OIDN，流程比方案多几步**：bake 的 `margin` 设 0，自己补洞（方案是 `bake.margin`）。每个 tile：去萤火虫 → 洞里填低通值 → 块四周镜像 → OIDN（HDR，带辅助图）→ 只留真烘到的 texel → 从它们往外扩。原因见下面的坑 3、4、5。OIDN 直接用 ctypes 调 Blender 自带的 DLL，CPU 上跑。
7. **单个采样的间接光钳到 100**（`--clamp 100`）。方案没提。256 采样时最亮的 texel 有 7（单个采样上千）。同一个 tile 对照 1024 采样不钳：钳 100 亮度 −0.2%…−0.7%，钳 30 −2%…−4%，钳 10 −10%…−13%。
8. **卷盘、薄膜之外，滑块、浮雕字也不画**。滑块嵌在盖板的槽里，投影算下来这个机位被前面的盒子挡住。浮雕字磨砂态 alpha 0.012，Cycles 里几乎看不到；Godot 透明通道里混出来是一层麻点。原片这里的字是看得出来的暗字，Cycles 第六轮就没有，这次没补。
9. **背景色改成 `FOG_COLOR`**（(235,230,226)，和淡出混向的颜色一致），原来是 (235,230,224)。泛光关了（Cycles 没有泛光）。
10. **改了影响范围之外的文件**：`addons/vitrine/post/film_finish.gdshader`（`tone_bypass`，默认关）、`addons/vitrine/shaders/cassette_label.gdshader`（同名开关）、`lab/shot.gd` 和 `lab/lab.gd`（`film_overrides`）。其他镜头不开，截图没变。

### 参数

| 项 | 值 |
|---|---|
| 阵列烘焙 | `--plates visible --samples 128 --scale 2 --clamp 100`，`ACTIVE_CAMERA`。136 块 33 分钟（每块约 14 s，头几分钟和抽出盒抢显卡）。画面中间淡出少的 69 块（`1 − f` ≥ 0.7）再烘一遍独立种子（`--seed 1000`，目录 `bake_0026_tiles2`），拼图时 `--extra-tiles` 取平均 |
| 抽出盒烘焙 | `--pulled --samples 256 --scale 4 --clamp 100`，约 2.5 分钟（和阵列抢显卡时 4 分钟） |
| 辅助图 | `--aux`，16 采样，法线 + 颜色（漫反射 + 透射的 COLOR），每种尺寸烘一次，放在 tile 目录里 |
| 去萤火虫 | 亮度 > 3 × 周围 5×5 中值 + 0.05 的 texel 换成中值 |
| OIDN | `hdr`、`cleanAux`。颜色辅助图所有块都用。法线辅助图：近端面、方块、螺丝全用；正面、顶面按 0.25 混（坑 5）。镜像宽度 16 × scale texel。之后近端面、顶面再沿长边方向一维高斯（σ 1.25、1 × scale texel） |
| 产物 | `assets/local/cassette/bake_0026.png`（6144²，27 MB，显存约 200 MB）+ `.json`；`bake_0026_pulled.png`（1024²，0.6 MB）+ `.json`；tile 在 `bake_0026_tiles`、`bake_0026_tiles2`、`bake_0026_pulled_tiles`（约 870 MB，只有重拼才要）。镜头启动约 4 秒 |
| `baked_light_0026` | 混向 `FOG_COLOR`。淡出的形状和混合方式验收时换了，见"主会话验收"，不再和 `cassette_materials.FOG` 一致。Cycles 里的淡出只影响预览渲染，烘的时候是关的 |
| `array_0026` | `film_overrides`：`tone_bypass` 开，`vignette_strength` 0、`aberration_px` 0（Cycles 没有这两项），`grain_strength` 0.005（见第 5 步）。环境：`fog_light_energy` 1，`glow_enabled` 关。不开 TAA |

### 第 4 步第 1 项：`ACTIVE_CAMERA` 和 `ABOVE_SURFACE`

5 块盒子的范围内（Godot 掩码定位，遮掉抽出盒，关颗粒），和同机位的 Cycles 比：

| | 00:26：平均绝对差 / P5…P95 / 对比度比 | 相机绕竖轴转 3°：同样三项 |
|---|---|---|
| `ACTIVE_CAMERA`（烘的是 00:26 机位） | 1.07 / −2.0…+2.7 / 0.96 | 1.06 / −2.3…+2.0 / 0.96 |
| `ABOVE_SURFACE` | 16.7 / −20…+55 / 1.68 | 16.3 / −19…+55 / 1.65 |

选 `ACTIVE_CAMERA`：这个材质的出射光强烈依赖方向（掠射时界面反射、粗糙透射），`ABOVE_SURFACE` 烘的是正对表面看的光，端面和顶面差很多。转 3° 时烘在 00:26 的结果照样对得上，所以小幅运动是能看的。更大的角度没测。

### 坑

1. `bpy.ops.object.bake` 没有 `view_from` 参数，要设 `scene.render.bake.view_from`。
2. `-b` 打开文件后，非活动场景的物体 `matrix_world` 没更新，读出来是单位阵（相机"在原点"，这时算的可见性和渲染都是错的，还不报错）。要改相机用 `matrix_basis`。
3. **补洞不能直接往外扩**：把噪点拉成条纹，降噪器当成结构留下来，读到块边时是一串虚线。洞里先填低通值，降噪后只留真烘到的 texel，再往外扩。
4. **OIDN 把图像最外一行抬亮**（5–10 级，噪点也压不住），块边、倒角读到的就是这一行。块四周镜像后再降噪，这一行就和里面一样了。
5. **法线辅助图会把比 texel 窄的 V 槽描成亮线**。抽出盒盒面上一条很亮的白线，Cycles（渲染走像素滤波和降噪器）几乎看不到；全不看法线，细线又没了。正面、顶面把两个结果按 0.25 混。近端面要全看法线，接缝才清楚。
6. `uv_layers.new()` 默认按面初始化，占位层每个面都不一样，glTF 导出时顶点全拆开（螺丝 992→3114）。要 `do_init=False`。
7. 测试时没烘的 tile 填纯洋红：显示值接近 1 反算成场景值很大，触发泛光，看起来像烘坏了。填暗一点。
8. **盒子外轮廓四角是半径 12 PC 的圆角**（`CORNER_PC`），比 texel 只宽两三倍。近端面块两头一格一个法线，降噪器看到法线在变就不压噪声。辅助图里把这几格按平面算。
9. 虚线、暗点这类问题先做一张"每块一个纯色"的图集（块外全黑）截一次，看画面上每个像素读的是哪一块，比猜快得多。
10. Cycles 同步时有警告 `Maximum number of closures exceeded: 79 > 64`（`M_Resin`）。渲染和烘焙都有，所以不影响传递是否忠实，但说明配方的闭包数超了限制。没查超出的部分丢了什么。

### 第 5 步

- **色带：试过，没留**（着色器里删了）。在 `baked_light` 里乘扭曲噪声（值噪声 + 域扭曲 + 脊状，每块不同，只在 +Z 大面）。±3% 放大比原片看不出来；±6% 只多了很淡的条纹；±10% 读得出，但是匀净的长条，不像原片那种有折线、分叉的带子，全图 |dL| 从 6.13 变成 6.17，分格对比度比也没动。原片的纹要靠更强的幅度和不一样的形状，方案的 ±3% 够不着。
- **颗粒：留了**。`film_overrides` 里 `grain_strength` 0.005，空白背景 std 0.44（原来 1.33，Cycles 0.39，原片 0.1–0.4）。暗角、色散也在这个镜头关了，Cycles 没有。

### 剩余差距

对 Cycles（`captures/array_0026_vs_cycles.jpg`、`$S/diff_cycles.jpg`）：

- **端面上的线比 Cycles 软**：Cycles 每条端面中间那条竖线更清楚。这个密度（h 3 PC/texel）加降噪只能到这样，再沿长边模糊了一点换干净。
- **抽出盒盒面的细线比 Cycles 明显**（内面板下沿那条），正面、顶面的法线混合是在"描成亮线"和"全没了"之间取的。阵列的板面上反过来，细线比 Cycles 淡。
- **螺丝的十字槽比 Cycles 深**：Cycles 里是一个亮椭圆，槽很淡。
- **导光条左段比 Cycles 暗 5 级**（250 对 255）：图集存的是截到 1 的显示值，淡出再混上去；Cycles 是先混后截，大于 1 的部分还留着。要修得让图集存大于 1 的值。
- **标签比 Cycles 锐，亮度按原片**（`label_gain` 没动）。方块、盒面、端面量下来和 Cycles 差 0–2 级。
- **倒角没有高光**（不到半个像素，放大比没看出来）。
- **景深**：Cycles f/4，最近、最远处有 1–2 px 虚化，Godot 没有。淡出盖住了大半，放大比没看出来。
- **噪声**：同一块烘两遍，降噪后差 1.3–2 级（std）。中间 69 块烘了两遍，淡出多的 67 块只有一遍，放大能看到端面上轻微的斑。

对原片：都是第六轮本来的差距。色带；原片更暖、对比更强的端面（右半边分格对比度比 0.3–0.7）；导光盒下方的暗字（Cycles 没有，这里也不画）；抽出盒端面的暖色。Cycles 动一处就要全部重烘。

### 没验证的

- 相机转动只测了绕竖轴 3°（5 块盒子）。更大的角度、动起来的观感都没看。这是烘在固定视角上的光，镜头动的那几秒不能直接用。
- 只在这台机器的 1080p 上跑过，1440p 没测。帧率是 Godot 编辑器和用户 Blender 都开着时测的。
- 编辑器里 F5 没跑，只跑了控制台版。godot-ai MCP 这次没连上（`scan` 返回没有会话），新文件还没有 `.uid`，编辑器下次获得焦点时会自动补。
- 闭包数超限的警告（坑 10）没查。

### 主会话验收（2026-11-05）

重跑复现：`array_0026` 截图和子代理的逐像素一致，`grid_eval.py` 对 Cycles 的数字一致；约 580 fps；其他镜头低通后和烘焙前的差异都是颗粒和抖动。代码核对：`assets/local` 只被 `lab/` 引用，运行时读；`project.godot`、`cassette.blend` 没改；烘焙产物被忽略。

**淡出换了（不用重烘）。** 缩小看全图时，线性淡出读成一个椭圆穹顶，穹顶外的板子几乎看不见；原片的板子一直看得到右上方。从无淡出的截图离线反算：原片在淡出区的对比度比亮度留得多。试了线性、编码空间、对数空间三种混法，都重新拟合形状：

| 混法 | \|dL\| | 对比度对数差 | R−B 差 |
|---|---|---|---|
| 线性、原来的形状（Cycles 的 FOG） | 5.51 | 0.69 | −3.3 |
| 线性、重拟合 | 4.64 | 0.51 | −2.9 |
| 编码空间、重拟合 | 4.53 | 0.45 | −1.7 |
| **对数空间、重拟合（采用）** | 4.52 | 0.42 | −0.9 |

（量在 1/3 分辨率，扣掉抽出盒和 UI。）对数空间的亮度、暖色、螺丝暗点都最接近。加旋转没有帮助：四个起点都收敛回 0。工具 `tools/blender/solve/light_scan/baked_fade_fit.py`。

`baked_light_0026`：`fade_center` (0.706, 0.269)，`fade_axes` (右 0.372, 左 1.189, 上 0.625, 下 0.282)，`fade_power` 2.668，`fade_range` (0.094, 1.035)。

对原片（`grid_eval.py` 全图）：|dL| 6.12 → **5.46**，P5…P95 −12.3…+15.3 → −11.0…+14.3，R−B 差 −3.5 → −1.6；第 2 排右半边的对比度比 0.29–0.47 → 0.63–0.79，最下一排右半边 0.28–0.79 → 0.41–0.92。

**清理**：`array_*_0026`、`glass_cover_0026`、`cassette_block_0026` 移到回收站；`frosted_resin_translucent` 删了 `deep_tint`、`core_fade_keep`、屏幕淡出；`glass_cover` 删了 `warm_spot`（`edge_frost_low`、`line_frost_gain` 另外的配方靠默认值在用，留着）；`array_0026.tscn` 删了灯、环境光、点光参数。第一版的数值留在 `cassette-godot.md` 的参数表。清理后所有镜头复测没变。

**还差的（对原片）**，都要改 Cycles 配方再重烘：

- 板面没有白玉纹。这是放大看最明显的差别。方案里 ±3% 的噪声够不着，要在配方里做，让它跟着光走。
- 端面对比弱：原片是硬边的白条加两侧暖色，这里软。
- 中上方的暗谷比原片亮（x 720–960、y 360–540 那一格 +16，R−B 也少）。淡出解释不了，是这里的光不够暗。
- 导光条的暖光没有散到旁边的板面和抽出盒的端面上。
- 螺丝读成一个亮椭圆，原片有暗的十字槽和高光。淡出区的板端比原片更显眼。
- 导光盒下方的暗字没有。

**限制要记住**：24–27s 是一个连续运动的镜头，相机动得不小（`array-0024.md`）。这一套烘焙只对 26.0s 的机位准。

### 第七轮（2026-11-05）

配方改了：导光盒整块亮，盒面的线在拼图集时乘。方案、证据、数字见 `cassette-recipe7.md`。和上面不同的地方：

- **当时的正式文件是副本 `cassette_r7.blend`**，用户开着 `cassette.blend`。2026-12-15 已换回：现在的 `cassette.blend` 就是第七轮的版本。
- **多一步**：`--assemble` 出 `bake_0026_base.png`（`bake_0026_pulled_base.png`），`--lines` 乘线才是 Godot 读的 `bake_0026.png`（`bake_0026_pulled.png`）。调线只重跑 `--lines`，参数在 `tools/blender/bake_lines_0026.json`。线的比例用到屏幕淡出系数，淡出重新拟合后要重跑。
- 第六轮的产物改名加 `_v6`，留着对比。
- `baked_light_0026` 重新拟合：`fade_center` (0.695, 0.263)，`fade_axes` (0.386, 1.215, 0.645, 0.269)，`fade_power` 2.420，`fade_range` (0.109, 1.045)。
- 上面"还差的"里：导光条的暖光散到旁边、抽出盒端面和下部的暖色，这轮做了。板面的纹做了线；低频的色带阶段 3 做了（下一条）。端面对比弱、暗谷、螺丝、暗字没动。
- **阶段 3：白玉纹也在 `--lines` 这一步**，不重烘，一轮约 1 分钟。乘三样：线（每条线自己的 x 表，去掉了 `x_ramp`、`wide_left`）、顶面的 h 剖面（h≈72 一条细暗线，暗谷里成对的细线就是它，`top_profile`，`light_scan/top_profile.py` 量）、色带（`grain`，只用 numpy，种子固定）。都带冷暖，幅度跟淡出走。上面"色带：试过，没留"是第六轮在着色器里做的，这次不走着色器。量到的和看图调的分别见 `cassette-recipe7.md` 的"阶段 3 记录"。阶段 2 的图集留了一份 `bake_0026_s2.png`、`bake_0026_pulled_s2.png`。
- 烘焙时间约 53 分钟，每块时间不变。帧率 590 fps（阶段 3 后 600 fps，着色器没动）。
- **阶段 5：世界光和阵列散射改了，全部重烘**（47 分钟）。暖穹顶加大冷背光加走道灯，阵列散射 0.75（单块 1.5 不变），补光、侧光、标签灯、端面灯去掉。`baked_light_0026` 重新拟合：`fade_center` (0.713, 0.268)，`fade_axes` (0.424, 1.355, 0.763, 0.325)，`fade_power` 2.499，`fade_range` (0.038, 0.890)。抽出盒 `fade_strength` 0.3，形状同阵列。`--lines` 多了导光条旁边按面、按 k 的颜色系数（`gold_side`）。阶段 3 的产物加 `_r7s3` 留着回退。全图 |dL| 4.95，帧率 575 fps，见 `cassette-recipe7.md` 的"阶段 5 记录"。暗谷光和材质解决不了。
- **低频修正（用户决定用）**：`--lines` 之后多一步 `tools/blender/bake_lf.py`（不用 Blender），按原片低频修正，出 `bake_0026_lf.png`、`bake_0024_lf.png`（配置 `bake_lf_0026.json`、`bake_lf_0024.json`），`array_0026`、`array` 读它们。是修图，不是物理；物理版图集不动，把镜头的 `bake_file` 指回去就是物理版。全图 |dL| 00:26 4.95 → 2.89，00:24 4.89 → 2.86（都是对着这一帧修的）；留出：27.0s 3.97 → 3.14（方块带上之前量的），26.0 的修正搬到 24.0 是 4.89 → 4.48。`--lines`、淡出、光改了都要重跑。做法和验证见 `cassette-recipe7.md` 的"主会话验收阶段 5"。

### 按别的排布烘（2026-11-06，`array-0024.md` 阶段 B）

`bake_shot.py --layout tools/blender/shots/0024.json`：四种模式（烘、辅助图、`--assemble`、`--lines`）都带上。文件名是排布名，tile 目录、图集默认 `bake_0024*`，线的配置默认 `bake_lines_0024.json`，淡出默认 `baked_light_0024.tres`。不带 `--layout` 就是 00:26，结果一个字节不变（重跑 `--lines` 比过 md5）。

- 相机、抽出盒、阵列、发光面都在进程内存里摆（`place_layout`，和 `sky_render.py` 的 `move_to_layout` 一样），不存 `.blend`。都相对 00:26 的抽出盒摆，场景原点不动，局部灯才留在原地。
- 发光列按排布写在 `SHOT_GOLD`（k、排、亮度倍数）。发光面只有 r=−1、0、2、3 和抽出盒几片，r=1 借空着的。亮度在材质节点里，改完要 `build_all()`，所以 `disable_screen_fade()` 要在它之后。
- 排布文件里可以自带 `gold`（格式同 `SHOT_GOLD` 的一项，多一个 `pulled_sheet`：抽出盒那片留不留、留着就跟着盒子走）。动画的排布（`motion_*.json`，`motion_bake_plan.py` 写）用这个，文件名不用进 `SHOT_GOLD`。
- 排布的 `gold` 还可以带两项（`array-motion.md` M3，没有这两项和原来一字不差）：`slot_sheet`（槽里的片光，`add_slot_sheet`，值在 `cassette_materials.SLOT_SHEET`，世界固定、只有背面发光）；`pulled_motion`（动画的抽出盒材质，`PULLED_MOTION`：卷盘透射比指数、吸收、窄深槽透过比例、小卷盘内圈按半径加深加橙，只在进程内存里）。`--paper r,k`：同样的光下烘一片不透光的纸，打印颜色（标签纸，`array-motion.md` M3 第二轮）。
- `--lines` 的白玉纹增益默认按这一帧的淡出算。排布有 `grain_window` 或命令行带 `--grain-window t0,t1`（配 `--grain-motion 动画文件`）时，按这段时间里每个 texel 最小的淡出算（`bake_lines.min_fade`），动画的图集用这个，静帧不带。
- `bake_lf.py` 的 `outside_taper_px`：运动镜头的图集，这一刻在画外的盒子修正接着用边上的，离开画面这么多像素内渐变到 0。静帧配置不带。
- 一套烘焙约 52 分钟（抽出盒 105 s，阵列第一遍 143 块 1873 s，第二遍 71 块 962 s，拼图集 3 分钟）。
- 24.0 的传递误差：`_base` 对 Cycles 淡出之后 |dL| 0.56，不淡出 1.37。
