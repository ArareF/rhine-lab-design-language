# 莱茵生命 · 设计语言库

复刻《明日方舟》PV「莱茵生命：访问」里的界面系统，并把其中的视觉语言沉淀成可以搬进其他项目的 Godot 元件库。复刻的目的是验证和沉淀这套语言。

做事前先看 [docs/README.md](docs/README.md) 找到对应文档。

## 目录

| 路径 | 内容 |
|---|---|
| `addons/vitrine/` | 可复用元件库，和品牌无关：设计常量（`tokens.gd`）、着色器、通用质感的材质配方（`materials/`）、天空、后期、程序化网格、平面层组件、动效编排、舞台（`stage/`，`VtStage`：3D 视口 → 后期 → 平面层 → 等比显示的那套叠法）。给别的项目看的使用说明是 `addons/vitrine/README.md` |
| `addons/vitrine/demo/` | 展示场景，只依赖库：入口 `gallery.tscn`，一页一个脚本（`pages/`）。怎么跑、命令行截图、怎么加一页见 `addons/vitrine/demo/README.md` |
| `lab/` | P0 玻璃实验室，只用于验证，不属于库。主场景 `lab/lab.tscn` 继承库里的舞台。跟着原片走的材质配方（`lab/materials/`）和版面常量（`lab/pv_layout.gd`）也在这里 |
| `assets/local/` | 本地专用的原片衍生资产（立绘、字标、实拍、烘焙贴图），不进仓库。例外是档案盒那几个：`cassette/` 里的 `cassette.blend`、`cassette.glb`、`label.png`、`frost_preview.png`、`reels_T.json` 进仓库，烘焙结果 `bake_*` 不进 |
| `reference/frames/`、`reference/cassette/` | 原片参考帧、校正图，在本地生成，不进仓库 |
| `captures/` | 本地截图输出，不进仓库 |
| `tools/` | 抽帧、命令行截图等脚本；`tools/blender/` 是专辑盒的建模、烘焙和验证脚本（`cassette_layout.py` 是照原片描的盒面版面） |
| `docs/` | 决策、设计规范、技术记录 |

## 单一事实来源

- 设计规范（颜色、材质分级、光、排版、平面层、动效节奏）：`docs/DESIGN.md`。平面层的数值分三处：全局的（颜色、字样、线宽、动效时间）在 `addons/vitrine/tokens.gd`，UI 不写字面量；元件自己的尺寸和颜色是元件的 `@export` 属性，默认值写在元件里（颜色的默认值是亮底的样子，暗底怎么换见 `addons/vitrine/README.md`「暗色」）；元件摆在舞台哪里（原片的版面）在 `lab/pv_layout.gd`。
- 材质配方：通用质感的在 `addons/vitrine/materials/*.tres`，跟着原片某一幕、烘焙贴图、档案盒模型走的在 `lab/materials/*.tres`，两处不放同名文件（怎么分见 `docs/LIBRARY.md`）。实验室里调好的数值要回写到配方里，不在场景里另存副本。
- 原片分幕、金帧、元件清单：`docs/PV-MAP.md`。

## 约定

- 脚本用带类型的 GDScript；文档和注释用简体中文。
- 原片帧和原片衍生素材（立绘、字标、Logo）只在本地使用，不进仓库，不进导出包。例外有两处：README 用的左右对比图 `docs/images/compare/`，和照原片重建的档案盒（见上面 `assets/local/` 一行）。
- 仓库已公开在 GitHub（`origin`，`main` 分支）。提交前确认没有本机绝对路径，也没有带上 `addons/godot_ai` 改过的 `project.godot`。
- `addons/godot_ai/` 是本机的 MCP 开发插件，不进仓库。
- 截图验证：`tools/capture.sh <镜头名>` 生成 1920×1080 截图到 `captures/`，再和 `reference/frames/` 里对应的金帧并排对比。
- 整理代码（不该改画面的改动）：改之前之后各跑 `tools/regress.sh capture`，再 `compare`，用法和验收标准见 `docs/LIBRARY.md`「回归办法」。
