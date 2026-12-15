class_name DarkActTimeline
extends Node
## R6 暗色档案和退出 239.52–308.6s 的总时钟（docs/lab-notes/R6-dark.md）。3D 只有暗色双环一段（291.48–300.44），相机是看片定的关键帧，其余都在平面层（lab/flat/dark_layer.gd）。
## 时间接口和 ArchiveActTimeline 一样：freeze_time 定格，sequence_dir 逐帧截图，seek_probe 验证往回跳，time_changed 带平面层。串全片时从外面调 seek。

## 定格在这个时刻（秒），截图用。小于 0 时从头循环播放
@export var freeze_time: float = -1.0
## 非空时逐帧定格截图到这个目录：f001.png 是 sequence_from 那一帧，存完退出
@export var sequence_dir: String = ""
## 逐帧截图的范围（秒）。小于 0 表示整段
@export var sequence_from: float = -1.0
@export var sequence_to: float = -1.0
## 逐帧截图每隔几帧存一张（看幕结构时用）
@export var sequence_stride: int = 1
## 验证往回跳用：大于等于 0 时开始前先跳到这个时刻再跳回来，画面应该和直接定格一样
@export var seek_probe: float = -1.0
## 从这个时刻开始播（量某一段的帧率用）
@export var play_from: float = -1.0
@export var camera: Camera3D
## 双环和地面，只有这一段才画
@export var rings: Node3D
@export var floor_material: ShaderMaterial
## 网格地面在这一幕怎么摆（地面的局部 xy，世界单位）：格子原点、铺开的中心。配方里不存这两个数。这一幕地面整张淡入（配方的 reveal_radius 取整张），中心暂时不起作用；命令行用 --node.Timeline:floor_grid_origin=… 覆盖
@export var floor_grid_origin: Vector2 = Vector2(-2.48333, 3.26667)
@export var floor_reveal_center: Vector2 = Vector2(0.3, 1.9)
@export var exploded: DarkRings

## 每次按时间摆好以后发，平面层跟着它走（LabShot.flat_clock）
signal time_changed(seconds: float)

const T_START := 239.52
const T_END := 308.6
const FRAME_STEP := 0.04
const SEQUENCE_SETTLE_FRAMES := 3

const T_RINGS_ON := 291.48
const T_RINGS_OFF := 300.44
## 中间几格双环整个黑掉（平面层还在）
const BLACK_FRAMES: Array[float] = [295.96, 296.32, 297.2]
## 地面淡入
const T_FLOOR_IN := 292.0
const FLOOR_IN_SEC := 0.9
## 方位角大于这个时小柱朝着相机
const PEGS_MIN_AZIMUTH := 30.0

## 相机：几段，段之间硬切。每段一串 [时刻, 方位角（度，相机在注视点的哪一边）, 仰角（度）, 距离, 注视点 x, y, z, 焦距 px]。看片量大环中心和半径再反算的（R6 笔记「方案」），不是解算
const CAMERA_SHOTS := [
	[[291.48, -86.0, 86.0, 14.328, 0.183, 1.754, 0.253, 6000.0], [291.92, -86.0, 82.0, 14.328, 0.185, 1.735, 0.254, 6000.0], [292.12, -86.0, 80.0, 14.108, 0.177, 1.706, 0.25, 6000.0], [292.52, -76.0, 54.0, 14.108, 0.265, 1.391, -0.068, 6000.0], [292.92, -77.0, 44.0, 13.585, 0.133, 1.523, -0.027, 6000.0], [293.32, -79.0, 40.0, 14.108, 0.063, 1.578, 0.034, 6000.0], [293.72, -76.0, 38.0, 14.108, 0.061, 1.627, 0.046, 6000.0], [294.52, -76.0, 38.0, 14.108, 0.02, 1.616, 0.046, 6000.0], [294.92, -72.0, 38.0, 14.108, 0.008, 1.638, 0.037, 6000.0]],
	[[294.96, -7.0, 34.0, 13.929, -0.208, 1.771, -0.096, 6000.0], [295.0, -7.0, 34.0, 13.929, -0.208, 1.771, -0.096, 6000.0]],
	[[295.0, 57.0, 33.0, 14.036, 0.167, 1.591, -0.182, 6000.0], [295.08, 57.0, 33.0, 14.036, 0.167, 1.591, -0.182, 6000.0]],
	[[295.12, -39.0, 36.0, 14.108, -0.09, 1.697, -0.111, 6000.0], [295.52, -27.0, 36.0, 14.108, -0.127, 1.731, -0.111, 6000.0], [295.92, -7.0, 34.0, 13.929, -0.195, 1.77, -0.116, 6000.0], [296.04, -7.0, 34.0, 13.929, -0.208, 1.771, -0.096, 6000.0]],
	[[296.04, 57.0, 33.0, 14.036, 0.167, 1.591, -0.182, 6000.0], [296.36, 57.0, 33.0, 14.036, 0.167, 1.591, -0.182, 6000.0]],
	[[296.36, -7.0, 34.0, 13.929, -0.208, 1.771, -0.096, 6000.0], [296.4, -7.0, 34.0, 13.929, -0.208, 1.771, -0.096, 6000.0]],
	[[296.4, 57.0, 33.0, 14.036, 0.167, 1.591, -0.182, 6000.0], [297.24, 58.0, 33.0, 14.036, 0.168, 1.602, -0.182, 6000.0]],
	[[297.24, -7.0, 34.0, 13.929, -0.208, 1.771, -0.096, 6000.0], [297.28, -7.0, 34.0, 13.929, -0.208, 1.771, -0.096, 6000.0]],
	[[297.28, 58.0, 33.0, 14.036, 0.168, 1.602, -0.182, 6000.0], [298.32, 65.6, 33.0, 14.036, 0.043, 1.743, -0.182, 6000.0], [299.12, 75.6, 36.0, 13.755, 0.14, 1.773, -0.102, 6000.0], [299.92, 79.0, 38.0, 13.755, 0.263, 1.759, -0.048, 6000.0], [300.16, 80.0, 38.0, 13.755, 0.261, 1.772, -0.048, 6000.0]],
	[[300.16, 80.0, 30.0, 8.874, 0.194, 1.606, 0.15, 6000.0], [300.44, 84.0, 10.0, 5.002, -0.009, 1.615, 0.25, 6000.0]],
]

## 下面这些是时间表写的，_push 再摆相机
var cam_azimuth: float = 0.0
var cam_elevation: float = 90.0
var cam_distance: float = 9.0
var cam_target_x: float = 0.0
var cam_target_y: float = 0.0
var cam_target_z: float = 0.0
var cam_focal: float = 3600.0
var rings_on: float = 0.0
var floor_opacity: float = 0.0

var _motion := VtChoreography.new()
var _time: float = T_START


func _ready() -> void:
	if floor_material != null:
		floor_material.set_shader_parameter(&"grid_origin", floor_grid_origin)
		floor_material.set_shader_parameter(&"reveal_center", floor_reveal_center)
	_choreograph(_motion)
	_motion.set_tempo(VtChoreography.Tempo.ORIGINAL)
	_time = freeze_time if freeze_time >= 0.0 else maxf(play_from, T_START)
	if seek_probe >= 0.0:
		seek(seek_probe)
	seek(_time)
	if not sequence_dir.is_empty():
		set_process(false)
		_capture_sequence()


func _process(delta: float) -> void:
	if freeze_time >= 0.0:
		return
	_time += delta
	if _time > T_END:
		_time = T_START + fmod(_time - T_START, T_END - T_START)
	seek(_time)


## 跳到这个时刻
func seek(time: float) -> void:
	_motion.apply(time)
	_push()
	time_changed.emit(time)


func _choreograph(motion: VtChoreography) -> void:
	motion.set_at(self, T_RINGS_ON, {"rings_on": 1.0})
	motion.set_at(self, T_RINGS_OFF, {"rings_on": 0.0})
	for at in BLACK_FRAMES:
		motion.set_at(self, at, {"rings_on": 0.0})
		motion.set_at(self, at + FRAME_STEP, {"rings_on": 1.0})
	motion.ramp(self, ^"floor_opacity", T_FLOOR_IN, FLOOR_IN_SEC, 0.0, 1.0, VtChoreography.Ease.IN_OUT_CUBIC)
	for shot: Array in CAMERA_SHOTS:
		_camera_shot(motion, shot)


func _camera_shot(motion: VtChoreography, shot: Array) -> void:
	var properties: Array[NodePath] = [^"cam_azimuth", ^"cam_elevation", ^"cam_distance", ^"cam_target_x", ^"cam_target_y", ^"cam_target_z", ^"cam_focal"]
	for column in properties.size():
		for i in range(1, shot.size()):
			var from: Array = shot[i - 1]
			var to: Array = shot[i]
			motion.ramp(self, properties[column], from[0], to[0] - from[0], from[column + 1], to[column + 1], VtChoreography.Ease.LINEAR)


func _push() -> void:
	var on := rings_on > 0.5
	if rings != null:
		rings.visible = on
	if floor_material != null:
		floor_material.set_shader_parameter(&"opacity", floor_opacity)
	if not on or camera == null:
		return
	if exploded != null:
		exploded.set_pegs_visible(cam_azimuth > PEGS_MIN_AZIMUTH)
	camera.fov = rad_to_deg(2.0 * atan(SolvedCamera.FRAME_HALF_HEIGHT_PX / cam_focal))
	camera.global_transform = _orbit(deg_to_rad(cam_azimuth), deg_to_rad(cam_elevation), cam_distance, Vector3(cam_target_x, cam_target_y, cam_target_z))


## 盒面坐标：地面是 xy，z 朝上。方位角 az 的相机在注视点的 (cos az, sin az) 那边，仰 el
func _orbit(az: float, el: float, distance: float, target: Vector3) -> Transform3D:
	var side := Vector3(cos(az), sin(az), 0.0)
	var back := side * cos(el) + Vector3(0.0, 0.0, sin(el))
	var up := Vector3(0.0, 0.0, cos(el)) - side * sin(el)
	var right := up.cross(back).normalized()
	return Transform3D(Basis(right, up, back), target + back * distance)


func _capture_sequence() -> void:
	var stage := get_tree().current_scene.get_node("Stage") as SubViewport
	var from_time := sequence_from if sequence_from >= 0.0 else T_START
	var to_time := sequence_to if sequence_to >= 0.0 else T_END
	var count := int(round((to_time - from_time) / FRAME_STEP)) + 1
	var saved := 0
	for i in range(0, count, sequence_stride):
		seek(from_time + i * FRAME_STEP)
		for wait in SEQUENCE_SETTLE_FRAMES:
			await RenderingServer.frame_post_draw
		saved += 1
		var error := stage.get_texture().get_image().save_png("%s/f%04d.png" % [sequence_dir, saved])
		if error != OK:
			push_error("截图保存失败（%s）：%s" % [error_string(error), sequence_dir])
			get_tree().quit(1)
			return
	print("逐帧截图已保存：", sequence_dir, " 共 ", saved, " 张")
	get_tree().quit(0)
