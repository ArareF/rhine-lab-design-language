# S1 分家

元件库标准化的施工记录（2026-11-23 至 11-24）。这是当时的记录，现状和还在的缺口看 `docs/LIBRARY.md`。

### 现状（2026-11-23 量的）

- `addons/vitrine/materials/` 有 59 个配方。库里的组件一个都不引用它们，全部只被 `lab/` 用。
- `lab/` 引用材质的写法：`.gd` 里 `preload("res://addons/vitrine/materials/<名字>.tres")`；`.tscn` 里的 `ext_resource`；`lab/lab.gd` 的 `MATERIALS_DIR` 拼名字（命令行 `--mat.<材质名>.<参数>` 覆盖用）。
- **材质没有 uid**：59 个 `.tres` 文件头都不带 uid，也没有伴随文件，引用全靠路径。漏改一处就是加载失败。
- `tools/blender/` 下有 10 个 `bake_lf_*.json` 和 5 个 Python 脚本写着或拼着材质路径；其中 `solve/write_motion_tracks.py` 会整个重写 `.tres`，其余只读。
- `tokens.gd` 里 `BACKDROP_`、`STATUS_`、`SECTION_`、`PROGRESS_`、`CAPTION_` 五个前缀共 10 个常量，库里没人用，只有 `lab/flat/` 下 8 个文件用（21 处）。

### 归类的决定（主会话 2026-11-23 定）

子代理读完 59 个文件后：32 个明确搬走，20 个明确留下，7 个拿不准。拿不准的这样定：

- **档案盒的零件配方搬走**：`glass_cover`、`label_paper`、`label_ink`、`fastener_metal`、`fastener_slot`。它们的数是这只盒子模型上的坐标或原片实测的显示值，离开这只模型用不了。着色器（`glass_cover.gdshader` 等）留在库里，库里要不要一份不依赖这只模型的磨砂↔清晰配方，S3 做展示场景时定。
- **网格地面留下**：`grid_floor`、`grid_floor_dark`。配方里存着两幕的摆放位置，S2 再处理。
- **没人引用的两个留下**：`amber_light_strip`、`frosted_resin_corner`，不删。

合计搬 37 个，留 22 个。

### 要做的

1. **给 59 个材质逐个归类**。读每个 `.tres`（着色器和参数），按上面的规则定去留，出一张表：名字、去留、一句理由。主会话的初步判断：`baked_light_*`、`*_act`、`array_*_box`、`cassette_*`、`reel_decal`、`slot_label_paper` 搬走；其余留下。这只是按名字猜的，以读文件为准。
2. **搬**。搬走的放 `lab/materials/`。改掉所有引用：`.gd`、`.tscn`、`tools/` 下的脚本和配置（包括拼出来的路径和写死的名字）。`--mat.<材质名>` 两个目录都要能找到：两个目录不许有同名文件，先用 `ResourceLoader.exists` 判断再 `load`。
3. **搬常量**。上面五个前缀的常量搬到 `lab/` 下一个新的常量脚本（带 `class_name`），`lab/` 里的引用跟着改。先核对这五个前缀确实没有库内引用；有的话留着，记下来。颜色（`COLOR_*`）、字样（`STYLE_*`）这一步不动，即使只有 `lab/` 在用。
4. **文档跟上**。`CLAUDE.md` 的目录表和「单一事实来源」、`docs/PV-MAP.md` 元件清单的「入库」状态、`docs/DESIGN.md` 里提到的路径，凡是因为这次搬动不再成立的，改成现状。`docs/lab-notes/` 是当时的记录，不改。
5. **回归**。按上面的办法截一套，和 `base_fx` 比。

### 不要做的

- 不改任何着色器参数、常量的数值、组件的行为。这一步只挪位置和改引用。
- 不提交 git，不动 `project.godot`，不动 `addons/godot_ai/`。
- 不删文件。看起来没人用的材质也先按归类搬或留，在结果里列出来。

### 结果

已验收（2026-11-23）：画面没变。

#### 搬了什么

材质 37 个搬到 `lab/materials/`，22 个留在 `addons/vitrine/materials/`，两个目录没有同名文件。着色器没动，文件内容没动。

| 去留 | 名字 |
|---|---|
| 搬走：烘焙光（17） | `baked_light_0024`、`_0026`、`_pulled_0024`、`_pulled_0026`、`_pulled_motion`，`baked_light_motion_{v,cone,up}` 和它们的 `_quick`、`_quick2`、`_final` |
| 搬走：档案盒零件（16） | `glass_cover`、`glass_cover_act`，`cassette_block`、`cassette_block_clear`，`cassette_film`、`cassette_reel`、`cassette_reel_line`、`cassette_letter` 和它们的 `_act`，`fastener_metal`、`fastener_slot`、`label_paper`、`reel_decal` |
| 搬走：阵列（4） | `array_cover_box`、`array_block_box`、`label_ink`、`slot_label_paper` |
| 留下：通用质感（18） | `frosted_resin`、`glass_slab`、`glass_bead`、`glass_bead_clear`、`glass_pane`、`frost_film`、`card_resin`、`resin_plate`、`xray_shell`、`xray_shell_dark`、`solid_orange`、`solid_orange_dark`、`solid_white`、`liquid_matte`、`vein_shell`、`shard_crystal`、`ink`、`panel_board` |
| 留下：S2 再处理（2） | `grid_floor`、`grid_floor_dark` |
| 留下：没人引用（2） | `amber_light_strip`、`frosted_resin_corner` |

常量 10 个连同注释搬到 `lab/pv_layout.gd`（`class_name PvLayout`）：`CAPTION_ANCHOR`、`SECTION_TILE_SIZE`、`SECTION_TILE_Y`、`STATUS_BLOCK`、`STATUS_ANCHOR`、`BACKDROP_HEX_CELL`、`BACKDROP_HEX_LINE`、`BACKDROP_HEX_FADE`、`PROGRESS_BAR_SIZE`、`PROGRESS_BAR_OUTLINE`。数值没动。`tokens.gd` 少了 15 行，别的常量和注释没动。

#### 改了哪些引用

| 文件 | 改动 |
|---|---|
| `lab/archive_cassette.gd` | 9 处 `preload` 改到 `lab/materials/`（`ink` 仍在库里），开头的注释 |
| `lab/shots/` 下 10 个 `.tscn` | 40 行 `ext_resource` 的路径（`archive_act` 10、`array` 3、`array_0026` 2、`array_motion` 3、`array_motion_quick` 3、`array_motion_quick2` 4、`cassette_clear` 5、`cassette_frosted` 4、`glass_test` 2、`opening_act` 4） |
| `lab/lab.gd` | `MATERIALS_DIR` 改成 `MATERIALS_DIRS`（先库、后 `lab/materials/`），新增 `_material_path()`：先 `ResourceLoader.exists` 再 `load`；注释 |
| `lab/flat/` 下 8 个 `.gd` | 21 处 `VtTokens.<名字>` 改成 `PvLayout.<名字>`，按完整名字换的 |
| `tools/blender/bake_lf_*.json`（10 个） | `fade_recipe` |
| `tools/blender/` 下 5 个 `.py` | `bake_lines.py`、`bake_shot.py`、`solve/light_scan/recipe7_common.py`、`solve/motion_bake_plan.py`、`solve/write_motion_tracks.py` 里拼路径的那一处，加 3 处注释 |
| 文档 | `CLAUDE.md`（目录表两行、单一事实来源两条）、`docs/GLASS.md`（§4 开头、档案盒配方表的表头、阵列记录里的两个路径）、`docs/DESIGN.md`（「排版与平面层」开头、蜂窝那行）、`docs/PV-MAP.md`（磨砂↔清晰盖板那行） |

`--headless --import` 之后 Godot 自己生成了 4 个 uid 文件：`lab/pv_layout.gd.uid`，以及库里三个原来没有 uid 的着色器文件的（`shaders/shadow_catcher.gdshader.uid`、`shaders/shadow_proxy.gdshader.uid`、`sky/studio_env.gdshaderinc.uid`）。后三个和这次改动无关，是跑 import 顺带出来的。

#### 回归以外的检查

- `--headless --import`：输出里没有 error、warning，`PvLayout` 进了类名表。
- `addons/vitrine/` 和 `lab/` 里 314 处 `res://` 资源路径，文件全部存在。
- `--mat.` 覆盖：只给名字能找到 `lab/materials/` 里的（`--mat.baked_light_0026.fade_strength=0.0`，画面差 31.4）；带路径的写法结果一样（差 0.000）；库里的照旧（`--mat.glass_slab.milk_amount=1.0`，差 2.1）；名字不存在时只报一条 `覆盖：找不到着色器材质 no_such_recipe`，没有引擎的加载错误。
- Python 路径（回归测不到的部分）：写了一段只读检查，不 import 那些脚本（它们要 bpy、cv2、scipy），用 `ast` 把源码里拼路径的语句和读配方的 `fade_recipe` 函数原样取出来执行。结果：
  - 10 个 `bake_lf_*.json` 的 `fade_recipe`：都在 `lab/materials/`，都读得出淡出参数。
  - `bake_lines.FADE_RECIPE`、`recipe7_common.TRES`：`lab/materials/baked_light_0026.tres`，在。
  - `bake_shot.py --fade` 的默认值：源码是 `os.path.join(ROOT, 'lab', 'materials', 'baked_light_%s.tres' % LAYOUT_NAME)`；`shots/` 下 48 个排布里有同名配方的 6 个（`0024`、`0026`、`motion_v`、`motion_cone`、`motion_up_final`、`motion_up_quick`），和搬之前一样。
  - `motion_bake_plan.py`：写死的 `baked_light_0024`、`baked_light_0026` 都在，用它自己的函数读得出来。
  - `write_motion_tracks.py`：3 个名字 × 4 个后缀共 12 个输出文件都落在 `lab/materials/` 里已有的文件上；它写进配方的着色器路径 `addons/vitrine/shaders/baked_light.gdshader` 在。
  - 两个目录同名的文件：没有。结论：全部在。
  - 没有真的跑烘焙。检查脚本在会话的临时目录里，没留下。

#### 回归

整理前的代码截 `base_fx`，搬完的代码截 `s1_fx`，都带 `--fixed-fps 60`。61 张里 52 张逐像素相同，9 张在抖动内（最大的一张：0.19% 的像素差 1–4 级），不同 0 张。

这 9 张用新旧代码各重截两次交叉比过：同一份代码自己两次之间的差，和新旧代码之间的差一样大；其中 3 张重截后新旧逐像素相同。

子代理最初用不带 `--fixed-fps` 的办法截，12 张被标成超过噪声底，逐张排查后确认是截图办法自己的晃动（颗粒按真实时间取帧号、镜头按真实时间走）。回归办法因此改成了现在这样。

#### 留着没处理的

- `tokens.gd` 里「科室档案的固定版面」这个小标题下面只剩 `COLUMN_*`（S2 已经连小标题一起收进 `VtConsoleColumn`）。
- `tools/blender/solve/light_eval.py` 里把 `baked_light_0026` 的淡出数值抄了一份写死在代码里（`BAKED_FADE`），和现在配方里的数不一样。它不读文件，这次没碰。
- 检查 Python 路径的脚本没放进项目。以后再搬烘焙用的配方，要重新核对 `tools/blender/` 里拼出来的路径。
