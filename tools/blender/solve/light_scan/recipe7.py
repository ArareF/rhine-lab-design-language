# 配方第七轮的实验（docs/lab-notes/cassette-recipe7.md 阶段 1）：在命令行进程里改配方后渲染，不存盘，不碰 cassette.blend。
# 比较的基准是 Godot 烘完以后会显示的东西，所以这里永远关掉 FX_CameraFog 的屏幕淡出（和 bake_shot.py 一样），淡出交给 recipe7_fade.py 离线套。
#
# 用法（从项目根目录）：
#   blender -b assets/local/cassette/cassette.blend -P tools/blender/solve/light_scan/recipe7.py -- --cfg 配置.json --out x.png [--samples 64] [--crop x0 y0 x1 y1]
#   配置也可以直接给 JSON：--json '{...}'。不给配置就是现在的配方。配置项见 recipe7_lib.apply()。
#   --mask：不渲光，出抽出盒的遮罩（白 = 抽出盒，黑 = 阵列和背景），recipe7_fade.py 要用。
#   --lineview：不渲光，出软线遮罩从相机看的样子（配置里的 line_post），recipe7_fade.py --line 要用。
#   --scene Box --holdout 28|31|35 [--clarity 0|1]：特写的留出帧机位，看改动有没有把特写弄坏（35s 用 --clarity 1）。
import bpy, json, os, sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.dont_write_bytecode = True
sys.path.insert(0, HERE)
import recipe7_lib as R7

argv = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []


def arg(name, default=None, n=1):
    if name not in argv:
        return default
    i = argv.index(name)
    return True if n == 0 else (argv[i + 1] if n == 1 else argv[i + 1:i + 1 + n])


cfg = {}
if arg('--cfg'):
    cfg = json.load(open(arg('--cfg'), encoding='utf-8'))
if arg('--json'):
    cfg.update(json.loads(arg('--json')))

scene = bpy.data.scenes[arg('--scene', 'Shot_0026')]
bpy.context.window.scene = scene
if arg('--clarity') is not None:
    scene['clarity'] = float(arg('--clarity'))
R7.disable_screen_fade()
if arg('--mask', n=0):
    R7.setup_mask(scene)
elif arg('--lineview', n=0):
    R7.setup_line_mask_view(scene, cfg['line_post'])
else:
    R7.apply(scene, cfg)
R7.render(scene, os.path.abspath(arg('--out', 'recipe7.png')), int(arg('--samples', 64)), arg('--crop', None, 4), arg('--holdout'))
