# 读片与解算脚本

原片帧、校正图都只在本地。脚本默认在同一目录下读写 `seq/`、`seq2/`、`out/`，依赖 OpenCV（contrib）、numpy、scipy，放独立 venv。

在项目根目录下运行：脚本里的项目路径写的是 `.`，中间文件（抽出的帧、对比图）放在项目根的 `scratch/`（不进仓库）。

| 脚本 | 作用 |
|---|---|
| `enh.py`、`tile.py`、`pnp.py` | CLAHE、带坐标刻度的放大、PnP 工具 |
| `rectify_register.py` → `rectify_refine_ecc.py` → `rectify_mosaic.py` → `rectify_base_clahe.py` | 35s 推近帧配准、校正、拼图 |
| `ov_layout.py` | 把 `cassette_layout.py` 画回校正图检查 |
| `measure_reels.py` | 量卷盘透射比，写 `assets/local/cassette/reels_T.json` |
| `solve_0026_heights.py` | 00:26 平差，各部件高度当未知量（反解盒厚的依据） |
| `solve_0026.py`、`solve_0026_rows.py`、`write_shot_0026.py` | 定高度后解机位、每排每盒摆放，写 `shots/0026.json` |
| `align_plates.py` | 按原片校正 `shots/0026.json` 每块盒子的 dy、dz（边缘匹配）。`write_shot_0026.py` 重跑后要再跑它 |
| `solve_holdout.py`、`write_holdout.py`、`solve_holdout_31.py` | 留出帧只解机位，写 `shots/holdout.json` |
| `path_common.py` | 24–27s 路径解算共用：投影、把盒子画成面（画家算法）、边缘 NCC 窗口、角点表 |
| `track_camera.py` | 从 26.0s 逐帧跟踪到别的时刻，联合解相机、每块 dy、抽出盒（`--static` 只解相机） |
| `solve_path.py` | 取关键帧，量全部盒子的残差、扫焦距、解抽出盒，写 `shots/path_24_27.json` 和逐帧的 `path_24_27_frames.json` |
| `solve_plates.py`、`write_layout.py` | 波浪还在动的时刻：逐块量 dy（相邻盒子的原片样子当模板），插值，写 `shots/0024.json` 这样的完整排布 |
| `block_tops.py` | 方块亮顶面的投影和原片差多少，换算成 dy。淡出重的地方跟踪和 NCC 不准时用 |
| `fix_layout.py` | 排布的修正步骤：对着原片确认过的错，`write_layout.py` 之后跑，可以重复跑。记录见 `array-0024.md` 阶段 B。`0025.json` 整份换成 `motion_24_27.json` 的 25.0，`write_motion.py` 之后跑 |
| `refine_key.py` | 用全部盒子的残差再解一次相机和 dy（跟踪点集中在画面中间时相机有 0.3–0.45° 的误差） |
| `path_residuals.py`、`path_overlay.py` | 全部盒子的残差表、盒子轮廓叠原片 |
| `write_motion.py` | 写 `shots/motion_24_27.json`（`array_motion` 的唯一来源）：跟踪去噪成逐帧相机，抽出盒 dy 和第二段的切变，全部盒子的 dy(r,k,t)（V 的两条臂 + 进度 + 残差面），静止排布里外推的几段按多帧投票修。这部分用户确认过，已锁定；k<−20 的盒子追加在后面，不进解算。记录见 `array-motion.md` M1、M2 |
| `motion_bake_plan.py` | `array_motion` 两张图集的盒子清单：整段并集、哪些 tile 能从静帧抄、哪些要补烘（判据在文件头），写 `shots/motion_v.json`、`motion_cone.json`，`--fill` 把某张图集窗口外的 tile 抄成另一张的，`--pulled-layouts` 写抽出盒各高度的排布（M2）；`--new-layouts <后缀>` 写第三张（盒子升走以后）和抽出盒七个高度的排布，打印白玉纹的时间窗（M3） |
| `write_motion_tracks.py` | 把 `shots/motion_tracks.json` 里光的轨道（图集位置 0–2、淡出、抽出盒图集和淡出强度、标签亮度）写进 `motion_24_27.json` 的每一帧，顺带写 `baked_light_motion_v/cone/up.tres`。`write_motion.py` 之后要再跑。`--suffix _quick` 读写带后缀的一套，别的版本不动。`slot_paper` 是槽里那块盒子标签纸的颜色（`bake_shot.py --paper` 烘的） |
| `motion_fade_fit.py` | `array_motion` 的屏幕淡出：逐时刻拟合（`light_scan/baked_fade_fit.py` 的模型和分数），定 `atlas_mix`（`mix`，`--second` 试锥到第三张），平滑写轨道（`fit`，`--from` 只重拟合这之后），算留出帧（`check`），抽出盒的强度（`pulled`）。目录是 原片 A B C U 五个，`--suffix` 同上 |
| `motion_residuals.py` | `array_motion` 的几何验收：全部盒子的残差表（`path_residuals.py` 的量法）、抽出盒一张表、叠加图；`--godot` 再比真渲染的分格偏移和相邻帧亮度差 |
| `motion_vs.py` | `array_motion` 的并排视频、×0.25 慢放、50/50 叠化、验收时刻拼图（Godot 帧来自 `--node.Timeline:sequence_dir=`） |
| `hold_eval.py` | 烘焙光摆到别的相机或排布（Godot）对同样摆放的 Cycles：按面分开算误差，图集没有的盒子遮掉 |
| `light_eval.py` | Cycles 对原片：并排图、按面读颜色、画面中间的亮度和冷暖分布，可以离线加 `baked_light` 的淡出 |
| `thickness_t31.py`、`thickness_strip_31.py`、`thickness_model_vs_orig.py` | 盒厚复核：31.48s 端面剖面，投影盒背线和接缝线 |
| `gate1.py`、`gate23.py`、`ov_hold.py` | 验收对比图和线位误差 |
| `fogfit.py`、`fogfit2.py`、`sbs.py`、`crops.py` | 差值图、雾拟合、并排对比（第一轮用过，第二轮的光不再依赖） |
| `light_scan/grid_eval.py` | 分格比较截图和参考图：亮度差、冷暖差、对比度比，可出差值图，`--ui` 换 UI 矩形。量点过了也要看它 |
| `light_scan/face_stats.py` | 按面（顶面、近端面、正面）分区域比原片和截图的亮度分布、冷暖（默认 26.0s，`--layout`、`--ui` 换时刻） |
| `light_scan/baked_fade_fit.py` | 拟合 `baked_light` 的屏幕淡出，只调 Godot 配方，不用重烘 |
| `light_scan/plate_strips.py` | 把阵列每块盒子的正面校正到盒面坐标并排比，叠刻线，量线的深度和宽度（26.0s） |
| `light_scan/recipe7.py`、`recipe7_lib.py`、`recipe7_final.json` | 配方第七轮阶段 1 的实验，留作记录，正式流程不 import：不存盘地改场景后渲染（永远关屏幕淡出），配置项见 `recipe7_lib.apply()`。`--mask`、`--lineview` 出离线步骤要的遮罩。正式的配方在 `cassette_materials.py`、`build_shot_0026.py`，线在 `bake_lines.py`、`bake_lines_0026.json` |
| `light_scan/recipe7_fade.py`、`recipe7_common.py` | 离线套 `baked_light_0026` 的淡出（和 Godot 差不到 1 级），可选模拟拼图集时乘线。共用函数放 `recipe7_common.py`，不依赖 bpy、cv2 |
| `light_scan/recipe7_bake.py`、`recipe7_line_atlas.py`、`recipe7_show.py` | 用实验配方走真正的烘焙流程：先改场景再跑 `bake_shot.py`；图集上乘线；把图集贴回盒子显示，不用过 Godot |
| `light_scan/recipe7_probe.py`、`recipe7_vs.py` | 导光盒、旁边的盒子、抽出盒的量点；验收图 `full_vs`、`bar_vs`、`zoom_vs` |
| `light_scan/array_0026_vs.py` | 00:26 烘焙版的验收图（真的 Godot 截图）：`array_0026_stack`、`_zoom`、`_bar` |
| `light_scan/array_0024_vs.py` | 00:24 烘焙版（`array` 镜头）的验收图，出到 `captures/array0024/` |
| `light_scan/raw_zoom.py` | 白玉纹的验收图：三处裁切、×2 反差，原片 25.60 关键帧、26.0、我们，出 `captures/recipe7/raw_zoom.jpg` |
| `light_scan/grain_stats.py` | 色带的数字：校正到盒面坐标，每块的带通 std、走向，相邻盒子的相关，可出校正图。单帧的走向受压缩影响 |
| `light_scan/top_profile.py` | 量顶面沿 h 的剖面和冷暖斜率，`bake_lines_0026.json` 的 `top_profile` 是它的输出 |
| `light_scan/sky_render.py`、`fit_sky.py`、`sky_plot.py`、`stage4_light.json` | 配方第七轮阶段 4：进程内改世界、局部灯、吸收后渲染（`--basis` 出全球面基底），按像素解每区权重，画天空经纬图；实验配置 |
| `light_scan/hold_24.py`、`stage4_vs.py` | 阶段 4 的留出帧（发光列亮度、遮罩、套淡出、拼图）和 `full_vs`、`zoom_vs` |
| `light_scan/pulled_end.py`、`pulled_fade.py`、`front_y.py` | 抽出盒沿盒长的量点；离线试部分淡出；正面沿 y 的渐变（按遮挡截断，默认 26.0s，`--layout`、`--ui`、`--plates`、`--y-max` 换时刻） |
| `light_scan/implied_fade.py`、`fade_table.py`、`fade_track.py` | 淡出是什么：每个像素、每块盒子每个面隐含的 f；阵列静止时跟踪盒面点，判断淡出跟屏幕还是跟世界 |
| `light_scan/gold_side.py` | 导光盒旁边的账：有导光盒的排按 k、按面比亮度和 R−B，给 `bake_lines_0026.json` 的 `gold_side` |
| `light_scan/exp3.py` | 不存盘地改配方后渲染，EXP 环境变量传 JSON。下面的工具都靠它 |
| `light_scan/basis.py`、`fit_full.py`、`fit_to_exp.py`、`fit_run.sh`、`fit_common.py` | 00:26 全图拟合：渲基底（无淡出），解灯、颜色和淡出，转成实验配方真渲复核 |
| `light_scan/fit5.py` | Box 和 26s 的量点拟合，Box 的亮度还用它 |
| `light_scan/scan_side.sh`、`scan_key.sh` | 扫侧光、主光方向（路径写死在脚本头，用前改） |
| `light_scan/fit4.py`、`fit_final.py`、`fit_basis.py` | 前几轮的解算，基底不再对应现在的灯，留作记录 |
| `light_scan/eval5.py`、`evalx.py`、`teeth.py` | 第五轮验收：全图差值、分格对比度和清晰度、裁切；一行一个量点；端面随 k 的变化 |
| `light_scan/fade_map.py`、`basis_contrast.py`、`rect_crop.py` | 查淡出、每个基底的局部对比度、校正到盒面的裁切 |
| `light_scan/tooth.py`、`end_h_profile.py`、`yprof.py`、`pullface.py` | 第六轮：几何投到放大的齿上、端面沿 h 和沿 y 的剖面、抽出盒正面网格 |
| `light_scan/fade_est.py`、`fade_fit.py` | 从无淡出的渲染反算每处需要的淡出，再拟合超椭圆 |
| `light_scan/vs_all.py` | 生成 `captures/cassette/v6_*` 对比图 |
| `light_scan/eval4.py`、`heat26.py`、`zoom26.py`、`vs_zoom26.py`、`rectcmp.py` | 第四轮的自查：量点和校正盒面差、全图差值热图、放大裁切 |
| `light_scan/probes26_ext.py`、`end_y.py`、`pull_profile.py` | 26s 的分布：阵列扩展量点、端面沿 y、抽出盒沿 y（查亮带） |
| `light_scan/fog_fit.py` | 拟合 00:26 的屏幕椭圆暗角 |
| `light_scan/exp4.py` | 协调者的体积散射实验脚本，已经被写进材质，留作记录 |
| `light_scan/key_scan.py`、`sphere_basis.py`、`fit_sphere.py` | 主光方向扫描、全球面反向打光 |
| `light_scan/probes3.py`、`vs_v3.py`、`cmp.py`、`vs26.py` | 第三轮的量点、验收对比图 |
| `light_scan/reel_depth.py`、`reel_depth_clear.py`、`surface_ctrl.py`、`parallax_clear.py`、`control_fit.py`、`parallax_v3.py` | 卷盘深度：磨砂态互相关、清晰态视差、盒面对照 |
| `light_scan/reel_blur.py`、`end_profile.py` | 卷盘边缘软度、端面和顶面的厚度方向剖面 |
| `track_archive.py`、`track_archive_rect.py`、`write_archive_act.py` | R1 档案幕 28.2–46.36s 的相机：抽出盒角点跟踪、细矩形线拐角跟踪、手量关键帧，写 `shots/archive_act.json`（`docs/lab-notes/R1-archive.md`） |
| `write_opening_array.py`、`write_opening_flat.py` | R2 开场阵列段 20.84–23.84s：看片定的相机关键帧、外扩盒子、干净图集（`shots/opening_array.json`）；快速烘干净盒子用的平排布（`shots/opening_flat.json`）（`docs/lab-notes/R2-opening.md`） |
| `light_scan/` 其余脚本（`exp_light.py`、`scan.py`、`wv.py`、`probes.py`、`hprobes.py`、`final_meas.py`、`zoomcmp.py`、`backlight.py`、`sbs26.py`） | 第一、二轮的，依赖旧的光，不能直接用 |

抽帧用 ffmpeg，帧序列范围见 `docs/lab-notes/cassette-model.md`。
