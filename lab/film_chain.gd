class_name FilmChain
extends Node
## 全片串联（docs/lab-notes/R7-chain.md）：一份播放表，一个全片时钟。时间都是原片的秒数。
## 每幕一张自己的 3D 视口（own_world_3d），开播前全部加载、全部预热（着色器首帧编译也在这里过完），换幕只是换 Film 的贴图和后期参数，不增删节点。
## 没轮到的幕：3D 视口和它里面的所有小视口都关掉，平面层藏起来，时钟不走，不花 GPU。
## 两种走法：实时播（默认）、逐帧存图（sequence_dir）；都按 from_time–to_time，走廊跳过。

## 播放表：[镜头, 起, 止]。走廊 46.36–53.48 不做，直接跳过；SCIEN 到 202.84，叠化时它还在画
## 前三幕用正式烘焙的图集（*_final，docs/lab-notes/R8-final-bake.md）；切回快速版把这三个名字去掉 _final
const SEGMENTS: Array = [
	["opening_act_final", 0.0, 23.84],
	["array_motion_flat_final", 23.84, 28.2],
	["archive_act_final", 28.2, 46.36],
	["index_founder_act", 53.48, 88.4],
	["department_act", 88.4, 202.84],
	["infinity_act", 202.84, 239.52],
	["dark_act", 239.52, 308.6],
]
const FILM_END := 308.6
const SHOTS_DIR := "res://lab/shots/"
const FRAMES_PER_SEC := 25.0
const USEC_PER_SEC := 1000000.0
const USEC_PER_MSEC := 1000.0

## 跨镜头叠化：SCIEN 还在走，无限环的舞台盖上来。[秒, 无限环的不透明度]，量的原片字标对比度（笔记「叠化」）。字幕不跟着淡，所以无限环的平面层在盖板上面
const FADE_OUTGOING := "department_act"
const FADE_INCOMING := "infinity_act"
const FADE_KEYS: Array = [[200.96, 0.0], [202.4, 0.95], [202.6, 1.0]]

## 预热：每隔这么多秒（原片时间）摆一下，每次画几帧。让每幕用到的材质都上一次屏
const PREHEAT_STEP_SEC := 1.0
const PREHEAT_FRAMES := 2
## 接缝前后这么多秒算「换幕」
const SEAM_WINDOW_BEFORE_SEC := 0.1
const SEAM_WINDOW_AFTER_SEC := 0.5
const LOG_WORST_COUNT := 10
const PREPARING_TEXT := "全片加载、预热中，约 20 秒"
const JPG_QUALITY := 0.95


## 播放表里的一段，加载好的镜头
class Act:
	var shot_name: String
	var from_time: float
	var to_time: float
	## 这段开始时，从片头算起已经播了多久（走廊不算）
	var played_from: float
	var shot: LabShot
	var host: SubViewport
	var layer: Control
	var clock: Node
	var graded: bool
	var viewports: Array[SubViewport] = []
	var viewport_modes: Array[int] = []
	## 刚加载时小视口是它们自己的模式，算醒着
	var awake: bool = true

	func played_to() -> float:
		return played_from + to_time - from_time


## 从哪一秒播到哪一秒
var from_time: float = 0.0
var to_time: float = FILM_END
## 非空时逐帧存图（f<原片帧号，5 位>.jpg），否则实时播
var sequence_dir: String = ""
## 逐帧存图时每帧摆好以后等几帧。1 就是实时的情况（摆好马上画这一帧），用来抓晚一帧的问题
var sequence_settle: int = 3
## 关垂直同步量帧耗时
var measure: bool = false
## 非空时把每帧的时间写成 CSV：已播秒,原片秒,帧耗时毫秒,摆画面毫秒
var log_path: String = ""

var _view_3d: SubViewport
var _stage: SubViewport
var _film: TextureRect
var _flat: Control
var _display: TextureRect
var _hud: Label
var _acts: Array[Act] = []
var _active: Act = null
var _film_defaults: Dictionary = {}
var _incoming: Act = null
## 叠化用：无限环自己的一张舞台，盖在 Stage 的平面层上面
var _fade_stage: SubViewport = null
var _fade_film: TextureRect = null
var _fade_rect: TextureRect = null
## 盖板上面的平面层
var _flat_top: Control = null
var _play_start_usec: int = 0
var _played_start: float = 0.0
var _played_end: float = 0.0
var _segment_index: int = 0
var _last_frame_usec: int = 0
var _log_played: PackedFloat32Array = []
var _log_time: PackedFloat32Array = []
var _log_frame: PackedFloat32Array = []
var _log_seek: PackedFloat32Array = []


func _ready() -> void:
	set_process(false)


## lab.gd 调：舞台的几个节点传进来，加载、预热，然后开始
func run(view_3d: SubViewport, stage: SubViewport, film: TextureRect, flat: Control, display: TextureRect, hud: Label) -> void:
	_view_3d = view_3d
	_stage = stage
	_film = film
	_flat = flat
	_display = display
	_hud = hud
	# 预热时各幕的画面一闪而过，不给人看
	_display.visible = false
	_hud.text = PREPARING_TEXT
	_film_defaults = VtStage.film_parameters(_film.material as ShaderMaterial)
	_view_3d.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var load_start := Time.get_ticks_usec()
	_build_flat_top()
	_build_playlist()
	_build_fade()
	var loaded_usec := Time.get_ticks_usec()
	await _preheat()
	print("全片：加载 %.1f 秒，预热 %.1f 秒，%d 幕" % [(loaded_usec - load_start) / USEC_PER_SEC, (Time.get_ticks_usec() - loaded_usec) / USEC_PER_SEC, _acts.size()])
	_hud.hide()
	_display.visible = true
	if not sequence_dir.is_empty():
		await _capture_sequence()
		return
	_start_playing()


func _process(_delta: float) -> void:
	var now := Time.get_ticks_usec()
	var played := _played_start + (now - _play_start_usec) / USEC_PER_SEC
	if played >= _played_end:
		_finish_playing()
		return
	var time := _time_of(played)
	_show_time(time)
	var after_seek := Time.get_ticks_usec()
	_log_played.append(played)
	_log_time.append(time)
	_log_frame.append((now - _last_frame_usec) / USEC_PER_MSEC)
	_log_seek.append((after_seek - now) / USEC_PER_MSEC)
	_last_frame_usec = now


# ---- 加载 ----

func _build_playlist() -> void:
	var played := 0.0
	for row: Array in SEGMENTS:
		var act := Act.new()
		act.shot_name = row[0]
		act.from_time = row[1]
		act.to_time = row[2]
		act.played_from = played
		played += act.to_time - act.from_time
		# 只加载这次要播到的幕（测接缝、分段渲染时快）
		if act.to_time > from_time and act.from_time < to_time:
			_acts.append(act)
	for act in _acts:
		_load_act(act)


func _load_act(act: Act) -> void:
	var scene := load(SHOTS_DIR + act.shot_name + ".tscn") as PackedScene
	act.shot = scene.instantiate() as LabShot
	act.clock = act.shot.get_node(act.shot.flat_clock)
	act.host = SubViewport.new()
	act.host.own_world_3d = true
	act.host.msaa_3d = _view_3d.msaa_3d
	act.host.size = _view_3d.size
	act.host.render_target_update_mode = SubViewport.UPDATE_DISABLED
	# 放在 Stage 底下：子视口先画，Film 读到的一定是这一帧的 3D。同级的视口按进树先后画，放外面会晚一帧
	_stage.add_child(act.host)
	if act.shot.flat_layer != null:
		var layer := act.shot.flat_layer.instantiate() as VtFlatLayer
		layer.visible = false
		(_flat_top if act.shot_name == FADE_INCOMING else _flat).add_child(layer)
		layer.follow(act.clock)
		act.layer = layer
	act.host.add_child(act.shot)
	# 时钟不自己走，全片时钟 seek 它
	act.clock.set_process(false)
	var cameras := act.shot.find_children("*", "Camera3D", true, false)
	if not cameras.is_empty():
		(cameras[0] as Camera3D).make_current()
	var environments := act.shot.find_children("*", "WorldEnvironment", true, false)
	act.graded = not environments.is_empty() and VtStage.is_graded((environments[0] as WorldEnvironment).environment)
	act.host.use_hdr_2d = act.graded
	for property: String in act.shot.viewport_overrides:
		act.host.set(property, act.shot.viewport_overrides[property])
	_collect_viewports(act)
	_sleep(act)


## 这一幕里面所有的小视口（3D 里的印刷、底板，平面层里的）
func _collect_viewports(act: Act) -> void:
	var found := act.host.find_children("*", "SubViewport", true, false)
	if act.layer != null:
		found.append_array(act.layer.find_children("*", "SubViewport", true, false))
	for node in found:
		var viewport := node as SubViewport
		act.viewports.append(viewport)
		act.viewport_modes.append(viewport.render_target_update_mode)


## 关之前记下小视口当时的模式（印刷板的 live 是在跑的时候改的）。关两次第二次记到的全是关，所以要看 awake
func _sleep(act: Act) -> void:
	if not act.awake:
		return
	act.awake = false
	act.host.render_target_update_mode = SubViewport.UPDATE_DISABLED
	for i in act.viewports.size():
		act.viewport_modes[i] = act.viewports[i].render_target_update_mode
		act.viewports[i].render_target_update_mode = SubViewport.UPDATE_DISABLED


func _wake(act: Act) -> void:
	if act.awake:
		return
	act.awake = true
	act.host.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	for i in act.viewports.size():
		act.viewports[i].render_target_update_mode = act.viewport_modes[i] as SubViewport.UpdateMode


## 叠化的舞台：一张只有 Film 的小舞台，贴到 Stage 上用 modulate 淡入（film_finish 自己不管不透明度）。
## 要在各幕的视口之后建：同级的视口按进树先后画，先建的话读到的是上一帧的无限环
func _build_fade() -> void:
	_fade_stage = SubViewport.new()
	_fade_stage.disable_3d = true
	_fade_stage.size = _stage.size
	_fade_stage.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_stage.add_child(_fade_stage)
	_fade_film = TextureRect.new()
	_fade_film.material = _film.material.duplicate()
	_fade_film.size = Vector2(_stage.size)
	_fade_film.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_fade_stage.add_child(_fade_film)
	_fade_rect = TextureRect.new()
	_fade_rect.texture = _fade_stage.get_texture()
	_fade_rect.size = Vector2(_stage.size)
	_fade_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade_rect.visible = false
	_stage.add_child(_fade_rect)
	_stage.move_child(_fade_rect, _flat.get_index() + 1)


## 叠化盖板上面的平面层：Flat 后面、Compare 前面。比各幕的视口先建，层放得进去
func _build_flat_top() -> void:
	_flat_top = Control.new()
	_flat_top.size = Vector2(_stage.size)
	_flat_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.add_child(_flat_top)
	_stage.move_child(_flat_top, _flat.get_index() + 1)


func _find_act(shot_name: String) -> Act:
	for act in _acts:
		if act.shot_name == shot_name:
			return act
	return null


## 把每幕摆到一串时刻上画一遍：着色器、管线、视口的显存都在这里过完。结束时没有幕醒着
func _preheat() -> void:
	for act in _acts:
		_activate(act)
		var time := act.from_time
		while time < act.to_time:
			act.clock.call(&"seek", time)
			for wait in PREHEAT_FRAMES:
				await RenderingServer.frame_post_draw
			time += PREHEAT_STEP_SEC
		# 摆回开头再关：不然换幕那一帧要从片尾跳回来，序列帧全部重新解码（dark_act 第一次 seek 78 ms 就是这个）
		act.clock.call(&"seek", maxf(act.from_time, from_time))
		await RenderingServer.frame_post_draw
	if _fade_possible():
		_activate(_find_act(FADE_OUTGOING))
		_begin_fade(_find_act(FADE_INCOMING))
		_fade_rect.modulate.a = 0.5
		for wait in PREHEAT_FRAMES:
			await RenderingServer.frame_post_draw
		_sleep(_incoming)
		if _incoming.layer != null:
			_incoming.layer.visible = false
		_end_fade()
	if _active != null:
		_sleep(_active)
		if _active.layer != null:
			_active.layer.visible = false
		_active = null


# ---- 换幕 ----

## 这一刻该显示什么。换幕、叠化的开始结束都在同一帧里做完，再 seek，下一次画就是对的
func _show_time(time: float) -> void:
	var act := _act_at(time)
	if act != _active:
		_activate(act)
	_update_fade(time)
	act.clock.call(&"seek", time)
	if _incoming != null:
		_incoming.clock.call(&"seek", time)


func _act_at(time: float) -> Act:
	var act := _acts[_segment_index]
	while time >= act.to_time and _segment_index < _acts.size() - 1:
		_segment_index += 1
		act = _acts[_segment_index]
	return act


func _activate(act: Act) -> void:
	# 叠化盖着的那一幕直接转正，它的视口已经开着
	var was_incoming := act == _incoming
	if was_incoming:
		_end_fade()
	if _active != null:
		_sleep(_active)
		if _active.layer != null:
			_active.layer.visible = false
	_active = act
	_wake(act)
	if act.layer != null:
		act.layer.visible = true
	_film.texture = act.host.get_texture()
	_configure_film(_film.material as ShaderMaterial, act)
	RenderingServer.sub_surface_scattering_set_scale(act.shot.sss_scale, act.shot.sss_depth_scale)


## film_finish 全部参数回到开机时的值，再应用这一幕的。各幕 seek 时写的（模糊、故障）只有这样才不会漏到下一幕
func _configure_film(film: ShaderMaterial, act: Act) -> void:
	for parameter: StringName in _film_defaults:
		film.set_shader_parameter(parameter, _film_defaults[parameter])
	film.set_shader_parameter(&"hdr_grade", act.graded)
	for parameter: String in act.shot.film_overrides:
		film.set_shader_parameter(parameter, act.shot.film_overrides[parameter])


# ---- 叠化 ----

func _fade_possible() -> bool:
	return _find_act(FADE_INCOMING) != null and _find_act(FADE_OUTGOING) != null


func _update_fade(time: float) -> void:
	if not _fade_possible():
		return
	var from: float = FADE_KEYS[0][0]
	var to: float = FADE_KEYS[FADE_KEYS.size() - 1][0]
	if time < from or time >= to:
		return
	if _incoming == null:
		_begin_fade(_find_act(FADE_INCOMING))
	_fade_rect.modulate.a = _fade_amount(time)


func _begin_fade(act: Act) -> void:
	_incoming = act
	_wake(act)
	_fade_film.texture = act.host.get_texture()
	_configure_film(_fade_film.material as ShaderMaterial, act)
	_fade_stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_fade_rect.visible = true
	if act.layer != null:
		act.layer.visible = true


func _end_fade() -> void:
	_incoming = null
	_fade_rect.visible = false
	_fade_stage.render_target_update_mode = SubViewport.UPDATE_DISABLED


func _fade_amount(time: float) -> float:
	for i in range(1, FADE_KEYS.size()):
		var a: Array = FADE_KEYS[i - 1]
		var b: Array = FADE_KEYS[i]
		if time < b[0]:
			return lerpf(a[1], b[1], (time - a[0]) / (b[0] - a[0]))
	return 1.0


# ---- 时间 ----

## 已播秒数对应原片哪一秒（走廊跳过）
func _time_of(played: float) -> float:
	var index := _segment_index
	while index < _acts.size() - 1 and played >= _acts[index].played_to():
		index += 1
	return _acts[index].from_time + played - _acts[index].played_from


func _played_of(time: float) -> float:
	for act in _acts:
		if time < act.to_time:
			return act.played_from + maxf(time - act.from_time, 0.0)
	return _acts[_acts.size() - 1].played_to()


# ---- 实时播 ----

func _start_playing() -> void:
	if measure:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	_segment_index = 0
	_played_start = _played_of(from_time)
	_played_end = _played_of(to_time)
	_play_start_usec = Time.get_ticks_usec()
	_last_frame_usec = _play_start_usec
	set_process(true)


func _finish_playing() -> void:
	set_process(false)
	_report()
	get_tree().quit(0)


func _report() -> void:
	var count := _log_frame.size()
	if count < 2:
		return
	var total := 0.0
	var worst_index := 1
	var order: Array[int] = []
	for i in range(1, count):
		total += _log_frame[i]
		order.append(i)
		if _log_frame[i] > _log_frame[worst_index]:
			worst_index = i
	print("全片实时：%d 帧，%.1f 秒，平均 %.1f fps，最差帧 %.1f ms，在 %.2f s" % [count, total / USEC_PER_MSEC, (count - 1) * USEC_PER_MSEC / total, _log_frame[worst_index], _log_time[worst_index]])
	for act in _acts:
		_report_seam(act.shot_name, act.from_time)
	order.sort_custom(func(a: int, b: int) -> bool: return _log_frame[a] > _log_frame[b])
	var worst_lines: PackedStringArray = []
	for i in mini(LOG_WORST_COUNT, order.size()):
		worst_lines.append("%.2fs %.1fms(摆 %.1f)" % [_log_time[order[i]], _log_frame[order[i]], _log_seek[order[i]]])
	print("最差 %d 帧：%s" % [LOG_WORST_COUNT, ", ".join(worst_lines)])
	if not log_path.is_empty():
		_write_log()


## 换到这一幕前后的最差帧
func _report_seam(shot_name: String, seam: float) -> void:
	var seam_played := _played_of(seam)
	var worst := 0.0
	var worst_time := 0.0
	for i in range(1, _log_frame.size()):
		if _log_played[i] >= seam_played - SEAM_WINDOW_BEFORE_SEC and _log_played[i] <= seam_played + SEAM_WINDOW_AFTER_SEC and _log_frame[i] > worst:
			worst = _log_frame[i]
			worst_time = _log_time[i]
	if worst > 0.0:
		print("换到 %s（%.2f）：最差帧 %.1f ms，在 %.2f s" % [shot_name, seam, worst, worst_time])


func _write_log() -> void:
	var file := FileAccess.open(log_path, FileAccess.WRITE)
	if file == null:
		push_error("帧耗时日志写不了（%s）：%s" % [error_string(FileAccess.get_open_error()), log_path])
		return
	file.store_line("played,time,frame_ms,seek_ms")
	for i in _log_frame.size():
		file.store_line("%.3f,%.3f,%.2f,%.2f" % [_log_played[i], _log_time[i], _log_frame[i], _log_seek[i]])
	file.close()


# ---- 逐帧存图 ----

func _capture_sequence() -> void:
	_segment_index = 0
	var saved := 0
	for act in _acts:
		var first := ceili(maxf(act.from_time, from_time) * FRAMES_PER_SEC - 0.001)
		var last := ceili(minf(act.to_time, to_time) * FRAMES_PER_SEC - 0.001) - 1
		for n in range(first, last + 1):
			_show_time(n / FRAMES_PER_SEC)
			for wait in sequence_settle:
				await RenderingServer.frame_post_draw
			var path := "%s/f%05d.jpg" % [sequence_dir, n]
			var error := _stage.get_texture().get_image().save_jpg(path, JPG_QUALITY)
			if error != OK:
				push_error("截图保存失败（%s）：%s" % [error_string(error), path])
				get_tree().quit(1)
				return
			saved += 1
	print("全片逐帧已保存：", sequence_dir, " 共 ", saved, " 张")
	get_tree().quit(0)
