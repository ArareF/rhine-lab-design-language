extends Node
## 平面层、动效原语的探针（docs/lab-notes/R0-foundation.md）。
## 运行：godot --path <项目> res://lab/tests/flat_probe.tscn -- --out=<绝对目录>
## 1. 同一份编排切两套节奏，打印时间表和曲线形状的对比
## 2. 没接时钟时平面层自己走：真实时间走到结尾，属性到位
## 3. 没进验证镜头的元件（竖轨、黄绿块、黑条扫过、线条伸长、淡入）摆到 1:38 的金帧上，存一张图（有 --out 时）

const LAYER_SCENE := preload("res://lab/flat/array_motion_layer.tscn")
const GOLDEN_FRAME := "res://reference/frames/pv_0138.png"
## 1:38 里指示块中心的 y
const INDICATOR_Y := 306.5
## 演示黑条的位置、尺寸
const BAR_POSITION := Vector2(73.0, 1000.0)
const BAR_LENGTH := 400.0
const BAR_THICKNESS := 24.0
const BAR_LAG := 0.1
const DEMO_DURATION := 0.4
## 曲线形状对比的采样数
const SHAPE_SAMPLES := 11
const SHAPE_TOLERANCE := 0.001
## 自己走的验收：比交互节奏时长多等一点
const SELF_RUN_MARGIN_SEC := 0.3
const SETTLE_FRAMES := 4


func _ready() -> void:
	_report_tempos()
	_check_curve_shape()
	await _check_self_run()
	await _capture_components()
	get_tree().quit(0)


func _report_tempos() -> void:
	var layer: VtFlatLayer = LAYER_SCENE.instantiate()
	add_child(layer)
	var motion := layer.choreography
	var start := motion.start_time()
	for tempo: VtChoreography.Tempo in [VtChoreography.Tempo.ORIGINAL, VtChoreography.Tempo.INTERACTIVE]:
		motion.set_tempo(tempo)
		print("节奏 %d：从 %.3f 到 %.3f，共 %.3f 秒" % [tempo, start, motion.end_time(), motion.end_time() - start])
		for channel: VtChoreography.Channel in motion._channels.values():
			for track in channel.tracks:
				if track.ambient:
					continue
				print("  %-28s %-12s 开始 %.3f 时长 %.3f" % [channel.target.get_class() + "/" + channel.target.name, channel.property, track.scheduled_start, track.scheduled_duration])
	layer.queue_free()


## 同一条曲线在两套节奏下按各自的时长归一化，取值应该一样
func _check_curve_shape() -> void:
	var worst := 0.0
	for kind: VtChoreography.Ease in VtChoreography.Ease.values():
		var track := VtChoreography.Track.new()
		track.from = 0.0
		track.to = 1.0
		track.ease_kind = kind
		for i in SHAPE_SAMPLES:
			var u := float(i) / (SHAPE_SAMPLES - 1)
			track.scheduled_start = 0.0
			track.scheduled_duration = 1.0
			var original: float = track.value_at(u)
			track.scheduled_duration = VtTokens.INTERACTIVE_DURATION_SCALE
			var interactive: float = track.value_at(u * VtTokens.INTERACTIVE_DURATION_SCALE)
			worst = maxf(worst, absf(original - interactive))
	print("曲线形状：两套节奏归一化以后最大差 %.5f（容差 %.3f）" % [worst, SHAPE_TOLERANCE])


func _check_self_run() -> void:
	var layer: VtFlatLayer = LAYER_SCENE.instantiate()
	layer.tempo = VtChoreography.Tempo.INTERACTIVE
	add_child(layer)
	var motion := layer.choreography
	var duration := motion.end_time() - motion.start_time()
	await get_tree().create_timer(duration + SELF_RUN_MARGIN_SEC).timeout
	var console: VtFlatText = null
	for child in layer.get_children():
		var text := child as VtFlatText
		if text != null and text.style != VtTokens.STYLE_CAPTION:
			console = text
	print("自己走：%.2f 秒后 time=%.3f，结尾 %.3f，控制台字不透明度 %.2f" % [duration + SELF_RUN_MARGIN_SEC, layer._time, motion.end_time(), console.modulate.a])
	layer.queue_free()


## 没进验证镜头的元件摆到金帧上，配一份小编排走到中途
func _capture_components() -> void:
	var out_dir := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out_dir = arg.trim_prefix("--out=")
	if out_dir.is_empty():
		return
	var viewport := SubViewport.new()
	viewport.size = Vector2i(VtTokens.STAGE_SIZE)
	viewport.disable_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(viewport)

	var backdrop := TextureRect.new()
	var image := Image.load_from_file(ProjectSettings.globalize_path(GOLDEN_FRAME))
	if image != null:
		backdrop.texture = ImageTexture.create_from_image(image)
	viewport.add_child(backdrop)

	var rail := VtSideRail.new()
	rail.position = Vector2(PvLayout.RAIL_X, 0.0)
	rail.indicator_y = INDICATOR_Y
	viewport.add_child(rail)

	var bar := VtLeadLine.new()
	bar.position = BAR_POSITION
	bar.length = BAR_LENGTH
	bar.thickness = BAR_THICKNESS
	bar.color = VtTokens.COLOR_INK_DEEP
	viewport.add_child(bar)

	var line := VtLeadLine.new()
	line.position = BAR_POSITION + Vector2(0.0, BAR_THICKNESS * 2.0)
	line.length = BAR_LENGTH
	viewport.add_child(line)

	var motion := VtChoreography.new()
	motion.sweep(bar, 0.0, DEMO_DURATION, BAR_LAG)
	motion.grow_line(line, 0.0, DEMO_DURATION)
	motion.fade(line, 0.0, DEMO_DURATION, 0.0, 1.0)
	motion.set_tempo(VtChoreography.Tempo.ORIGINAL)
	motion.apply(DEMO_DURATION * 0.75)

	for i in SETTLE_FRAMES:
		await RenderingServer.frame_post_draw
	var error := viewport.get_texture().get_image().save_png(out_dir + "/components_0138.png")
	if error != OK:
		push_error("存图失败（%s）：%s" % [error_string(error), out_dir])
	else:
		print("元件图已保存：", out_dir)
