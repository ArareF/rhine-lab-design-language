# P0-B 档案盒：磨砂↔清晰盖板与内部双环

对照金帧 pv_0031（磨砂）、pv_0033（清晰）。对比图：`captures/cassette_frosted_vs.jpg`、`captures/cassette_clear_vs.jpg`、`captures/cassette_reveal.jpg`（clarity 0 / 0.5 / 1）。每张金帧各迭代约 10 轮，收尾时用当时的默认管线（AgX）重截。

## 文件

| 文件 | 内容 |
|---|---|
| `addons/vitrine/shaders/glass_cover.gdshader` | L2 盖板：磨砂↔清晰、自上而下揭示 |
| `addons/vitrine/shaders/inner_glass.gdshader` | L1 内构玻璃：双环、刻线；橙色内嵌环共用 |
| `addons/vitrine/materials/glass_cover.tres`、`inner_glass.tres`、`amber_inlay.tres` | 上面两个着色器的配方 |
| `addons/vitrine/materials/cassette_frame_resin.tres` | 框架：`frosted_resin` 着色器的变体（更白、渐变更浅） |
| `addons/vitrine/materials/optical_diffuser.tres`、`inner_ceramic.tres`、`label_paper.tres`、`ink.tres`、`index_inlay.tres` | 背板、内部底座、标签纸、墨迹、角块（StandardMaterial3D） |
| `lab/archive_cassette.gd` | `ArchiveCassette`：加载模型、按材质名分配配方、解密线、`clarity` |
| `lab/shots/cassette_frosted.tscn`、`cassette_clear.tscn` | 两个镜头 |

螺丝沿用共用的 `fastener_metal.tres`。

## 档案盒组装（`ArchiveCassette`）

- 按材质名（去掉 `.0xx`）查表换 `material_override`：

| 材质名 | 配方 |
|---|---|
| Frosted_Polymer | glass_cover |
| Ivory_Edges | cassette_frame_resin |
| Optical_Edges、Subsurface_Optics、Optical_Film_Edge、Case_Engraving、Case_Engraving_Highlight、Moulded_Lettering | inner_glass |
| Optical_Film | optical_diffuser（连接两环的透明薄膜，pv_0033 里看不见，按背板处理让它融进去） |
| Amber_Optical_Inlay | amber_inlay |
| Optical_Diffuser | optical_diffuser |
| Internal_Ceramic | inner_ceramic |
| Printed_Label / Carbon_Ink | label_paper / ink |
| Index_Inlay、Champagne_Index | index_inlay |
| Titanium_Fasteners | fastener_metal |

- 调试渲染（按部件上纯色）看清了模型：Optical_Edges 不只是边，它是两环的主体正面加框架上的线条；Subsurface_Optics 是藏在它后面的分段弧；Optical_Film_Edge 是细轮廓线；Optical_Film 是两环之间的弯带。
- `clarity`（0–1）写到盖板的实例 uniform，多个档案盒可以共用一份材质。
- 解密线：盖板前表面上四个墨色方块（边长 0.1，距盖板边缘 0.42）加一条宽 0.02 的对角细条，沿「左下 → 右上」方块连线从 `decrypt_line_from` 画到 `decrypt_line_to`（pv_0031 实测 0.044 → 0.9）。三个属性和 `decrypt_marks_visible` 都能实时改，留给以后做「画线 → 收回中心」的动画（原片 0:32 线段向中心收拢后才揭示）。方块位置和线端点是用拟合出的相机把金帧里的像素反投影到盖板平面得到的。
- 标签、墨迹（含解密线）的材质开 `transparency = ALPHA`、`render_priority = 1`：放在透明通道、排在盖板之后画，不进屏幕纹理，磨砂不会把它们抹进去（见坑 3）。

## `glass_cover` 接口（进元件库）

```
frost   = 1 − reveal_mask(局部 y, clarity)
radius  = frost × min(frost_radius_min + gap × frost_spread, frost_radius)    // gap：玻璃到身后物体的视线深度差
ALBEDO  = milk_color × frost × milk_amount
EMISSION= 透射(vt_frosted_sample + Beer–Lambert) × (1 − F) × (1 − milk) + frost_glow_color × frost_glow_energy × frost
```

| uniform | 值 | 说明 |
|---|---|---|
| `clarity`（instance） | 0–1 | 揭示进度，`set_instance_shader_parameter` 设 |
| `frost_radius_min` / `frost_spread` / `frost_radius` | 0.02 / 0.3 / 0.2 | 磨砂半径：基础值、随间距增长、上限（上限 0.2 = 盖板高 5.4%） |
| `milk_color` / `milk_amount` | (0.93, 0.91, 0.89) / 0.15 | 乳白散射，受光 |
| `frost_glow_color` / `frost_glow_energy` | 同上 / 0.5 | 磨砂辉光（HDR），盖板比背景亮的来源 |
| `roughness_frost` / `roughness_clear` | 0.5 / 0.04 | |
| `refraction` | 0.006 | UV 单位 |
| `thickness` / `absorb_tint` | 0.032 / (0.94, 0.9, 0.84) | Beer–Lambert 暖色吸收 |
| `f0` / `specular` | 0.04 / 0.5 | |
| `reveal_bottom` / `reveal_top` / `reveal_feather` | 0 / 3.7 / 0.24 | 揭示区间（网格局部 y）和羽化宽度占比 |

揭示前沿：`edge = (1 − clarity)(1 + feather)`，`mask = smoothstep(edge − feather, edge, h)`，h 是归一化高度。clarity 0 全磨砂，1 全清晰，0.5 时正中间一半。

## `inner_glass` 接口

L1 不透明，用三项近似玻璃：正对视线的面自发光成「透过去看到的」背板色（`transmit_color × transmit_energy`），按 1 − NdotV 从 `rim_inner` 衰减到 `rim_outer`，倒角和内外圈就露出受光的 `base_color`，读成玻璃厚边的灰线；最外缘再加菲涅尔亮边（`edge_*`）；低粗糙度反射柔光箱。

| 配方 | base_color | transmit | rim | edge | glow |
|---|---|---|---|---|---|
| inner_glass | (0.74, 0.72, 0.71) | (0.93, 0.91, 0.89) × 1.1 | 0.2 → 0.6 | 0.4，幂 4 | — |
| amber_inlay | 莱茵橙 (0.72, 0.46, 0.25) = `#B87640`（模型原色） | (0.94, 0.85, 0.78) × 0.8 | 0.2 → 0.6 | 0.3 | 橙 × 0.08 |

DESIGN.md 的颜色表里还没有莱茵橙。金帧里透过玻璃看到的样子是很淡的杏色 `#DCBCA1`（pv_0033 小环）。

## 镜头

- 相机用 PnP 从金帧反解（螺丝、角块、标签、小环中心、四个方块，最小二乘），按影棚约定转内容、不转相机：

| 镜头 | 内容绕 Y | 仰角 | 距离 | 取景高 | 残差 |
|---|---|---|---|---|---|
| cassette_frosted（pv_0031） | +53.15° | 20.11° | 45.54 | 7.03 | 4.8px |
| cassette_clear（pv_0033） | +11.22° | 21.13° | 56.7 | 5.95 | 4.1px |

- 档案盒放在 Content 下 (0, 4.8, 0)；阵列复用 `ArchiveArray`，抬高 0.4，让前排盒顶挡住抽出盒的底边（pv_0033）。磨砂镜头 5 通道 × 31 盒、居中；清晰镜头 3 通道 × 31 盒、左移 5.1，抽出的盒在最右一条通道，右边空着（pv_0033 右侧没有阵列）。
- `environment_overrides`：`background_energy_multiplier` 2.0（见坑 5）；雾 48→64（磨砂）、58.5→62（清晰，雾从盒子正后方开始，背后干净）。
- 景深要包住整只盒子：斜 53° 时盒子的深度跨 40.5–45.5，近景深 39 / 过渡 3、远景深 47 / 过渡 8、amount 0.5；清晰镜头盒子 55.6–57.9，近 54、远 59。焦外雾化：焦点 43 / 56.7，近侧 3 内升到 0.9。
- 灯：沿用阵列的逆光、补光、透射平行光；磨砂镜头另加左侧平行光（方位 −40°、仰角 15°、能量 1.0），像产品摄影的白卡，专门照框架左侧面。
- 清晰镜头 `clarity` 0.65：pv_0033 本身是揭示中途，上半清楚，大环下半还是磨砂。

## AgX 标定（当前默认管线，同一套环境）

用无光照的 HDR 色块实测，后来调亮度都按它换算：

| 场景 HDR | 0.5 | 0.75 | 1.0 | 1.5 | 2.0 | 2.5 | 3.0 |
|---|---|---|---|---|---|---|---|
| 输出（8 位灰） | 171 | 193 | 205 | 222 | 232 | 239 | 246 |

背景 #EBE6E3 ≈ 2.0，磨砂盖板 #F0EAE7 ≈ 2.2，pv_0033 环身的灰边 #DDD5D2 ≈ 1.25。

## 和金帧的差距

区域均值（金帧 → 截图，8 位亮度）：

- pv_0031：盖板 235 → 236（±3）；大环影 225 → 227，小环影 220 → 216；背景 231 → 228。
- pv_0033：盒内空白 234 → 235，环身灰边 215 → 218，大环下半 229 → 223。

还差：

1. **框架侧面偏暗、偏宽**：侧面 234 → 226。模型盒厚 0.34，原片约 0.15（侧面带 18px，我们 30px），模型差异。
2. **环的玻璃感**：金帧的环能透过环身看到里面的分段弧和轮廓线，我们的 L1 近似只有灰边和亮边；小环外圈那道深灰轮廓偏淡。要更像，得让环身真正透明（多视口分层，GLASS.md §3）。
3. **印在盖板上的元素**：右下的「/////」斜纹和下面的短横线在原片里磨砂时也清楚，说明是印在盖板表面的；模型里它们在盒内（Optical_Edges、Internal_Ceramic），磨砂时被糊掉。竖排压纹「RHINE LAB, LLC.」比原片明显。
4. **标签**：模型的标签纸比原片窄，INFO 和 ∞ 落在纸外；原片的黑色条码块模型里没有。
5. **螺丝**：原片是白里带蓝的亮金属，我们偏暗。
6. **背景阵列**：比原片饱和、偏橙，也更实（共用树脂 + AgX 饱和度，归 P0-A2）；没有金色导光带；原片 pv_0031 的阵列更亮更雾。
7. **新调色管线**（`tonemap_mode` 0 + `film_finish` 的 `hdr_grade`）下试渲：背景对得上，盖板整体暗约 7 级，环影对比保持。切默认后把 `frost_glow_energy`、`inner_glass` 的 `transmit_energy` 和背板自发光各提约 15%。

## 坑

1. **磨砂半径不是 4–7%**：pv_0031 里双环影的边缘过渡只有 12–16px，折合模糊半径约为盖板高度的 1–2%。按 5% 的固定半径，环影糊成一团（边缘过渡 30px）。改成按「玻璃到身后物体的距离」放大模糊，也就是真实磨砂玻璃的规律：贴着的清楚，越远越糊。离盖板 0.06–0.17 的双环半径约 0.05–0.1（斜看时视线方向的间距更大），贴着盖板的角块、螺丝几乎不糊，远处才到 0.2 的上限。多了一次深度采样，用的是 `vt_linear_depth`。
2. **盖板的 BACKLIGHT 不起作用**：A/B 测试只差 0.6 级。开阴影的透射灯被不透明内构挡住，光到不了盖板背面，正是 GLASS.md §1 说的「光透不进去」。改成按磨砂程度加的自发光 `frost_glow`。
3. **深度剔除挡不住贴得很近的标签**：`vt_frosted_sample` 的容差 0.02 比标签离盖板的距离（0.012）还大，标签会被算进磨砂。而且剔除只拿中心像素的玻璃深度比较，盖板斜 53° 时，模糊核范围内玻璃本身的深度就差约 0.09。所以标签、墨迹放进透明通道、排在盖板后画，根本不进屏幕纹理。建议给 `vt_frosted_sample` 加一个玻璃深度梯度参数，按采样点处的玻璃深度比较。
4. **面光几乎照不到**：归一化能量的 AreaLight3D 放在 25 单位外，基本没贡献。补光从 0.6 提到 2.0，阵列只亮了 2 级；侧面补光换成能量 3 的面光也没用，最后改成平行光。场景里真正起作用的是天空环境光和平行光。
5. **看得见的背景和照明环境不一致**：背景是 HDR 约 2.1 的雾，天空环境光只有约 0.45，白色物体放进去只有 0.8，和高调影棚「白色东西接近背景亮度」对不上。高调产品镜头按镜头把 `background_energy_multiplier` 提到 2.0：天空给的环境光和反射一起放大，背景被雾盖住不受影响。
6. **AgX 肩部很压**：盖板从 HDR 0.8 提到 1.3，输出只从 188 涨到 217。调亮度先查上面的标定表。
7. **L1 环要「隐身」得靠自发光**：按受光算的浅灰环在白背板前读成实心陶瓷环。改成正面自发光接近背板亮度，掠射处才露出灰色，才像透明玻璃。
8. **磨砂乳白要少**：金帧磨砂态的环影对比 ΔHDR 0.56（大环）、0.78（小环），透射份额要 0.8 左右才对得上。乳白 0.6 时环影几乎看不见，最后乳白 0.15，提亮交给 `frost_glow`。
9. **景深按盒子的实际深度范围设**：斜着看时，盒子近边比注视点近 3–5 个单位。近景深设成 43 时标签整块虚了。
