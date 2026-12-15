# 排布的修正步骤：write_layout.py 写出来之后，对着原片确认过的错在这里改，不用重新解算（array-0024.md 阶段 B 第 1 步）。可以重复跑，结果不变。
# 0025.json 在 write_motion.py 之后跑。
# 用法（从项目根目录）：fix_layout.py tools/blender/shots/0024.json
import json
import os
import sys

# 量错了，取同一排两侧的中点：(排, k)。r=0、k=−4 的 NCC 对到了别的地方，原片的盒子上沿比轮廓低约 7 像素，两侧 k=−5、k=−3 都对得上
MIDPOINT = {'0024': [(0, -4)]}
# 没量到，V 大致左右对称，取同一排 +|k| 的值：(排, k)。r=−1 只量到 k=6、7、8，k=−5…−1 被右臂的直线一路外推到了 −920（write_layout.py 的镜像分支已修，这里不用重新解算）
MIRROR = {'0024': [(-1, k) for k in range(-5, 0)]}
# 淡出很重的地方 NCC 和跟踪都偏了：r=0 右臂整排比原片的方块低 5–9 像素，k=10 低 15。这几块直接用 block_tops.py 量到的 dy。改完相邻盒子差 84–99，原来是 82–126
MEASURED = {'0024': {(0, 2): -315.2, (0, 3): -220.8, (0, 4): -124.4, (0, 5): -25.2, (0, 6): 74.1, (0, 7): 163.7, (0, 8): 256.7, (0, 9): 340.7, (0, 10): 429.1, (0, 11): 514.1}}
# 量不到的，接着上面右臂的直线走：(排, k 的范围, 从哪一块接, 每块差多少)。k=1 融进背景了看不到方块；k≥12 在画外
ARM = {'0024': [(0, range(1, 2), 2, -94.0), (0, range(12, 40), 11, 85.0)]}
# 整份换成 motion_24_27.json 那一帧（相机、抽出盒、全部 dy）：0025.json 的 r=−1、r=3、r=0 的 k≤3 是插值的，错到 150–620 PC（array-motion.md M1），跟踪到的盒子两边只差 1–4 PC
FROM_MOTION = {'0025': 25.0}


CHANGE_REPORT_PC = 25.0


def main():
    path = sys.argv[1]
    name = os.path.splitext(os.path.basename(path))[0]
    with open(path, encoding='utf-8') as fh:
        layout = json.load(fh)
    plates = {(p['r'], p['k']): p for p in layout['plates']}

    def change(key, dy, source):
        print('r=%d k=%d dy %.1f → %.1f' % (key[0], key[1], plates[key]['dy'], dy))
        plates[key]['dy'] = dy
        plates[key]['dy_source'] = source

    for r, k in MIDPOINT.get(name, []):
        change((r, k), 0.5 * (plates[(r, k - 1)]['dy'] + plates[(r, k + 1)]['dy']), 'fix_midpoint')
    for r, k in MIRROR.get(name, []):
        change((r, k), plates[(r, -k)]['dy'], 'fix_mirror')
    if name in FROM_MOTION:
        with open(os.path.join(os.path.dirname(os.path.abspath(path)), 'motion_24_27.json'), encoding='utf-8') as fh:
            motion = json.load(fh)
        frame = next(f for f in motion['frames'] if abs(f['t'] - FROM_MOTION[name]) < 1e-6)
        layout['rvec'], layout['tvec'] = frame['rvec'], frame['tvec']
        layout['pulled'] = dict(layout['pulled'], dy=frame['pulled_dy'])
        for plate, source, dy in zip(layout['plates'], motion['plates'], frame['dy']):
            if abs(plate['dy'] - dy) >= CHANGE_REPORT_PC:
                print('r=%d k=%d dy %.1f → %.1f' % (plate['r'], plate['k'], plate['dy'], dy))
            plate['dy'] = dy
            plate['dy_source'] = 'motion'
    for key, dy in MEASURED.get(name, {}).items():
        change(key, dy, 'fix_block_top')
    for r, ks, anchor, step in ARM.get(name, []):
        for k in ks:
            if (r, k) in plates:
                change((r, k), plates[(r, anchor)]['dy'] + step * abs(k - anchor), 'fix_arm')
    with open(path, 'w', encoding='utf-8') as fh:
        json.dump(layout, fh, indent=0)


if __name__ == '__main__':
    main()
