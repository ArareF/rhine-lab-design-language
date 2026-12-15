# 配方第七轮：用实验配方走一遍真正的烘焙流程，看线、光烘完还在不在（docs/lab-notes/cassette-recipe7.md）。不存盘，产物只放 --tiles、--out 指定的目录。
# 先按配置改场景（recipe7_lib.apply），再直接跑 tools/blender/bake_shot.py，参数原样传给它（它有 --tiles、--plates、--aux）：
#   blender -b assets/local/cassette/cassette.blend -P tools/blender/solve/light_scan/recipe7_bake.py -- --cfg 配置.json --tiles 目录 --aux --scale 2
#   blender -b assets/local/cassette/cassette.blend -P tools/blender/solve/light_scan/recipe7_bake.py -- --cfg 配置.json --tiles 目录 --plates "1,3 1,4" --samples 128 --scale 2 --clamp 100
#   blender -b -P tools/blender/bake_shot.py -- --assemble --tiles 目录 --out 图集.png    （这一步不用改场景）
# 看结果：recipe7_show.py。
import bpy, json, os, sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.dont_write_bytecode = True
sys.path.insert(0, HERE)
import recipe7_lib as R7

argv = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
cfg = json.load(open(argv[argv.index('--cfg') + 1], encoding='utf-8')) if '--cfg' in argv else {}
scene = bpy.data.scenes['Shot_0026']
bpy.context.window.scene = scene
R7.apply(scene, cfg)
path = os.path.join(R7.TOOLS, 'bake_shot.py')
exec(compile(open(path, encoding='utf-8').read(), path, 'exec'), {'__file__': path, '__name__': '__main__'})
