# array_motion 的并排视频：上原片、下 Godot（Timeline 逐帧截图，--node.Timeline:sequence_dir=<目录>），左上角写时刻。
# 用法：motion_vs.py 原片帧目录 Godot帧目录 输出.mp4 [--slow 输出慢放.mp4] [--width 1920] [--blend 叠化.mp4] [--sheet 拼图.jpg] [--t0 第一帧的秒数] [--sheet-times 秒,秒,...]
#   原片帧 f001.png…（f001 = 23.84s），Godot 帧同样的名字。慢放是 ×0.25。--blend 出一条两者各半透明叠在一起的（看几何对不对）。--sheet 是验收时刻的并排拼图。
import glob
import os
import subprocess
import sys

import cv2
import numpy as np

FIRST_FRAME_TIME = 23.84
FRAME_STEP = 0.04
FPS = 25
SLOW_FACTOR = 4
CRF = '18'
LABEL_COLOR = (20, 20, 200)
LABEL_SCALE = 1.0
# 拼图的时刻（帧号）：array-motion.md M1 的验收时刻
SHEET_FRAMES = (5, 11, 17, 23, 29, 35, 43, 55, 68, 77, 80, 83, 90, 100, 110)
SHEET_CELL = (640, 360)
SHEET_COLUMNS = 3


def read_image(path):
    return cv2.imdecode(np.fromfile(path, np.uint8), cv2.IMREAD_COLOR)


def label(image, text):
    cv2.putText(image, text, (12, 36), cv2.FONT_HERSHEY_SIMPLEX, LABEL_SCALE, LABEL_COLOR, 2, cv2.LINE_AA)


def writer(path, width, height, fps):
    # ffmpeg 自己认中文路径
    command = ['ffmpeg', '-v', 'error', '-y', '-f', 'rawvideo', '-pix_fmt', 'bgr24', '-s', '%dx%d' % (width, height), '-r', str(fps), '-i', '-',
               '-c:v', 'libx264', '-crf', CRF, '-preset', 'medium', '-pix_fmt', 'yuv420p', path]
    return subprocess.Popen(command, stdin=subprocess.PIPE)


def main():
    argv = sys.argv[1:]

    def option(name, default):
        return argv[argv.index(name) + 1] if name in argv else default

    film_dir, ours_dir, out_path = argv[:3]
    slow_path = option('--slow', '')
    blend_path = option('--blend', '')
    width = int(option('--width', 1920))
    first_time = float(option('--t0', FIRST_FRAME_TIME))
    sheet_times = option('--sheet-times', '')
    sheet_frames = SHEET_FRAMES if not sheet_times else tuple(int(round((float(t) - first_time) / FRAME_STEP)) + 1 for t in sheet_times.split(','))
    height = width * 9 // 16
    names = sorted(os.path.basename(p) for p in glob.glob(os.path.join(ours_dir, 'f*.png')))
    main_out = writer(out_path, width, height * 2, FPS)
    slow_out = writer(slow_path, width, height * 2, FPS) if slow_path else None
    blend_out = writer(blend_path, width, height, FPS) if blend_path else None
    for name in names:
        index = int(name[1:-4])
        time = first_time + (index - 1) * FRAME_STEP
        film = cv2.resize(read_image(os.path.join(film_dir, name)), (width, height), interpolation=cv2.INTER_AREA)
        ours = cv2.resize(read_image(os.path.join(ours_dir, name)), (width, height), interpolation=cv2.INTER_AREA)
        if blend_out:
            mixed = cv2.addWeighted(film, 0.5, ours, 0.5, 0.0)
            label(mixed, '%.2f s  50/50' % time)
            blend_out.stdin.write(mixed.tobytes())
        label(film, '%.2f s  film' % time)
        label(ours, 'ours')
        stacked = np.vstack([film, ours]).tobytes()
        main_out.stdin.write(stacked)
        if slow_out:
            for _ in range(SLOW_FACTOR):
                slow_out.stdin.write(stacked)
    sheet_path = option('--sheet', '')
    if sheet_path:
        cells = []
        for index in sheet_frames:
            name = 'f%03d.png' % index
            if name not in names:
                continue
            film = cv2.resize(read_image(os.path.join(film_dir, name)), SHEET_CELL, interpolation=cv2.INTER_AREA)
            ours = cv2.resize(read_image(os.path.join(ours_dir, name)), SHEET_CELL, interpolation=cv2.INTER_AREA)
            label(film, '%.2f s  film' % (first_time + (index - 1) * FRAME_STEP))
            label(ours, 'ours')
            cells.append(np.vstack([film, ours]))
        rows = [np.hstack(cells[i:i + SHEET_COLUMNS]) for i in range(0, len(cells), SHEET_COLUMNS) if len(cells[i:i + SHEET_COLUMNS]) == SHEET_COLUMNS]
        ok, buffer = cv2.imencode('.jpg', np.vstack(rows), [cv2.IMWRITE_JPEG_QUALITY, 88])
        if ok:
            with open(sheet_path, 'wb') as fh:
                fh.write(buffer.tobytes())
    for process in (main_out, slow_out, blend_out):
        if process:
            process.stdin.close()
            process.wait()
    print('写好', out_path, slow_path, blend_path, len(names), '帧')


if __name__ == '__main__':
    main()
