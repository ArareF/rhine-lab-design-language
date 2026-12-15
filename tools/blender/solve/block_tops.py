# 方块顶面（盒子一头那个亮的小平行四边形）的投影和原片上的亮斑差多少，换算成这块盒子的 dy 该改多少。fix_layout.py 里 r=0 的数字是它量的（array-0024.md 阶段 B）。
# 淡出很重的地方跟踪和 NCC 都不准，螺丝也看不清，方块的亮顶面还看得到。发光的盒子、挨着 UI 的不算。从项目根目录跑：
#   block_tops.py 排布.json 原片.png [--rows 0,1,2,3] [--min-peak 6]
import json
import sys

import numpy as np
import cv2

import path_common as C

# 方块顶面中心（盒面坐标 x、y，h）
BLOCK_TOP = (202.0, 0.0, 119.0)
SEARCH_PX = 24
BLUR_PX = 1.0
MEDIAN_PX = 41
# 亮斑：高出局部中值超过峰值的这个比例，连通的那一团
BLOB_RATIO = 0.6
DY_STEP_PC = 100.0


def main():
    argv = sys.argv[1:]

    def option(name, default):
        return argv[argv.index(name) + 1] if name in argv else default

    layout_path, film_path = argv[:2]
    rows_wanted = [int(v) for v in option('--rows', '-1,0,1,2,3').split(',')]
    min_peak = float(option('--min-peak', 6.0))
    layout = C.load_shot(layout_path)
    cam = (np.array(layout['rvec'], float), np.array(layout['tvec'], float), float(layout['f_px']))
    film = C.read_image(film_path).astype(np.float32).mean(2)
    local = cv2.GaussianBlur(film, (0, 0), BLUR_PX) - cv2.medianBlur(film.astype(np.uint8), MEDIAN_PX).astype(np.float32)
    ui = np.zeros(film.shape, bool)
    for x0, x1, y0, y1 in C.UI_RECTS:
        ui[max(y0 - SEARCH_PX, 0):y1 + SEARCH_PX, max(x0 - SEARCH_PX, 0):x1 + SEARCH_PX] = True
    print('(排,k) 投影 u,v  亮斑相对投影 du,dv  峰值  面积  来源  dy → 量到的 dy')
    for plate in sorted(layout['plates'], key=lambda p: (p['r'], p['k'])):
        if plate['r'] not in rows_wanted:
            continue
        point = np.array([[BLOCK_TOP[0] + plate['dx'], BLOCK_TOP[1] + plate['dy'], plate['dz'] - BLOCK_TOP[2]]], float)
        q = C.project(cam, point)[0]
        u, v = int(round(q[0])), int(round(q[1]))
        if not (SEARCH_PX <= u < C.FRAME_W - SEARCH_PX and SEARCH_PX <= v < C.FRAME_H - SEARCH_PX) or ui[v, u]:
            continue
        window = local[v - SEARCH_PX:v + SEARCH_PX + 1, u - SEARCH_PX:u + SEARCH_PX + 1]
        peak = float(window.max())
        if peak < min_peak:
            continue
        _, blobs = cv2.connectedComponents((window > peak * BLOB_RATIO).astype(np.uint8))
        j, i = np.unravel_index(np.argmax(window), window.shape)
        rows, columns = np.nonzero(blobs == blobs[j, i])
        du, dv = columns.mean() - SEARCH_PX, rows.mean() - SEARCH_PX
        step = C.project(cam, point + (0.0, DY_STEP_PC, 0.0))[0] - q
        print('(%d,%d) %4d %4d  %+5.1f %+5.1f  %3.0f %4d %-12s %7.1f → %7.1f' % (
            plate['r'], plate['k'], u, v, du, dv, peak, rows.size, plate.get('dy_source', ''), plate['dy'], plate['dy'] + dv / step[1] * DY_STEP_PC))


if __name__ == '__main__':
    main()
