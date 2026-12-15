class_name ArrayTimeline
extends Node
## 23.84–28.2s 连续镜头（docs/lab-notes/array-motion.md）：读 tools/blender/shots/motion_24_27.json，每帧按时间摆相机、阵列每块盒子的高度、抽出盒，写光的轨道。
## 这份文件是这段动画的唯一来源，时间都是原片的秒数。帧间线性插值，相机 slerp。世界原点固定在 26.0s 的抽出盒，整段不变。
## 光的轨道：阵列三张图集的混合（V → 锥 → 盒子升走以后）、屏幕淡出（9 个参数，标签跟着），抽出盒按高度取两张相邻的图集混、自己的淡出强度。

## 动画文件：逐帧的相机、抽出盒、全部盒子的 dy、光的轨道
@export_file("*.json") var motion_file: String = "res://tools/blender/shots/motion_24_27.json"
## 定格在这个时刻（秒），截图用。小于 0 时从头循环播放
@export var freeze_time: float = -1.0
## 非空时逐帧定格截图到这个目录（验收用，舞台的 1920×1080，带后期）：f001.png 是文件的第一帧，存完退出
@export var sequence_dir: String = ""
## 关掉屏幕淡出（拟合淡出要的无淡出图）
@export var fade_enabled: bool = true
## 大于等于 0 时阵列的图集位置不走轨道，用这个值（0 只看 V，1 只看锥，2 只看盒子升走以后）
@export var atlas_mix_override: float = -1.0
@export var camera: SolvedCamera
@export var array: ArchiveArray
@export var cassette: ArchiveCassette
## 标签纸的配方（动画文件有 slot_paper 才用）
@export var label_paper_material: ShaderMaterial

## 每次按时间摆好以后发，平面层跟着它走（LabShot.flat_clock）
signal time_changed(seconds: float)

## 逐帧截图时每帧摆好后等几帧再存：3D 视口、舞台都要画完
const SEQUENCE_SETTLE_FRAMES := 3
## 配方的参数名
const MIX_PARAMETER := &"atlas_mix"
const ATLAS_PARAMETER := &"light_atlas"
const ATLAS_B_PARAMETER := &"light_atlas_b"
const FADE_STRENGTH_PARAMETER := &"fade_strength"
const FADE_CENTER_PARAMETER := &"fade_center"
const FADE_AXES_PARAMETER := &"fade_axes"
const FADE_POWER_PARAMETER := &"fade_power"
const FADE_RANGE_PARAMETER := &"fade_range"
## 图集位置过了这个数，第三张开始混，标签纸跟着淡入
const PAPER_FROM_POSITION := 1.0
## 文件里 fade 九个数的下标：中心两个、半轴四个、指数、范围两个
const FADE_COUNT := 9

var _start_time: float = 0.0
var _frame_step: float = 0.0
var _origin: Vector3 = Vector3.ZERO
var _rotations: Array[Quaternion] = []
var _origins: PackedVector3Array = []
## 抽出盒每帧的 dx、dy、dz（PC）、切变（每 PC 高度走多少 x、z）
var _pulled_position: PackedVector3Array = []
var _pulled_shear: PackedVector2Array = []
var _plate_dy: Array[PackedFloat32Array] = []
var _atlas_mix: PackedFloat32Array = []
var _fade: Array[PackedFloat32Array] = []
var _pulled_fade: PackedFloat32Array = []
var _label_gain: PackedVector3Array = []
## 抽出盒按高度的图集，高度从低到高（dy 从大到小）
var _pulled_atlases: Array[ImageTexture] = []
var _pulled_heights: PackedFloat32Array = []
var _current_atlas_a: int = -1
var _current_atlas_b: int = -1
var _time: float = 0.0


func _ready() -> void:
	if not _load_motion():
		set_process(false)
		return
	_time = freeze_time if freeze_time >= 0.0 else _start_time
	_apply(_time)
	if not sequence_dir.is_empty():
		set_process(false)
		_capture_sequence()


func _process(delta: float) -> void:
	if freeze_time >= 0.0:
		return
	_apply(_time)
	_time += delta
	var duration := _frame_step * (_rotations.size() - 1)
	if _time > _start_time + duration:
		_time = _start_time + fmod(_time - _start_time, duration)


## 跳到这个时刻（串全片时从外面调，和其他幕的时钟同一个接口）
func seek(time: float) -> void:
	_apply(time)


func _load_motion() -> bool:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(motion_file))
	if not parsed is Dictionary or not parsed.has("frames"):
		push_error("动画文件读不了：%s（%s）" % [motion_file, error_string(FileAccess.get_open_error())])
		return false
	var motion: Dictionary = parsed
	var origin: Dictionary = motion["pulled"]
	_origin = Vector3(origin["dx"], origin["dy"], origin["dz"])
	_start_time = float(motion["t0"])
	_frame_step = float(motion["dt"])
	for bake: Dictionary in motion["pulled_bakes"]:
		var atlas := ArchiveCassette.load_atlas(bake["file"])
		if atlas == null:
			return false
		_pulled_atlases.append(atlas)
		_pulled_heights.append(float(bake["dy"]))
	for frame: Dictionary in motion["frames"]:
		var pose := camera.pose_transform({"rvec": frame["rvec"], "tvec": frame["tvec"], "pulled": origin})
		_rotations.append(pose.basis.get_rotation_quaternion())
		_origins.append(pose.origin)
		_pulled_position.append(Vector3(frame["pulled_dx"], frame["pulled_dy"], frame["pulled_dz"]))
		_pulled_shear.append(Vector2(frame["pulled_shear_x"], frame["pulled_shear_z"]))
		_plate_dy.append(PackedFloat32Array(frame["dy"]))
		_atlas_mix.append(float(frame["atlas_mix"]))
		_fade.append(PackedFloat32Array(frame["fade"]))
		_pulled_fade.append(float(frame["pulled_fade"]))
		var gain: Array = frame["pulled_label_gain"]
		_label_gain.append(Vector3(gain[0], gain[1], gain[2]))
	camera.fov = camera.fov_of(float(motion["f_px"]))
	if motion.has("slot_paper") and label_paper_material != null:
		var paper: Dictionary = motion["slot_paper"]
		var color: Array = paper["color"]
		array.add_label_paper(int(paper["r"]), int(paper["k"]), Vector3(color[0], color[1], color[2]), label_paper_material)
	return true


func _apply(time: float) -> void:
	var frame_position := clampf((time - _start_time) / _frame_step, 0.0, _rotations.size() - 1.0)
	var a := mini(int(frame_position), _rotations.size() - 2)
	var b := a + 1
	var weight := frame_position - a
	camera.global_transform = Transform3D(Basis(_rotations[a].slerp(_rotations[b], weight)), _origins[a].lerp(_origins[b], weight))
	array.set_plate_dy(_plate_dy[a], _plate_dy[b], weight)
	var atlas_position := atlas_mix_override if atlas_mix_override >= 0.0 else lerpf(_atlas_mix[a], _atlas_mix[b], weight)
	array.set_atlas_position(atlas_position)
	array.set_label_paper_amount(clampf(atlas_position - PAPER_FROM_POSITION, 0.0, 1.0))
	var pulled_now := _pulled_position[a].lerp(_pulled_position[b], weight)
	cassette.transform = _pulled_transform(pulled_now, _pulled_shear[a].lerp(_pulled_shear[b], weight))
	_apply_fade(a, b, weight)
	_apply_pulled_atlas(pulled_now.y)
	cassette.set_label_gain(_label_gain[a].lerp(_label_gain[b], weight))
	time_changed.emit(time)


## 阵列（和标签）、抽出盒同一个淡出形状，抽出盒的强度单独走
func _apply_fade(a: int, b: int, weight: float) -> void:
	var fade: Array[float] = []
	fade.resize(FADE_COUNT)
	for i in FADE_COUNT:
		fade[i] = lerpf(_fade[a][i], _fade[b][i], weight)
	var center := Vector2(fade[0], fade[1])
	var axes := Vector4(fade[2], fade[3], fade[4], fade[5])
	var fade_range := Vector2(fade[7], fade[8])
	array.set_recipe_parameter(FADE_STRENGTH_PARAMETER, 1.0 if fade_enabled else 0.0)
	array.set_recipe_parameter(FADE_CENTER_PARAMETER, center)
	array.set_recipe_parameter(FADE_AXES_PARAMETER, axes)
	array.set_recipe_parameter(FADE_POWER_PARAMETER, fade[6])
	array.set_recipe_parameter(FADE_RANGE_PARAMETER, fade_range)
	cassette.set_baked_parameter(FADE_STRENGTH_PARAMETER, lerpf(_pulled_fade[a], _pulled_fade[b], weight) if fade_enabled else 0.0)
	cassette.set_baked_parameter(FADE_CENTER_PARAMETER, center)
	cassette.set_baked_parameter(FADE_AXES_PARAMETER, axes)
	cassette.set_baked_parameter(FADE_POWER_PARAMETER, fade[6])
	cassette.set_baked_parameter(FADE_RANGE_PARAMETER, fade_range)


## 抽出盒按这一刻的高度实时取相邻两张图集和比例，超出两头用最边上那张。换一对时比例正好是 0 或 1，看不出跳
func _apply_pulled_atlas(pulled_dy: float) -> void:
	var last := _pulled_heights.size() - 1
	var atlas_a := 0
	while atlas_a < last - 1 and pulled_dy < _pulled_heights[atlas_a + 1]:
		atlas_a += 1
	var atlas_b := mini(atlas_a + 1, last)
	var span := _pulled_heights[atlas_b] - _pulled_heights[atlas_a]
	var mix_now := clampf((pulled_dy - _pulled_heights[atlas_a]) / span, 0.0, 1.0) if span != 0.0 else 0.0
	if atlas_a != _current_atlas_a:
		_current_atlas_a = atlas_a
		cassette.set_baked_parameter(ATLAS_PARAMETER, _pulled_atlases[atlas_a])
	if atlas_b != _current_atlas_b:
		_current_atlas_b = atlas_b
		cassette.set_baked_parameter(ATLAS_B_PARAMETER, _pulled_atlases[atlas_b])
	cassette.set_baked_parameter(MIX_PARAMETER, mix_now)


## 抽出盒的摆放：Godot (x, y, z) = (dx, −dy, −dz) / 600，切变的支点在盒顶（y = 高度）：盒顶不动，往下 PC y 增加时 x 多 shear.x·y、PC z 多 shear.y·y
func _pulled_transform(pulled: Vector3, shear: Vector2) -> Transform3D:
	var offset := (pulled - _origin) / ArchiveArray.PC_PER_UNIT
	var height := ArchiveArray.BOX_HEIGHT_PC / ArchiveArray.PC_PER_UNIT
	return Transform3D(
		Vector3.RIGHT,
		Vector3(-shear.x, 1.0, shear.y),
		Vector3.BACK,
		Vector3(offset.x + shear.x * height, -offset.y, -offset.z - shear.y * height))


func _capture_sequence() -> void:
	var stage := get_tree().current_scene.get_node("Stage") as SubViewport
	for i in _rotations.size():
		_apply(_start_time + i * _frame_step)
		for wait in SEQUENCE_SETTLE_FRAMES:
			await RenderingServer.frame_post_draw
		var error := stage.get_texture().get_image().save_png("%s/f%03d.png" % [sequence_dir, i + 1])
		if error != OK:
			push_error("截图保存失败（%s）：%s" % [error_string(error), sequence_dir])
			get_tree().quit(1)
			return
	print("逐帧截图已保存：", sequence_dir)
	get_tree().quit(0)
