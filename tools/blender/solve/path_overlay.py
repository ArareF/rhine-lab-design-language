# 把所有盒子的轮廓投回原片（隐藏线按画家算法去掉），看全部盒子对不对得上。
# 用法：path_overlay.py 原片.png 输出.jpg 键 [--file 解算.json] [--layout 排布.json] [--static-layout] [--no-pulled] [--crop x0 y0 x1 y1 --zoom 2]
#   键是解算文件里的键（"t24.0"）；键写 root 时读 shots/0026.json 的根。--no-pulled 不画抽出盒。
#   这一刻有 dy_offset 时盒子按它摆，--static-layout 时不加（看静止的排布差多少）
import json
import sys

import numpy as np
import cv2

import path_common as C

OUTLINE = (40, 40, 230)     # 红：普通盒子（BGR）
OUTLINE_PULLED = (230, 160, 30)  # 蓝：抽出盒
OUTLINE_INTERP = (30, 170, 30)   # 绿：dy 是插值的盒子（--layout 时）


def outline(labels):
    gx = labels[:, 1:] != labels[:, :-1]
    gy = labels[1:, :] != labels[:-1, :]
    mask = np.zeros(labels.shape, bool)
    mask[:, 1:] |= gx
    mask[1:, :] |= gy
    return mask


def main():
    argv = sys.argv[1:]

    def arg(name, default=None, n=1):
        if name not in argv:
            return default
        i = argv.index(name)
        return argv[i + 1] if n == 1 else argv[i + 1:i + 1 + n]

    frame_path, out_path, key = argv[:3]
    shot = C.load_shot()
    layout_path = arg('--layout')
    if key == 'root':
        cam_data = shot
    elif layout_path:
        with open(layout_path, encoding='utf-8') as f:
            cam_data = json.load(f)
    else:
        with open(arg('--file', C.PATH_FILE), encoding='utf-8') as f:
            cam_data = json.load(f)[key]
    cam = (np.array(cam_data['rvec'], float), np.array(cam_data['tvec'], float), float(cam_data['f_px']))
    pulled = None if '--no-pulled' in argv else cam_data.get('pulled', shot['pulled'])
    frame = C.read_image(frame_path)
    labels = np.zeros((C.FRAME_H, C.FRAME_W), np.int32)
    plates = cam_data['plates'] if layout_path else shot['plates']
    if 'dy_offset' in cam_data and '--static-layout' not in argv:
        plates = C.apply_offsets(plates, cam_data['dy_offset'])
    C.raster(cam, plates, labels=labels, pulled=pulled)
    pulled_id = (C.plate_key_index(dict(r=1, k=0)) + 1) * 16
    mask = outline(labels)
    is_pulled = (labels >= pulled_id) & (labels < pulled_id + 16)
    result = frame.copy()
    result[mask] = OUTLINE
    result[mask & is_pulled] = OUTLINE_PULLED
    if layout_path:
        # 插值的盒子用另一个颜色
        interp = np.zeros(labels.shape, bool)
        for plate in plates:
            if plate.get('dy_source') == 'interp':
                own = (C.plate_key_index(plate) + 1) * 16
                interp |= (labels >= own) & (labels < own + 16)
        result[mask & interp] = OUTLINE_INTERP
    crop = arg('--crop', None, 4)
    if crop:
        x0, y0, x1, y1 = [int(v) for v in crop]
        z = int(arg('--zoom', 2))
        result = cv2.resize(result[y0:y1, x0:x1], None, fx=z, fy=z, interpolation=cv2.INTER_NEAREST)
    C.write_image(out_path, result)
    print(out_path)


if __name__ == '__main__':
    main()
