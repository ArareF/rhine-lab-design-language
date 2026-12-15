# 配方第七轮：拼好的图集上乘刻线（阶段 2 要并进 bake_shot.py 的拼图集步骤）。只动正面块，不用重烘，改参数重跑这一步就行。
#   blender -b -P tools/blender/solve/light_scan/recipe7_line_atlas.py -- --atlas 输入.png --out 输出.png --cfg 配置.json [--pulled]
# 配置的 line_post：lines、shift_y、vertical（见 recipe7_common.line_mask），tint0、tint1、x_ramp（阵列，见 recipe7_common.line_tint），depth_pulled（抽出盒），near_edge、depth_edge（端面的暗边）。
import bpy, json, math, os, struct, sys, zlib
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.dont_write_bytecode = True
sys.path.insert(0, HERE)
import recipe7_common as RC
sys.path.insert(0, RC.TOOLS)
import bake_layout as BL

argv = sys.argv[sys.argv.index('--') + 1:]


def arg(name, default=None):
    return argv[argv.index(name) + 1] if name in argv else default


cfg = json.load(open(arg('--cfg'), encoding='utf-8'))['line_post']
pulled = '--pulled' in argv
atlas_path = arg('--atlas')
meta = json.load(open(os.path.splitext(atlas_path)[0] + '.json', encoding='utf-8'))
shot = json.load(open(os.path.join(RC.TOOLS, 'shots', '0026.json'), encoding='utf-8'))
img = bpy.data.images.load(atlas_path)
img.colorspace_settings.name = 'Non-Color'
w, h = img.size
pix = np.empty(w * h * 4, np.float32)
img.pixels.foreach_get(pix)
rgb = RC.to_linear(pix.reshape(h, w, 4)[::-1, :, :3].astype(np.float64))

mask = RC.line_mask(cfg)
density = cfg.get('px_per_pc', 0.5)
cols, rows = meta['grid']
tw, th = meta['tile']
scale = tw // BL.TILE_W
chart = BL.CHARTS['front']
x0, y0, cw, ch = chart.x0 * scale, chart.y0 * scale, chart.w * scale, chart.h * scale
# 每个 texel 中心的盒面坐标
tx, ty = np.meshgrid(np.arange(cw) + 0.5, np.arange(ch) + 0.5)
pc_x = chart.u_range[0] + tx / cw * (chart.u_range[1] - chart.u_range[0])
pc_y = chart.v_range[0] + ty / ch * (chart.v_range[1] - chart.v_range[0])
values = mask[np.clip((pc_y * density).astype(np.int32), 0, mask.shape[0] - 1), np.clip((pc_x * density).astype(np.int32), 0, mask.shape[1] - 1)]

fade = RC.fade_recipe()
theta = math.sqrt(sum(v * v for v in shot['rvec']))
k = np.array(shot['rvec']) / theta
K = np.array(((0, -k[2], k[1]), (k[2], 0, -k[0]), (-k[1], k[0], 0)))
R = np.eye(3) + math.sin(theta) * K + (1.0 - math.cos(theta)) * K @ K
t = np.array(shot['tvec'])
plates = [shot['pulled']] if pulled else shot['plates']
tiles = [0] if pulled else meta['tile_of_plate']
for plate, tile in zip(plates, tiles):
    if tile < 0:
        continue
    if pulled:
        strength = cfg['depth_pulled'] * values
    else:
        world = np.stack((pc_x + plate['dx'], pc_y + plate['dy'], np.full(pc_x.shape, plate['dz'] - BL.BOX_H)), axis=-1)
        cam = world @ R.T + t
        u = (shot['f_px'] * cam[..., 0] / cam[..., 2] + shot['cx']) / RC.FRAME[0]
        v = 1.0 - (shot['f_px'] * cam[..., 1] / cam[..., 2] + shot['cy']) / RC.FRAME[1]
        strength = RC.line_tint(cfg, RC.fade_at(u, v, fade), pc_x) * values
    row, col = tile // cols, tile % cols
    region = rgb[row * th + y0:row * th + y0 + ch, col * tw + x0:col * tw + x0 + cw]
    region *= (1.0 - strength)[..., None]

# 近端面靠正面那一段压暗（near_edge = [h0, h1]，depth_edge 是直接乘的比例）：原片端面到正面之间有一条软的暗边，白条的硬边就是它
if 'near_edge' in cfg:
    near = BL.CHARTS['near']
    nx0, ny0, nw, nh = near.x0 * scale, near.y0 * scale, near.w * scale, near.h * scale
    pc_h = near.v_range[0] + (np.arange(nh) + 0.5) / nh * (near.v_range[1] - near.v_range[0])
    ramp = np.clip((pc_h - cfg['near_edge'][0]) / (cfg['near_edge'][1] - cfg['near_edge'][0]), 0.0, 1.0)
    factor = (1.0 - cfg['depth_edge'] * ramp * ramp * (3.0 - 2.0 * ramp))[:, None, None]
    for tile in tiles:
        if tile < 0:
            continue
        row, col = tile // cols, tile % cols
        rgb[row * th + ny0:row * th + ny0 + nh, col * tw + nx0:col * tw + nx0 + nw] *= factor

rgb8 = (RC.to_encoded(rgb) * 255.0 + 0.5).astype(np.uint8)
raw = b''.join(b'\x00' + rgb8[y].tobytes() for y in range(h))


def chunk(kind, data):
    return struct.pack('>I', len(data)) + kind + data + struct.pack('>I', zlib.crc32(kind + data) & 0xffffffff)


out = arg('--out')
with open(out, 'wb') as f:
    f.write(b'\x89PNG\r\n\x1a\n' + chunk(b'IHDR', struct.pack('>IIBBBBB', w, h, 8, 2, 0, 0, 0)) + chunk(b'IDAT', zlib.compress(raw, 6)) + chunk(b'IEND', b''))
with open(os.path.splitext(out)[0] + '.json', 'w', encoding='utf-8') as f:
    json.dump(meta, f, ensure_ascii=False)
print('LINE_ATLAS_DONE', out, flush=True)
