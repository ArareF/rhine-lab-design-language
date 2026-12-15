extends SceneTree
## 切镜头的探针（docs/lab-notes/R7-chain.md）：在 lab 里按数字键切走再切回，确认 film_finish 的参数恢复、画面和直接打开一样。
## 运行：godot --path <项目> -s res://lab/tests/shot_switch_probe.gd -- --out=<绝对目录>
## 数字键 1–9 只够到镜头列表前 9 个，后面的幕直接调 _load_shot。每一步存一张图（<标签>.png），图和直接打开的基线比由外面的脚本做；参数在这里比。

## 数字键（列表按字母排序）
const KEY_ARCHIVE := KEY_1
const KEY_ARRAY := KEY_2
const KEY_ARRAY_0026 := KEY_3
const KEY_MOTION_FLAT := KEY_5
const KEY_CLEAR := KEY_8
const KEY_FROSTED := KEY_9
const SETTLE_FRAMES := 20

var _out: String = ""
var _lab: Control = null
var _baseline: Dictionary = {}
var _failures: int = 0


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out = arg.trim_prefix("--out=")
	change_scene_to_file("res://lab/lab.tscn")
	_run.call_deferred()


func _run() -> void:
	while current_scene == null or not current_scene.is_node_ready():
		await process_frame
	_lab = current_scene as Control
	await _settle()
	_baseline["array"] = _film_values()
	await _snap("0_array")
	# 按键：切走再切回
	await _press(KEY_CLEAR)
	await _snap("1_clear")
	_baseline["cassette_clear"] = _film_values()
	await _press(KEY_ARCHIVE)
	await _freeze(42.0)
	await _snap("2_archive_42")
	await _press(KEY_ARRAY)
	_compare("array", "archive_act 切回 array")
	await _snap("3_array_back")
	await _press(KEY_MOTION_FLAT)
	await _freeze(27.0)
	await _snap("4_motion_27")
	await _press(KEY_CLEAR)
	_compare("cassette_clear", "array_motion_flat 切回 cassette_clear")
	await _snap("5_clear_back")
	await _press(KEY_FROSTED)
	await _snap("6_frosted")
	await _press(KEY_ARRAY_0026)
	await _snap("7_array_0026")
	# 数字键够不到的幕：每幕切进来定格一张，切回 array 比参数
	for entry: Array in [["opening_act", 22.0], ["index_founder_act", 70.0], ["department_act", 190.0], ["infinity_act", 215.0], ["infinity_act", 232.0], ["dark_act", 295.0], ["archive_act", 36.0]]:
		_lab.call("_load_shot", entry[0])
		await _freeze(entry[1])
		await _snap("8_%s_%s" % [entry[0], entry[1]])
		await _press(KEY_ARRAY)
		_compare("array", "%s 切回 array" % entry[0])
		await _snap("9_array_after_%s_%s" % [entry[0], entry[1]])
	print("切镜头探针结束，参数不一致 %d 处" % _failures)
	quit(0)


func _press(keycode: Key) -> void:
	var key := InputEventKey.new()
	key.keycode = keycode
	key.physical_keycode = keycode
	key.pressed = true
	Input.parse_input_event(key)
	await process_frame
	key = key.duplicate() as InputEventKey
	key.pressed = false
	Input.parse_input_event(key)
	await _settle()


func _settle() -> void:
	for i in SETTLE_FRAMES:
		await process_frame
	await RenderingServer.frame_post_draw


func _freeze(time: float) -> void:
	var clock: Node = (_lab.get("_shot") as Node).get_node("Timeline")
	clock.set("freeze_time", time)
	clock.call("seek", time)
	await _settle()


func _snap(tag: String) -> void:
	var stage := _lab.get_node("Stage") as SubViewport
	var path := "%s/%s.png" % [_out, tag]
	var error := stage.get_texture().get_image().save_png(path)
	print("%s：%s" % [tag, "存了" if error == OK else error_string(error)])


## 没设过的参数按着色器默认值算（null 和等于默认值是一回事）
func _film_values() -> Dictionary:
	var film := (_lab.get_node("Stage/Film") as CanvasItem).material as ShaderMaterial
	var values := VtStage.film_parameters(film)
	for parameter: StringName in values:
		if values[parameter] == null:
			values[parameter] = RenderingServer.shader_get_parameter_default(film.shader.get_rid(), parameter)
	return values


## 现在的参数和第一次打开这个镜头时比
func _compare(baseline: String, label: String) -> void:
	var before: Dictionary = _baseline[baseline]
	var now := _film_values()
	var different: PackedStringArray = []
	for parameter: StringName in now:
		if before.get(parameter) != now[parameter]:
			different.append("%s: %s → %s" % [parameter, before.get(parameter), now[parameter]])
	if different.is_empty():
		print("参数一致：%s" % label)
	else:
		_failures += different.size()
		print("参数不一致：%s：%s" % [label, ", ".join(different)])
