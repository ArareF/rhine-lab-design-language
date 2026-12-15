# 把每个时刻所有画内的盒子投回去，和原片做边缘 NCC，量每块的像素残差（不只是用来解的点）。
# 同一个工具量 26.0s（shots/0026.json）当基准。24.0、25.0 用 shots/0024.json、0025.json 的排布，按 dy 的来源分开统计。
# 用法：path_residuals.py 帧目录 [--extra 键=排布.json ...]
import json
import os
import sys

import numpy as np
import cv2

import path_common as C
import solve_path as SP

LAYOUTS = {'t24.0': '0024.json', 't25.0': '0025.json'}


def main():
    frames_dir = sys.argv[1]
    shot = C.load_shot()
    with open(C.PATH_FILE, encoding='utf-8') as fh:
        path = json.load(fh)
    extra = {}
    if '--extra' in sys.argv:
        for item in sys.argv[sys.argv.index('--extra') + 1:]:
            key, value = item.split('=')
            extra[key] = value
    for key, entry in path.items():
        index = SP.KEY_FRAMES[key]
        frame_e = C.frame_edge(C.read_image('%s/f%03d.png' % (frames_dir, index)))
        cam = (np.array(entry['rvec'], float), np.array(entry['tvec'], float), float(entry['f_px']))
        layout_file = extra.get(key) or (os.path.join(C.ROOT, 'tools', 'blender', 'shots', LAYOUTS[key]) if key in LAYOUTS else None)
        plates = shot['plates']
        if layout_file:
            with open(layout_file, encoding='utf-8') as fh:
                plates = json.load(fh)['plates']
        obs, visible = SP.measure(cam, plates, entry['pulled'], frame_e)
        print('%s：%s' % (key, SP.fmt(SP.summarize(obs, visible))))
        if layout_file:
            groups = {}
            for o in obs:
                source = plates[o[0]].get('dy_source', '?')
                group = 'track' if source == 'track' else ('interp' if source == 'interp' else 'ncc')
                groups.setdefault(group, []).append(o)
            for group, items in sorted(groups.items()):
                print('    %-6s %s' % (group, SP.fmt(SP.summarize(items, len(set(o[0] for o in items))))))
            # 画内、看得到的盒子里，dy 的来源
            labels = np.zeros((C.FRAME_H, C.FRAME_W), np.int32)
            C.raster(cam, plates, labels=labels, pulled=entry['pulled'])
            counts = {}
            for plate in plates:
                own = (C.plate_key_index(plate) + 1) * 16
                if ((labels >= own) & (labels < own + 16)).sum() > 50:
                    source = plate.get('dy_source', '?')
                    counts[source] = counts.get(source, 0) + 1
            print('    看得到的盒子按来源：%s' % counts)


if __name__ == '__main__':
    main()
