# R2 开场：快速烘"干净"盒子用的平排布 shots/opening_flat.json（docs/lab-notes/R2-opening.md）。排布、盒子数和 motion_v 一样，所有盒子按排摆平，没有导光，相机放在 22.4s 附近。
# 运行：python tools/blender/solve/write_opening_flat.py（在项目根目录），再按笔记里的命令烘。
import json

import cv2
import numpy as np

ROW_STEP = 100.0
ANCHOR_DY = -188.8
VANISH = (700.0, -2770.0)
PITCH_PX = 70.0
PITCH_PC = 257.0
ANCHOR_SCREEN = (700.0, 550.0)

m = json.load(open('tools/blender/shots/motion_v.json'))
for p in m['plates']:
    p['dy'] = ANCHOR_DY + (p['r'] - 1) * ROW_STEP
m['gold'] = {'k': -1, 'rows': [], 'strength': 0.0, 'pulled_sheet': False}
m['pulled_sheet'] = False
m.pop('grain_window', None)
m['pulled']['dy'] = ANCHOR_DY
f = m['f_px']
d = np.array([VANISH[0], VANISH[1], f])
d /= np.linalg.norm(d)
up = np.array([0.0, 1.0, 0.0])
y = up - d * up.dot(d)
y /= np.linalg.norm(y)
R = np.stack([d, y, np.cross(d, y)], 1)
z = PITCH_PC * np.linalg.norm(R[:2, 2]) * f / PITCH_PX
anchor = np.array([m['pulled']['dx'], ANCHOR_DY, m['pulled']['dz']])
t = np.array([(ANCHOR_SCREEN[0] - 960) / f * z, (ANCHOR_SCREEN[1] - 540) / f * z, z]) - R @ anchor
m['rvec'] = cv2.Rodrigues(R)[0].ravel().tolist()
m['tvec'] = t.tolist()
json.dump(m, open('tools/blender/shots/opening_flat.json', 'w'))
