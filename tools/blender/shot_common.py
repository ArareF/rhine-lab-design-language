# 镜头工具：把 OpenCV 解出的机位（世界坐标 PC：X 右、Y 下、Z 朝盒背）转成 Blender 相机。
# 世界 → Blender：x=(X-1500)*S, y=(75+Z)*S, z=(2000-Y)*S，盒子正面朝 -Y。
import math
import bpy
from mathutils import Matrix, Vector

S = 5.0 / 3000.0


def rodrigues(rv):
    a = Vector(rv)
    th = a.length
    if th < 1e-12:
        return Matrix.Identity(3)
    return Matrix.Rotation(th, 3, a / th)


def world_to_blender(p):
    return Vector(((p[0] - 1500.0) * S, (75.0 + p[2]) * S, (2000.0 - p[1]) * S))


def dir_to_blender(d):
    return Vector((d[0], d[2], -d[1]))


def set_camera(cam_obj, rvec, tvec, f_px, res=(1920, 1080), cx=960.0, cy=540.0):
    R = rodrigues(rvec)                      # 世界 → 相机（OpenCV）
    t = Vector(tvec)
    Rt = R.transposed()
    C = -(Rt @ t)                            # 相机中心（世界）
    xc, yc, zc = Rt.col[0], Rt.col[1], Rt.col[2]
    X = dir_to_blender(xc)
    Y = -dir_to_blender(yc)
    Z = -dir_to_blender(zc)
    M = Matrix((X, Y, Z)).transposed().to_4x4()
    M.translation = world_to_blender(C)
    cam_obj.matrix_world = M
    cd = cam_obj.data
    cd.type = 'PERSP'
    cd.sensor_fit = 'HORIZONTAL'
    cd.sensor_width = 36.0
    cd.lens = f_px * 36.0 / res[0]
    cd.shift_x = (res[0] * 0.5 - cx) / res[0]
    cd.shift_y = (cy - res[1] * 0.5) / res[0]
    cd.clip_start = 0.1
    cd.clip_end = 400.0
