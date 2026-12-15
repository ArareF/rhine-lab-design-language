class_name VtCardRibbon
extends Node3D
## 真 3D 的卡片带：一串薄板沿一条闭合路径排开，每张板的朝向由路径和几个可动的量算出来（不是姿势插值）。时间表写 flow、twist、tilt 这些属性，再调 arrange(相机位置)。
## 板的局部轴：x 是横跨带子的宽，y 是高，z 是板面法线（默认沿路径切线，tilt 把它往 y 方向倒）。twist 绕切线转，一条带子就拧起来了；twist_wave 让拧的量沿路径起伏，改 twist_wave_phase 就是一道波顺着带子走。
## 半透明的板要从后往前画：每次 arrange 按到相机的距离排一遍实例顺序。路径、材质外部传入，库里不放图形。

## 闭合路径（首尾不重复）。路径要大致躺在 xy 平面里：参考方向用的是世界 z 轴
@export var path: PackedVector3Array = PackedVector3Array()
## 板的材质（resin_plate 之类，用实例顺序从后往前混合）
@export var card_material: Material
## 小件（板角上的珠子）的材质，留空不画
@export var bead_material: Material
@export var card_count: int = 200
## 板的完整尺寸：宽、高、厚
@export var card_size: Vector3 = Vector3(1.0, 0.67, 0.05)
@export var card_bevel: float = 0.012
## 珠子的半径、在板面上的位置（板局部 xy，±1 是板的边）
@export var bead_radius: float = 0.014
@export var bead_at: Vector2 = Vector2(-0.93, -0.9)

## 沿路径滚动（单位是卡片间距）
var flow: float = 0.0
## 绕切线的基础转角（弧度）
var twist: float = 0.0
## 沿路径一整圈多拧多少（弧度）。闭合路径上要是 2π 的整数倍才接得上
var twist_per_loop: float = 0.0
## 拧的起伏：幅度（弧度）、一圈几个波、相位（弧度）
var twist_wave: float = 0.0
var twist_wave_count: float = 2.0
var twist_wave_phase: float = 0.0
## 板面法线相对切线往板高方向倒多少（弧度）、起伏幅度（相位和拧的波一起走）
var tilt: float = 0.0
var tilt_wave: float = 0.0
## 板绕自己的高度轴偏多少（弧度）：板的两个角错开，带子的边读成锯齿；起伏幅度（相位错开四分之一）
var yaw: float = 0.0
var yaw_wave: float = 0.0
## 第二道波（可选，幅度默认 0，不起作用）：一圈几个波、相位，拧、倒、偏各自的幅度。和第一道叠加，带宽和明暗的起伏才不规整
var second_wave_count: float = 3.0
var second_wave_phase: float = 0.0
var second_twist_wave: float = 0.0
var second_tilt_wave: float = 0.0
var second_yaw_wave: float = 0.0

## 重采样的点数（均匀弧长）：卡片数的整数倍以上就够
const SAMPLES_PER_CARD := 8
## 排序键：到相机的距离按这个精度取整，再把实例序号拼在低位
const SORT_PRECISION := 4096.0
const SORT_INDEX_RANGE := 16384.0
## MultiMesh 缓冲里每个实例占多少个浮点（3×4 变换 + 自定义）
const INSTANCE_FLOATS := 16
const PATH_AABB_MARGIN := 4.0

var _plates: MultiMeshInstance3D = null
var _beads: MultiMeshInstance3D = null
var _points := PackedVector3Array()
var _tangents := PackedVector3Array()
var _loop_length: float = 1.0
var _keys := PackedFloat64Array()
var _poses: Array[Transform3D] = []
var _plate_buffer := PackedFloat32Array()
var _bead_buffer := PackedFloat32Array()


## path、材质、尺寸都设好以后调一次
func build() -> void:
	_resample()
	var box := VtRoundedBoxMesh.new()
	box.size = card_size
	box.radius = card_bevel
	_plates = _make_layer(box, card_material)
	_plate_buffer.resize(card_count * INSTANCE_FLOATS)
	if bead_material != null:
		var sphere := SphereMesh.new()
		sphere.radius = bead_radius
		sphere.height = bead_radius * 2.0
		sphere.radial_segments = 24
		sphere.rings = 12
		_beads = _make_layer(sphere, bead_material)
		_bead_buffer.resize(card_count * INSTANCE_FLOATS)
	_poses.resize(card_count)
	_keys.resize(card_count)
	if card_material is ShaderMaterial:
		(card_material as ShaderMaterial).set_shader_parameter(&"plate_half", card_size * 0.5)
		(card_material as ShaderMaterial).set_shader_parameter(&"stack_pitch", _loop_length / card_count)


## 按现在的属性摆好全部的板。camera_position 用来排前后
func arrange(camera_position: Vector3) -> void:
	for i in card_count:
		var pose := _pose_at((i + flow) / card_count)
		_poses[i] = pose
		var depth := camera_position.distance_to(global_transform * pose.origin)
		_keys[i] = -roundf(depth * SORT_PRECISION) * SORT_INDEX_RANGE + i
	_keys.sort()
	for slot in card_count:
		var key := _keys[slot]
		var index := int(fposmod(key, SORT_INDEX_RANGE))
		_write_pose(_plate_buffer, slot, _poses[index], index)
		if _beads != null:
			var bead := _poses[index]
			bead.origin += bead.basis * Vector3(bead_at.x * card_size.x * 0.5, bead_at.y * card_size.y * 0.5, card_size.z * 0.5)
			_write_pose(_bead_buffer, slot, bead, index)
	_plates.multimesh.buffer = _plate_buffer
	if _beads != null:
		_beads.multimesh.buffer = _bead_buffer


func _pose_at(fraction: float) -> Transform3D:
	var along := fposmod(fraction, 1.0)
	var position_in_samples := along * _points.size()
	var a := int(position_in_samples) % _points.size()
	var b := (a + 1) % _points.size()
	var weight := position_in_samples - floorf(position_in_samples)
	var point := _points[a].lerp(_points[b], weight)
	var tangent := _tangents[a].lerp(_tangents[b], weight).normalized()
	var wave_angle := TAU * twist_wave_count * along + twist_wave_phase
	var second_angle := TAU * second_wave_count * along + second_wave_phase
	var roll := twist + twist_per_loop * along + twist_wave * sin(wave_angle) + second_twist_wave * sin(second_angle)
	# 参考方向：路径平面内的法向、出平面的方向。切线不会平行于 z，所以一路连续
	var side := tangent.cross(Vector3.BACK).normalized()
	var out := side.cross(tangent)
	var across := side * cos(roll) + out * sin(roll)
	var lean := tilt + tilt_wave * cos(wave_angle) + second_tilt_wave * cos(second_angle)
	var high := tangent.cross(across)
	var normal := tangent * cos(lean) + high * sin(lean)
	var up := normal.cross(across)
	var turn := yaw + yaw_wave * sin(wave_angle + PI * 0.5) + second_yaw_wave * sin(second_angle + PI * 0.5)
	var turned_across := across * cos(turn) + normal * sin(turn)
	var turned_normal := normal * cos(turn) - across * sin(turn)
	return Transform3D(Basis(turned_across, up, turned_normal), point)


func _write_pose(buffer: PackedFloat32Array, slot: int, pose: Transform3D, index: int) -> void:
	var at := slot * INSTANCE_FLOATS
	var axes := pose.basis
	buffer[at] = axes.x.x
	buffer[at + 1] = axes.y.x
	buffer[at + 2] = axes.z.x
	buffer[at + 3] = pose.origin.x
	buffer[at + 4] = axes.x.y
	buffer[at + 5] = axes.y.y
	buffer[at + 6] = axes.z.y
	buffer[at + 7] = pose.origin.y
	buffer[at + 8] = axes.x.z
	buffer[at + 9] = axes.y.z
	buffer[at + 10] = axes.z.z
	buffer[at + 11] = pose.origin.z
	# 自定义数据：这张板的序号（现在的材质没用，留给按板换印刷）
	buffer[at + 12] = float(index)
	buffer[at + 13] = 0.0
	buffer[at + 14] = 0.0
	buffer[at + 15] = 0.0


func _make_layer(mesh: Mesh, material: Material) -> MultiMeshInstance3D:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_custom_data = true
	batch.mesh = mesh
	batch.instance_count = card_count
	var extent := AABB(_points[0], Vector3.ZERO)
	for point in _points:
		extent = extent.expand(point)
	batch.custom_aabb = extent.grow(PATH_AABB_MARGIN)
	var layer := MultiMeshInstance3D.new()
	layer.multimesh = batch
	layer.material_override = material
	layer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(layer)
	return layer


## 按弧长均匀重采样，算切线
func _resample() -> void:
	var count := path.size()
	var running := PackedFloat32Array()
	running.resize(count + 1)
	var total := 0.0
	for i in count:
		running[i] = total
		total += path[i].distance_to(path[(i + 1) % count])
	running[count] = total
	_loop_length = total
	var samples := card_count * SAMPLES_PER_CARD
	_points.resize(samples)
	_tangents.resize(samples)
	var at := 0
	for i in samples:
		var wanted := total * i / samples
		while running[at + 1] < wanted:
			at += 1
		var weight := (wanted - running[at]) / maxf(running[at + 1] - running[at], 0.000001)
		_points[i] = path[at].lerp(path[(at + 1) % count], weight)
	for i in samples:
		_tangents[i] = (_points[(i + 1) % samples] - _points[(i - 1 + samples) % samples]).normalized()
