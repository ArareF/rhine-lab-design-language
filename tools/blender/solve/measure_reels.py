# 量卷盘的透射比：35.0s 校正图按极坐标采样，除以盒面颜色（线性空间），写成 assets/local/cassette/reels_T.json（原片衍生数据，不进仓库）。
# 建模时把它写到扁平环网格的顶点色上。只存低分辨率的色调，线和边由几何负责。
# 用法：python measure_reels.py <rect_base35.png>
import json, os, sys
import cv2
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, '..', '..', '..', 'assets', 'local', 'cassette', 'reels_T.json')
PAD, PW, PH = 100, 2522, 1681
Sx, Sy = PW / 3000.0, PH / 2000.0
PLATE_SRGB = np.array([228.0, 224.0, 215.0])   # 盒面中值（校正图右侧空白区）


def lin(c):
    c = np.asarray(c, float) / 255.0
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def measure(ref, c, r0, r1, dr, da):
    nr = int((r1 - r0) / dr) + 1
    na = int(360 / da)
    rr = np.linspace(r0, r1, nr)
    aa = np.radians(np.arange(na) * da)
    # 先高分辨率采样，再在极坐标里平滑，压掉压缩块
    fine_r = np.linspace(r0, r1, int(r1 - r0) + 1)
    fine_a = np.radians(np.arange(0, 360, 0.5))
    R, A = np.meshgrid(fine_r, fine_a, indexing='ij')
    X = (PAD + (c[0] + R * np.cos(A)) * Sx).astype(np.float32)
    Y = (PAD + (c[1] - R * np.sin(A)) * Sy).astype(np.float32)
    v = cv2.remap(ref, X, Y, cv2.INTER_CUBIC)[:, :, ::-1].astype(np.float32)
    T = lin(v) / lin(PLATE_SRGB)
    T = cv2.GaussianBlur(T.astype(np.float32), (0, 0), sigmaX=4.0, sigmaY=1.5, borderType=cv2.BORDER_REPLICATE)
    T = np.clip(T, 0.05, 1.0)
    ir = np.round((rr - r0)).astype(int)
    ia = np.round(np.degrees(aa) / 0.5).astype(int) % T.shape[1]
    return dict(c=list(c), r0=r0, r1=r1, nr=nr, na=na, T=np.round(T[np.ix_(ir, ia)], 3).tolist())


ref = cv2.imdecode(np.fromfile(sys.argv[1], dtype=np.uint8), cv2.IMREAD_COLOR)
data = dict(big=measure(ref, (1248.0, 1006.0), 293.0, 566.0, 3.0, 3.0), small=measure(ref, (2172.0, 672.0), 100.0, 352.0, 3.0, 3.0))
json.dump(data, open(OUT, 'w', encoding='utf-8'))
print('saved', os.path.abspath(OUT), os.path.getsize(OUT))
