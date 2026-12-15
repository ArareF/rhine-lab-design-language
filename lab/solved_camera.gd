class_name SolvedCamera
extends Camera3D
## 按解算结果摆相机：tools/blender/shots/ 里的 JSON（OpenCV 约定的 rvec、tvec 和像素焦距）。
## 解算的世界坐标是 PC 坐标 (x, y, −h)：x 向右、y 向下，第三轴朝盒背；1 单位 = 600 PC。
## Godot 里档案盒放在原点（宽 x ±2.5、高 y 0→10/3、正面朝 +Z）。换算见 docs/lab-notes/cassette-godot.md 第 4 步。

## 解算文件。shots/0026.json 的相机在根上，带抽出盒的偏移 pulled，原点要平移到抽出盒。空表示位姿由外部给（array_timeline.gd 用 pose_transform、fov_of）
@export_file("*.json") var solve_file: String = "res://tools/blender/shots/0026.json"
## holdout.json 里按时刻分的键（"31"、"33"）；空表示相机在根上
@export var solve_key: String = ""

const PC_PER_UNIT := 600.0
const BOX_WIDTH_PC := 3000.0
const BOX_HEIGHT_PC := 2000.0
const BOX_THICKNESS_PC := 150.0
## 解算用的画幅：竖直 fov = 2·atan(半高 / 焦距)
const FRAME_HALF_HEIGHT_PX := 540.0


func _ready() -> void:
	if solve_file.is_empty():
		return
	var solve := _load_solve()
	if solve.is_empty():
		return
	global_transform = pose_transform(solve)
	fov = fov_of(float(solve["f_px"]))


## 一个解算位姿（rvec、tvec，可选 pulled：世界原点平移到这里）→ Godot 里相机的全局变换
func pose_transform(solve: Dictionary) -> Transform3D:
	var rvec := _vector3(solve["rvec"])
	var tvec := _vector3(solve["tvec"])
	var world_to_camera := Basis.IDENTITY if rvec.is_zero_approx() else Basis(rvec.normalized(), rvec.length())
	if solve.has("pulled"):
		var pulled: Dictionary = solve["pulled"]
		tvec += world_to_camera * Vector3(pulled["dx"], pulled["dy"], pulled["dz"])
	# 相机的三根轴和中心（世界坐标）：R 的转置的三列
	var camera_to_world := world_to_camera.transposed()
	var center := -(camera_to_world * tvec)
	# Godot 相机 x 向右、y 向上、z 朝后；OpenCV 相机 x 向右、y 向下、z 朝前
	return Transform3D(
		Basis(_direction(camera_to_world.x), -_direction(camera_to_world.y), -_direction(camera_to_world.z)),
		_position(center))


## 像素焦距 → 竖直 fov（度）
func fov_of(f_px: float) -> float:
	return rad_to_deg(2.0 * atan(FRAME_HALF_HEIGHT_PX / f_px))


func _load_solve() -> Dictionary:
	var text := FileAccess.get_file_as_string(solve_file)
	var parsed: Variant = JSON.parse_string(text)
	if not parsed is Dictionary:
		push_error("解算文件读不了：%s（%s）" % [solve_file, error_string(FileAccess.get_open_error())])
		return {}
	var root: Dictionary = parsed
	if solve_key.is_empty():
		return root
	if not root.has(solve_key):
		push_error("解算文件 %s 里没有键 %s" % [solve_file, solve_key])
		return {}
	return root[solve_key]


## PC 世界坐标 → 档案盒局部坐标
func _position(pc: Vector3) -> Vector3:
	return Vector3(
		(pc.x - BOX_WIDTH_PC * 0.5) / PC_PER_UNIT,
		(BOX_HEIGHT_PC - pc.y) / PC_PER_UNIT,
		(-pc.z - BOX_THICKNESS_PC * 0.5) / PC_PER_UNIT)


## PC 世界里的方向 → 档案盒局部的方向
func _direction(pc: Vector3) -> Vector3:
	return Vector3(pc.x, -pc.y, -pc.z)


func _vector3(values: Array) -> Vector3:
	return Vector3(values[0], values[1], values[2])
