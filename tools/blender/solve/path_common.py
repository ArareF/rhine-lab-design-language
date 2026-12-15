# 相机路径解算共用（docs/lab-notes/array-0024.md）：读排布、投影、合成盒子的面、边缘 NCC。
# 世界坐标和 shots/0026.json 一样：PC 坐标 (x, y, −h) 加每块盒子的偏移 (dx, dy, dz)。
import json
import os
import sys

import numpy as np
import cv2

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, '..', '..', '..'))
sys.path.insert(0, os.path.join(ROOT, 'tools', 'blender'))
import cassette_layout as L  # noqa: E402

SHOT_FILE = os.path.join(ROOT, 'tools', 'blender', 'shots', '0026.json')
PATH_FILE = os.path.join(ROOT, 'tools', 'blender', 'shots', 'path_24_27.json')
PATH_FRAMES_FILE = os.path.join(ROOT, 'tools', 'blender', 'shots', 'path_24_27_frames.json')
FRAME_W, FRAME_H = 1920, 1080
CX, CY = 960.0, 540.0

# 原片 UI 的范围（x0, x1, y0, y1）：grid_eval.py 那份，加上 24–27s 里位置不同的横线和文字
UI_RECTS = [(40, 345, 105, 235), (950, 1300, 495, 555), (70, 100, 465, 585), (430, 455, 560, 580), (935, 960, 465, 585),
            (1295, 1320, 465, 585), (935, 1920, 592, 608), (880, 1050, 1015, 1060), (1570, 1880, 945, 975)]

# 盒子的几何（PC）
BOX_W, BOX_H, BOX_T = L.W, L.H, L.T
BLOCK_X0, BLOCK_X1 = L.BLOCK['x0'], L.BLOCK['x1']
BLOCK_Y0, BLOCK_Y1 = L.yt(L.BLOCK['y0']), L.yt(L.BLOCK['y1'])
BLOCK_H0, BLOCK_H1 = L.BLOCK_BASE_H, L.BLOCK_FRONT_H
SCREW_TR = (L.SCREWS[0]['screw'][0], L.yt(L.SCREWS[0]['screw'][1]), BOX_T)
SCREW_BL = (L.SCREWS[1]['screw'][0], L.yt(L.SCREWS[1]['screw'][1]), BOX_T)
SCREW_R = L.SCREWS[0]['screw_r']
LABEL_X0, LABEL_X1 = L.LABEL['x0'], L.LABEL['x1']
LABEL_Y0, LABEL_Y1 = L.yt(L.LABEL['y0']), L.yt(L.LABEL['y1'])

# 合成图里各个面的灰度。只用来产生边缘，不代表光
SHADE = dict(top=232, end=205, front=178, block_top=250, block_front=120, screw=70, label=250)
CIRCLE_POINTS = 16
EDGE_SIGMA = 1.0
AA_SHIFT = 4


def read_image(path):
    return cv2.imdecode(np.fromfile(path, np.uint8), cv2.IMREAD_COLOR)


def write_image(path, image, quality=90):
    ext = os.path.splitext(path)[1]
    params = [cv2.IMWRITE_JPEG_QUALITY, quality] if ext.lower() in ('.jpg', '.jpeg') else []
    ok, buf = cv2.imencode(ext, image, params)
    if not ok:
        raise RuntimeError('编码失败：' + path)
    with open(path, 'wb') as f:
        f.write(buf.tobytes())


def load_shot(path=SHOT_FILE):
    with open(path, encoding='utf-8') as f:
        return json.load(f)


def parse_rects(text):
    # 命令行的 UI 矩形："x0,x1,y0,y1 x0,x1,y0,y1"
    return [tuple(int(v) for v in item.split(',')) for item in text.split()]


def intrinsics(f_px):
    return np.array([[f_px, 0, CX], [0, f_px, CY], [0, 0, 1]], float)


def project(cam, points):
    """cam = (rvec, tvec, f_px)。points 是世界坐标 N×3。"""
    q, _ = cv2.projectPoints(np.asarray(points, float).reshape(-1, 3), np.asarray(cam[0], float), np.asarray(cam[1], float), intrinsics(cam[2]), None)
    return q.reshape(-1, 2)


def plate_points(plate, pts):
    """盒子上的点 (x, y, h) → 世界坐标。抽出盒在 array_motion 里可以带切变 shear_x、shear_z（每 PC 的 y 走多少 x、z，motion_24_27.json）。"""
    pts = np.asarray(pts, float).reshape(-1, 3)
    return np.stack([pts[:, 0] + plate['dx'] + plate.get('shear_x', 0.0) * pts[:, 1], pts[:, 1] + plate['dy'], -pts[:, 2] + plate['dz'] + plate.get('shear_z', 0.0) * pts[:, 1]], axis=1)


def camera_center(cam):
    R, _ = cv2.Rodrigues(np.asarray(cam[0], float))
    return (-R.T @ np.asarray(cam[1], float).reshape(3, 1)).ravel()


def _circle(c, r):
    a = np.linspace(0, 2 * np.pi, CIRCLE_POINTS, endpoint=False)
    return np.stack([c[0] + r * np.cos(a), c[1] + r * np.sin(a), np.full_like(a, c[2])], axis=1)


def plate_faces(with_label=False):
    """一块盒子看得到的面，按画的先后。相机在盒子的 −x、−z、−y 一侧：看得到顶面（y=0）、近端面（x=0）、正面（h=T）。"""
    faces = [
        ('top', [(0, 0, 0), (BOX_W, 0, 0), (BOX_W, 0, BOX_T), (0, 0, BOX_T)]),
        ('end', [(0, 0, 0), (0, 0, BOX_T), (0, BOX_H, BOX_T), (0, BOX_H, 0)]),
        ('front', [(0, 0, BOX_T), (BOX_W, 0, BOX_T), (BOX_W, BOX_H, BOX_T), (0, BOX_H, BOX_T)]),
        ('block_top', [(BLOCK_X0, 0, BLOCK_H0), (BLOCK_X1, 0, BLOCK_H0), (BLOCK_X1, 0, BLOCK_H1), (BLOCK_X0, 0, BLOCK_H1)]),
        ('block_front', [(BLOCK_X0, 0, BLOCK_H1), (BLOCK_X1, 0, BLOCK_H1), (BLOCK_X1, BLOCK_Y1, BLOCK_H1), (BLOCK_X0, BLOCK_Y1, BLOCK_H1)]),
        ('screw', _circle(SCREW_TR, SCREW_R).tolist()),
        ('screw', _circle(SCREW_BL, SCREW_R).tolist()),
    ]
    if with_label:
        faces.append(('label', [(LABEL_X0, LABEL_Y0, BOX_T), (LABEL_X1, LABEL_Y0, BOX_T), (LABEL_X1, LABEL_Y1, BOX_T), (LABEL_X0, LABEL_Y1, BOX_T)]))
    return faces


FACES = plate_faces()
FACES_LABEL = plate_faces(True)


def paint_order(plates):
    """由远到近：排之间 x 隔开（相机在 −x 一侧，r 越大越近），同排 z 隔开（相机在 −z 一侧）。抽出盒 dx 和同排略有差别，所以按 r 排，不按 dx。"""
    return sorted(plates, key=lambda p: (p['r'], -p['dz']))


def raster(cam, plates, background=236, labels=None, pulled=None):
    """把盒子画成面（画家算法），返回灰度图。labels 非空时再写一张 (盒序号, 面序号) 的标号图，叠轮廓用。
    pulled 是这一刻的抽出盒（带 dx、dy、dz），和其他盒子一起排序，带标签。"""
    all_plates = list(plates) + ([dict(pulled, r=1, k=0, is_pulled=True)] if pulled is not None else [])
    image = np.full((FRAME_H, FRAME_W), background, np.uint8)
    scale = 1 << AA_SHIFT
    for index, plate in enumerate(paint_order(all_plates)):
        faces = FACES_LABEL if plate.get('is_pulled') else FACES
        for face_index, (name, pts) in enumerate(faces):
            q = project(cam, plate_points(plate, pts))
            if q[:, 0].max() < 0 or q[:, 0].min() >= FRAME_W or q[:, 1].max() < 0 or q[:, 1].min() >= FRAME_H:
                continue
            poly = np.round(q * scale).astype(np.int32)
            cv2.fillConvexPoly(image, poly, SHADE[name], lineType=cv2.LINE_AA, shift=AA_SHIFT)
            if labels is not None:
                labels_value = (plate_key_index(plate) + 1) * 16 + face_index
                cv2.fillConvexPoly(labels, poly, labels_value, lineType=cv2.LINE_8, shift=AA_SHIFT)
    return image


def plate_key_index(plate):
    """(r, k) → 一个不重复的整数，标号图用。"""
    return (plate['r'] + 2) * 100 + plate['k'] + 40


def edge(gray):
    g = cv2.GaussianBlur(gray.astype(np.float32), (0, 0), EDGE_SIGMA)
    return cv2.magnitude(cv2.Sobel(g, cv2.CV_32F, 1, 0), cv2.Sobel(g, cv2.CV_32F, 0, 1))


def frame_edge(image):
    e = edge(cv2.cvtColor(image, cv2.COLOR_BGR2GRAY))
    for x0, x1, y0, y1 in UI_RECTS:
        e[y0:y1, x0:x1] = 0
    return e


# 每块盒子量残差的窗口（PC，x 范围，y 范围，h 范围）和窗口的代表点
NEAR_WINDOW = dict(name='near', x=(-30, 330), y=(-20, 170), h=(-20, 170), anchor=(150.0, 60.0, 120.0))
FAR_WINDOW = dict(name='far', x=(2720, 3040), y=(-30, 170), h=(-20, 170), anchor=(2900.0, 60.0, 120.0))
WINDOWS = (NEAR_WINDOW, FAR_WINDOW)
MIN_TEMPLATE_STD = 2.5


def window_box(cam, plate, window):
    pts = [(x, y, h) for x in window['x'] for y in window['y'] for h in window['h']]
    q = project(cam, plate_points(plate, pts))
    x0, y0 = np.floor(q.min(axis=0)).astype(int)
    x1, y1 = np.ceil(q.max(axis=0)).astype(int)
    return x0, y0, x1, y1


def subpixel(res, loc):
    dx, dy = 0.0, 0.0
    if 0 < loc[0] < res.shape[1] - 1:
        a, b, c = res[loc[1], loc[0] - 1], res[loc[1], loc[0]], res[loc[1], loc[0] + 1]
        dx = 0.5 * (a - c) / (a - 2 * b + c + 1e-9)
    if 0 < loc[1] < res.shape[0] - 1:
        a, b, c = res[loc[1] - 1, loc[0]], res[loc[1], loc[0]], res[loc[1] + 1, loc[0]]
        dy = 0.5 * (a - c) / (a - 2 * b + c + 1e-9)
    return dx, dy


def match_plate(cam, plate, window, frame_e, model_e, radius, min_corr):
    """窗口在原片边缘图里找位置，返回 (du, dv, corr)，找不到返回 None。du、dv 是原片相对模型的偏移。"""
    x0, y0, x1, y1 = window_box(cam, plate, window)
    if x0 - radius < 0 or y0 - radius < 0 or x1 + radius >= FRAME_W or y1 + radius >= FRAME_H:
        return None
    template = model_e[y0:y1, x0:x1]
    if template.std() < MIN_TEMPLATE_STD:
        return None
    search = frame_e[y0 - radius:y1 + radius, x0 - radius:x1 + radius]
    if search.std() < 1e-3:
        return None
    res = cv2.matchTemplate(search, template, cv2.TM_CCOEFF_NORMED)
    _, peak, _, loc = cv2.minMaxLoc(res)
    if peak < min_corr or abs(loc[0] - radius) >= radius - 1 or abs(loc[1] - radius) >= radius - 1:
        return None
    sx, sy = subpixel(res, loc)
    return loc[0] - radius + sx, loc[1] - radius + sy, float(peak)


def pulled_swept_polygon(cam, pulled, dy_range):
    """抽出盒可能扫过的范围（画面多边形）。在它身后、落在这个范围里的窗口不用来解相机。"""
    pts = []
    for dy in dy_range:
        plate = dict(dx=pulled['dx'], dy=dy, dz=pulled['dz'])
        pts.extend(project(cam, plate_points(plate, [(x, y, h) for x in (0, BOX_W) for y in (0, BOX_H) for h in (0, BOX_T)])).tolist())
    return cv2.convexHull(np.array(pts, np.float32))


def behind_pulled(plate):
    """只有比抽出盒远的盒子才可能被它挡住：r<=0，或 r=1 且 k<0；r=1、k>0 和 r=2 在它前面。"""
    return plate['r'] <= 0 or (plate['r'] == 1 and plate['k'] < 0)


# 盒子上位置确定、原片里又是角点的特征（x, y, h）。按盒子上的位置记，解相机时用
ANCHORS = (
    (0.0, 0.0, 0.0), (0.0, 0.0, BOX_T),                                       # 近端顶面的两个角
    (BLOCK_X0, BLOCK_Y0, BLOCK_H1), (BLOCK_X1, BLOCK_Y0, BLOCK_H1),           # 方块前脸四角
    (BLOCK_X1, BLOCK_Y1, BLOCK_H1), (BLOCK_X0, BLOCK_Y1, BLOCK_H1),
    (BLOCK_X0, BLOCK_Y0, BLOCK_H0), (BLOCK_X1, BLOCK_Y0, BLOCK_H0),           # 方块顶面靠盒背的两角
    SCREW_TR, SCREW_BL,                                                       # 螺丝中心
    (BOX_W, 0.0, BOX_T), (BOX_W, 0.0, 0.0),                                   # 远端顶面的两个角
)


def in_ui(point, margin=6):
    x, y = point
    return any(x0 - margin <= x < x1 + margin and y0 - margin <= y < y1 + margin for x0, x1, y0, y1 in UI_RECTS)


def apply_offsets(plates, offsets):
    """某一刻每块盒子沿 y 的偏移（键 "r,k"）加到排布上。没量到的盒子按同排线性插值，同排一块都没量到的不动。"""
    by_row = {}
    for key, value in offsets.items():
        r, k = key.split(',')
        by_row.setdefault(int(r), []).append((int(k), value))
    result = []
    for plate in plates:
        known = sorted(by_row.get(plate['r'], []))
        offset = 0.0
        if known:
            offset = float(np.interp(plate['k'], [a for a, _ in known], [b for _, b in known]))
        result.append(dict(plate, dy=plate['dy'] + offset))
    return result


def rotation_between(rvec_a, rvec_b):
    """两个 rvec 之间的转角（度）。"""
    Ra, _ = cv2.Rodrigues(np.asarray(rvec_a, float))
    Rb, _ = cv2.Rodrigues(np.asarray(rvec_b, float))
    delta, _ = cv2.Rodrigues(Ra @ Rb.T)
    return float(np.degrees(np.linalg.norm(delta)))
