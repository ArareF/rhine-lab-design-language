extends VtStage
## 玻璃实验室（docs/GLASS.md §6）。舞台是库里的 VtStage（addons/vitrine/stage/，叠法、调色管线、渲染质量的说明在那里），
## lab.tscn 继承 stage.tscn，所以 View3D、Stage、Stage/Film、Stage/Flat、Display 这些节点路径就在场景根下面。
## 实验室自己加的：Stage/Compare（对照层，在 Flat 后面）、Hud、切镜头、命令行覆盖、截图、帧率统计、全片串联。
##
## 命令行：godot --path <项目> res://lab/lab.tscn -- --shot=<名字> --capture=<绝对路径.png> --frames=<帧数>
## 按键：数字键切镜头；C 切对照模式（关 / 擦除 / 半透明 / 差值）；[ ] 切金帧。
##
## 调色管线（docs/GLASS.md §5、§6）：加载镜头时按镜头环境的 tonemap_mode 设舞台的 graded。
## 被覆盖成其他映射器（如 --env.tonemap_mode=4 做 AgX 对照）时退回旧做法，由 3D 视口自己做色调映射。
##
## 镜头的 viewport_overrides、film_overrides（LabShot）在加载时设给 View3D、film_finish。切镜头时 film_finish 的全部参数先回到开机时的值（镜头 seek 时写的模糊、故障也一起），所以不漏到下一个镜头。
##
## A/B 实验用的命令行覆盖（值按 str_to_var 解析，解析不了就当字符串；以 res:// 开头时按资源加载）：
##   --view.<属性>=<值>          View3D 的属性，在 viewport_overrides 之后，如 --view.use_taa=true
##   --env.<属性>=<值>           镜头环境的属性（在 environment_overrides 之后），如 --env.glow_blend_mode=0
##   --film.<参数>=<值>          film_finish 的着色器参数，如 --film.contrast=0.8
##   --node.<节点路径>:<属性>=<值>  镜头里节点的属性，在加入场景树之前设置，如 --node.Cassettes:cassette_pitch=0.9；
##                               属性可以是子路径，如 --node.Camera/FocusHaze:surface_material_override/0:shader_parameter/focus_tilt=Vector2(-20,0)
##   --mat.<材质名>.<参数>=<值>   <材质名>.tres 的着色器参数（只改内存里的实例）。按名字先找 addons/vitrine/materials/（通用配方），
##                               再找 lab/materials/（跟着原片走的配方）；材质名带 "/" 时是 res:// 下的相对路径
##   --flat.<属性>=<值>          镜头平面层根节点的属性，如 --flat.tempo=1 切交互节奏
##   --benchmark=<帧数>          关垂直同步，跑完预热后统计这么多帧的平均帧率，打印后退出
##   --orbit=<度每秒>            相机绕注视点匀速转（看运动中的拖影）
##
## 全片串联（docs/lab-notes/R7-chain.md，FilmChain）：带 --full 时不加载单个镜头，别的镜头参数都不读，数字键不管用：
##   --full=<起始秒>             从这一秒按原片节奏连播到片尾，播完退出
##   --full_to=<秒>              播到这一秒
##   --full_seq=<目录>           不实时播，逐帧存 f<原片帧号>.jpg
##   --full_settle=<帧数>        逐帧存图时每帧等几帧（默认 3；1 就是实时的情况）
##   --full_measure=1            关垂直同步量帧耗时，播完打印帧率、换幕最差帧
##   --full_log=<路径>           每帧耗时写成 CSV（配合 --full_measure）

const SHOTS_DIR := "res://lab/shots/"
const FRAMES_DIR := "res://reference/frames/"
## --mat. 按名字找配方的目录，按这个顺序找。两个目录不放同名文件
const MATERIALS_DIRS: Array[String] = ["res://addons/vitrine/materials/", "res://lab/materials/"]
const DEFAULT_SHOT := "array"
## 截图前等待的帧数，让次表面、泛光、景深稳定下来
const DEFAULT_CAPTURE_FRAMES := 60
## 帧率统计前的预热帧数
const BENCHMARK_WARMUP_FRAMES := 120
## 数字键 1–9 对应镜头列表的前 9 个
const MAX_SHOT_KEYS := 9
const USEC_PER_SEC := 1000000.0

enum CompareMode { OFF, WIPE, OVERLAY, DIFFERENCE }
const COMPARE_MODE_NAMES: PackedStringArray = ["关", "擦除", "半透明", "差值"]

@onready var _compare: TextureRect = $Stage/Compare
@onready var _hud: Label = $Hud

var _shot_names: PackedStringArray = []
var _shot_name: String = ""
var _shot: Node3D = null
var _frame_names: PackedStringArray = []
var _frame_index: int = -1
var _compare_mode: CompareMode = CompareMode.OFF
## 命令行覆盖，键是去掉 "--" 的参数名
var _args: Dictionary = {}
## 被镜头的 viewport_overrides 改过的 View3D 属性的原值，切镜头时恢复
var _view_defaults: Dictionary = {}
## 全片串联（带 --full 时才有）
var _film_chain: FilmChain = null


func _ready() -> void:
	# 舞台：渲染质量、接贴图、记下 film_finish 开机时的值
	super()
	_shot_names = _list_files(SHOTS_DIR, "tscn")
	_frame_names = _list_files(FRAMES_DIR, "png")
	_args = _parse_user_args()
	if _args.has("full"):
		_run_film_chain()
		return
	var capture_path: String = _args.get("capture", "")
	var frames: int = (_args.get("frames", "") as String).to_int()
	var benchmark_frames: int = (_args.get("benchmark", "") as String).to_int()
	var loaded := _load_shot(_args.get("shot", DEFAULT_SHOT))
	_set_compare_mode(CompareMode.OFF)
	if capture_path.is_empty() and benchmark_frames <= 0:
		_update_hud()
		return
	_hud.hide()
	# 截图、统计帧率是自动跑的，不听按键：窗口会抢焦点，用户正好按到数字键就切了镜头
	set_process_unhandled_input(false)
	if not loaded:
		get_tree().quit(1)
		return
	if benchmark_frames > 0:
		_benchmark(benchmark_frames)
	else:
		_capture(capture_path, frames if frames > 0 else DEFAULT_CAPTURE_FRAMES)


func _process(delta: float) -> void:
	_orbit_camera(delta)
	if _compare_mode == CompareMode.WIPE:
		var rect := _stage_rect()
		var t := (get_local_mouse_position().x - rect.position.x) / rect.size.x
		(_compare.material as ShaderMaterial).set_shader_parameter("wipe_position", clampf(t, 0.0, 1.0))


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo or _film_chain != null:
		return
	match key.keycode:
		KEY_C:
			_set_compare_mode(((_compare_mode + 1) % CompareMode.size()) as CompareMode)
		KEY_BRACKETLEFT:
			_step_golden_frame(-1)
		KEY_BRACKETRIGHT:
			_step_golden_frame(1)
		_:
			var slot := key.keycode - KEY_1
			if slot >= 0 and slot < mini(_shot_names.size(), MAX_SHOT_KEYS):
				_load_shot(_shot_names[slot])
	_update_hud()


func _run_film_chain() -> void:
	_film_chain = FilmChain.new()
	_film_chain.from_time = (_args["full"] as String).to_float()
	_film_chain.to_time = (_args.get("full_to", str(FilmChain.FILM_END)) as String).to_float()
	_film_chain.sequence_dir = _args.get("full_seq", "")
	_film_chain.sequence_settle = (_args.get("full_settle", str(_film_chain.sequence_settle)) as String).to_int()
	_film_chain.measure = _args.has("full_measure")
	_film_chain.log_path = _args.get("full_log", "")
	add_child(_film_chain)
	_film_chain.run(view_3d, canvas, film_rect, flat, display, _hud)


## 解析 `--` 之后的用户参数：--key=value
func _parse_user_args() -> Dictionary:
	var args := {}
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--") and arg.contains("="):
			args[arg.substr(2).get_slice("=", 0)] = arg.get_slice("=", 1)
	return args


## 目录下指定扩展名的文件名（不含扩展名），按字母排序
func _list_files(dir: String, extension: String) -> PackedStringArray:
	var names: PackedStringArray = []
	for file in DirAccess.get_files_at(dir):
		if file.get_extension() == extension:
			names.append(file.get_basename())
	names.sort()
	return names


func _load_shot(shot_name: String) -> bool:
	var path := SHOTS_DIR + shot_name + ".tscn"
	var scene := load(path) as PackedScene
	if scene == null:
		push_error("找不到镜头：%s" % path)
		return false
	if _shot != null:
		view_3d.remove_child(_shot)
		_shot.queue_free()
	# film_finish 的参数回到开机时的值。放在新镜头进场景树之前：镜头的 _ready 可能已经写了自己的参数，不能被清掉
	reset_film()
	_shot = scene.instantiate() as Node3D
	_shot_name = shot_name
	_apply_overrides("node.", _set_node_override)
	_apply_overrides("mat.", _set_material_override)
	_load_flat_layer()
	view_3d.add_child(_shot)
	_configure_pipeline()
	_configure_view()
	_apply_overrides("view.", func(key: String, value: Variant) -> void: _set_checked(view_3d, key, value))
	_configure_film()
	_apply_overrides("film.", func(key: String, value: Variant) -> void:
		film.set_shader_parameter(key, value))
	var cameras := _shot.find_children("*", "Camera3D", true, false)
	if not cameras.is_empty():
		(cameras[0] as Camera3D).make_current()
	var lab_shot := _shot as LabShot
	var golden := lab_shot.golden_frame if lab_shot != null else ""
	_show_golden_frame(_frame_names.find(golden.get_basename()))
	return true


## 换上本镜头的平面层（LabShot.flat_layer）。放在镜头进场景树之前：时钟的第一次 time_changed 在它的 _ready 里发，平面层要已经接好
func _load_flat_layer() -> void:
	for old in flat.get_children():
		flat.remove_child(old)
		old.queue_free()
	var lab_shot := _shot as LabShot
	if lab_shot == null or lab_shot.flat_layer == null:
		return
	var layer := lab_shot.flat_layer.instantiate() as VtFlatLayer
	if layer == null:
		push_error("平面层的根节点不是 VtFlatLayer：%s" % lab_shot.flat_layer.resource_path)
		return
	_apply_overrides("flat.", func(key: String, value: Variant) -> void: _set_checked(layer, key, value))
	flat.add_child(layer)
	if lab_shot.flat_clock.is_empty():
		return
	var clock := lab_shot.get_node_or_null(lab_shot.flat_clock)
	if clock == null:
		push_error("镜头里找不到平面层的时钟：%s" % lab_shot.flat_clock)
		return
	layer.follow(clock)


## 先应用命令行的环境覆盖，再按环境的色调映射器决定调色管线（舞台的 graded）：
## LINEAR（共用环境的默认）时 3D 视口输出线性 HDR，由 film_finish 调色；否则 3D 视口自己做色调映射。
func _configure_pipeline() -> void:
	var world_environment := _find_world_environment()
	var environment: Environment = world_environment.environment if world_environment != null else null
	if environment != null and _has_overrides("env."):
		environment = environment.duplicate() as Environment
		world_environment.environment = environment
		_apply_overrides("env.", func(key: String, value: Variant) -> void: _set_checked(environment, key, value))
	graded = VtStage.is_graded(environment)


## 先恢复上一个镜头改过的 View3D 属性，再应用本镜头的 viewport_overrides
func _configure_view() -> void:
	for property: String in _view_defaults:
		view_3d.set(property, _view_defaults[property])
	_view_defaults.clear()
	var lab_shot := _shot as LabShot
	if lab_shot == null:
		return
	for property: String in lab_shot.viewport_overrides:
		if not property in view_3d:
			push_error("视口覆盖：Viewport 没有属性 %s" % property)
			continue
		_view_defaults[property] = view_3d.get(property)
		view_3d.set(property, lab_shot.viewport_overrides[property])


## 应用本镜头的 film_overrides
func _configure_film() -> void:
	var lab_shot := _shot as LabShot
	if lab_shot == null:
		return
	for parameter: String in lab_shot.film_overrides:
		film.set_shader_parameter(parameter, lab_shot.film_overrides[parameter])


func _find_world_environment() -> WorldEnvironment:
	var found := _shot.find_children("*", "WorldEnvironment", true, false)
	return found[0] as WorldEnvironment if not found.is_empty() else null


func _has_overrides(prefix: String) -> bool:
	for key: String in _args:
		if key.begins_with(prefix):
			return true
	return false


## 把以 prefix 开头的命令行参数逐个交给 apply(去掉前缀的键, 解析后的值)。
## 值以 res:// 开头时按资源路径加载（用来换材质、网格）
func _apply_overrides(prefix: String, apply: Callable) -> void:
	for key: String in _args:
		if key.begins_with(prefix):
			var text: String = _args[key]
			var value: Variant = load(text) if text.begins_with("res://") else str_to_var(text)
			apply.call(key.trim_prefix(prefix), text if value == null else value)


func _set_checked(target: Object, property: String, value: Variant) -> void:
	if not property in target:
		push_error("覆盖：%s 没有属性 %s" % [target, property])
		return
	target.set(property, value)


## 键：<节点路径>:<属性>，节点路径相对镜头根节点，"." 表示根节点。
## 属性可以是带冒号的子路径，按 set_indexed 设置，如 surface_material_override/0:shader_parameter/focus_tilt
func _set_node_override(key: String, value: Variant) -> void:
	var node_path := key.get_slice(":", 0)
	var node := _shot.get_node_or_null(NodePath(node_path))
	if node == null:
		push_error("覆盖：镜头里找不到节点 %s" % node_path)
		return
	var property := key.substr(node_path.length() + 1)
	if property.contains(":"):
		node.set_indexed(NodePath(property), value)
	else:
		_set_checked(node, property, value)


## 键：<材质名>.<着色器参数>。材质名带 "/" 时按 res:// 下的相对路径找（如 lab/experiments/xxx），否则按 MATERIALS_DIRS 的顺序找
func _set_material_override(key: String, value: Variant) -> void:
	var parameter := key.get_slice(".", key.get_slice_count(".") - 1)
	var material_name := key.trim_suffix("." + parameter)
	var path := _material_path(material_name)
	var material: ShaderMaterial = null
	if not path.is_empty():
		material = load(path) as ShaderMaterial
	if material == null:
		push_error("覆盖：找不到着色器材质 %s" % material_name)
		return
	material.set_shader_parameter(parameter, value)


## 材质名 → 配方文件的路径，找不到返回空串。先看文件在不在再加载，不存在的目录不会报引擎错误
func _material_path(material_name: String) -> String:
	if material_name.contains("/"):
		var direct := "res://" + material_name + ".tres"
		return direct if ResourceLoader.exists(direct) else ""
	for directory in MATERIALS_DIRS:
		var path := directory + material_name + ".tres"
		if ResourceLoader.exists(path):
			return path
	return ""


func _step_golden_frame(step: int) -> void:
	if _frame_names.is_empty():
		return
	_show_golden_frame(posmod(_frame_index + step, _frame_names.size()))


func _show_golden_frame(index: int) -> void:
	_frame_index = index
	_compare.texture = null
	if index >= 0:
		var path := ProjectSettings.globalize_path(FRAMES_DIR + _frame_names[index] + ".png")
		var image := Image.load_from_file(path)
		if image == null:
			push_error("金帧读取失败：%s" % path)
		else:
			_compare.texture = ImageTexture.create_from_image(image)
	_refresh_compare_visibility()


func _set_compare_mode(mode: CompareMode) -> void:
	_compare_mode = mode
	(_compare.material as ShaderMaterial).set_shader_parameter("mode", int(mode))
	_refresh_compare_visibility()


func _refresh_compare_visibility() -> void:
	_compare.visible = _compare_mode != CompareMode.OFF and _compare.texture != null


## 舞台在根窗口里实际显示的矩形（等比居中）
func _stage_rect() -> Rect2:
	var area := display.get_rect()
	var stage_size := Vector2(canvas.size)
	var scale_factor := minf(area.size.x / stage_size.x, area.size.y / stage_size.y)
	var shown := stage_size * scale_factor
	return Rect2(area.position + (area.size - shown) * 0.5, shown)


func _update_hud() -> void:
	var frame := _frame_names[_frame_index] if _frame_index >= 0 else "无"
	_hud.text = "镜头 %s ｜ 对照 %s ｜ 金帧 %s　　数字键切镜头 · C 对照 · [ ] 金帧" % [
		_shot_name, COMPARE_MODE_NAMES[_compare_mode], frame]


func _capture(path: String, frames: int) -> void:
	for i in frames:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := grab()
	var error := image.save_png(path)
	if error == OK:
		print("截图已保存：", path)
	else:
		push_error("截图保存失败（%s）：%s" % [error_string(error), path])
	get_tree().quit(0 if error == OK else 1)


## --orbit=<度每秒>：让镜头相机绕注视点匀速转，用来看 TAA 拖影这类运动中才出现的问题
func _orbit_camera(delta: float) -> void:
	var speed := (_args.get("orbit", "0") as String).to_float()
	if speed == 0.0 or _shot == null:
		return
	for node in _shot.find_children("*", "Camera3D", true, false):
		var mount := node as OrbitMount
		if mount != null:
			mount.azimuth_deg += speed * delta
			mount.apply()


func _benchmark(frames: int) -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	for i in BENCHMARK_WARMUP_FRAMES:
		await get_tree().process_frame
	var start := Time.get_ticks_usec()
	for i in frames:
		await get_tree().process_frame
	var seconds := (Time.get_ticks_usec() - start) / USEC_PER_SEC
	print("帧率：%.1f fps（%d 帧，%.2f 秒）" % [frames / seconds, frames, seconds])
	get_tree().quit(0)
