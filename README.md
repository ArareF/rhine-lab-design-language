# 莱茵生命 · 设计语言库

用 Godot 4.7 复刻《明日方舟》PV「莱茵生命：访问」（[BV1rr4y1b7sz](https://www.bilibili.com/video/BV1rr4y1b7sz)）里的界面系统，并把其中的视觉语言整理成一个能搬进别的项目的元件库。

复刻是手段，目的是吃透这套语言：磨砂树脂和多层玻璃的通透感、逆光的高调影棚、宽体大写的标签式排版、有节奏的动效。

> 这是粉丝的学习项目，和鹰角网络没有关系。原片视频、立绘、科室字标、Logo 这些素材都不在仓库里，下面的对比图除外。

## 对比

每张图左边是原片，右边是复刻，取的是同一时刻。

**档案阵列**（0:24）
![档案阵列](docs/images/compare/01-array.jpg)

**档案盒解密后**（0:33）
![档案盒](docs/images/compare/02-cassette.jpg)

**创始人**（1:15）
![创始人](docs/images/compare/03-founder.jpg)

**结构科面板**（1:38）
![结构科](docs/images/compare/04-stru.jpg)

**能源科面板**（2:05）
![能源科](docs/images/compare/05-nrg.jpg)

**无限环组织架构**（3:40）
![无限环](docs/images/compare/06-infinity.jpg)

**暗色双环**（4:53）
![暗色双环](docs/images/compare/07-dark.jpg)

## 里面有什么

| 路径 | 内容 |
|---|---|
| `addons/vitrine/` | **元件库 Vitrine**，和品牌无关，可以直接拷进别的 Godot 项目。包括玻璃和树脂的材质配方与着色器、影棚环境、后期、三十来个平面元件、双节奏的动效编排，以及把它们叠成一张画面的舞台。用法见 [addons/vitrine/README.md](addons/vitrine/README.md) |
| `addons/vitrine/demo/` | 展示场景，只依赖元件库，克隆下来就能跑 |
| `lab/` | 用元件库逐幕复刻原片的实验场景，从开场一直到 WARNING 退出 |
| `tools/` | 抽帧、截图对比、回归检查的脚本；`tools/blender/` 是用 Blender 建模、反算机位、烘焙光照的脚本 |
| `docs/` | 设计规范、玻璃渲染方案，以及每一幕的复刻记录：怎么分镜、量了什么、怎么做、踩过什么坑。从 [docs/README.md](docs/README.md) 开始看 |

## 跑起来

需要 Godot 4.7（标准版，渲染器 Forward+）。

1. 用 Godot 打开这个文件夹，第一次打开会导入一会儿。
2. 按 F5 运行展示场景。← → 翻页，`D` 切亮暗，`T` 切换原片节奏和交互节奏，`R` 重播。

`lab/` 的镜头要用到从原片抽出来的帧、抠出来的立绘和字标。这些素材按版权只留在作者本地，所以克隆下来以后，大多数镜头出不来原样的画面。想看复刻是怎么做的，读 `docs/lab-notes/` 里的记录更直接。

## 复刻是怎么做的

每一幕都是同一套流程：

1. **抽帧量数**：把原片逐帧抽出来，量每个元素出现和消失的时间、位置、大小、速度曲线。
2. **能重画的全部重画**：字、框、标签条、引线、进度条都用元件库重新画，字体用免费的近似字体。
3. **3D 的部分真做**：卡片、玻璃面板、分子、无限环这些都在 Godot 里建，材质真的受光；机位和光照从原片画面反算，部分镜头用 Blender 烘焙光照。
4. **只能照搬的才抠图**：人物立绘、剪影、实拍和显微镜画面从原片抠出来，只在本地使用。
5. **对着原片验收**：命令行截图，和原片同一时刻的帧并排对比。

各幕的详细记录：

- 科室索引和创始人：[R3](docs/lab-notes/R3-index-founder.md)
- 五个科室：[R4](docs/lab-notes/R4-departments.md)
- 无限环和大 Logo：[R5](docs/lab-notes/R5-infinity.md)
- 暗色档案和退出：[R6](docs/lab-notes/R6-dark.md)
- 分幕总表：[PV-MAP](docs/PV-MAP.md)

## 许可证

代码和文档用 [MIT](LICENSE)。`addons/vitrine/fonts/` 里的字体用 SIL OFL 1.1，见 [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)。

《明日方舟》及其中的角色、名称、文案归鹰角网络所有。`lab/` 里出现的原片字幕和版面数据，以及 `docs/images/compare/` 里的对比图，都只为学习和对照，不在 MIT 许可范围内。
