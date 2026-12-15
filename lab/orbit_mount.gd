class_name OrbitMount
extends Node3D
## 环绕支架：按注视点、方位角、仰角、距离摆放相机或灯，节点的 -Z 朝向注视点。
## 方位角 0° 表示从 +Z 一侧看向注视点，正值绕到 +X 一侧。注视点是世界坐标。

@export var target: Vector3 = Vector3.ZERO
@export_range(-180.0, 180.0) var azimuth_deg: float = 0.0
@export_range(-89.0, 89.0) var elevation_deg: float = 30.0
@export var distance: float = 30.0
## 仅对 Camera3D：注视点处画面的垂直取景高度（世界单位），由它推出 fov；0 表示沿用 fov
@export var frame_height: float = 0.0


func _ready() -> void:
	apply()


func apply() -> void:
	var az := deg_to_rad(azimuth_deg)
	var el := deg_to_rad(elevation_deg)
	var offset := Vector3(sin(az) * cos(el), sin(el), cos(az) * cos(el)) * distance
	look_at_from_position(target + offset, target, Vector3.UP)
	var camera := self as Node as Camera3D
	if camera != null and frame_height > 0.0:
		camera.fov = rad_to_deg(2.0 * atan(frame_height * 0.5 / distance))
