class_name VtChoreography
extends RefCounted
## 动效编排：一份时间表（曲线形状 + 先后关系），配两套节奏（docs/DESIGN.md「动效节奏」）。
## 时间表按原片节奏写。每条轨道把节点的一个属性在一段时间里从一个值带到另一个值。apply(时刻) 算出这一刻的全部属性，
## 只看时间、不存中间状态，所以定格、逐帧、往回跳都准。同一属性上开始过的最后一条轨道说了算；还没有轨道开始时是加轨道那一刻节点上的值。
## 新原语写成新的造轨道方法，都落到 ramp（走曲线）、set_at（硬切）、flicker（逐格）这三种轨道上。
## 交互节奏按「步」重排，而且是整份时间表一起排：一份时间表就是一次触发（点开一张卡、一页入场）。几次触发写成几份，各切各的节奏；
## 一直在走的东西（慢慢漂、传送带）不属于哪一次触发，另放一份、留在原片节奏上。

enum Tempo {
	ORIGINAL, ## 原片节奏：时间表原样
	INTERACTIVE, ## 交互节奏：压缩时长、步骤重叠、去掉停顿，曲线形状不变
}

enum Ease {
	LINEAR,
	IN_QUART, ## 慢起快收，引线退场、文字淡出
	OUT_QUART, ## 快起慢收
	IN_OUT_CUBIC, ## 两头慢
	OUT_CUBIC, ## 快起慢收，比 OUT_QUART 缓
	IN_QUAD, ## 慢起，比 IN_QUART 缓
	OUT_EXPO, ## 指数收敛：开头最快，一路减速，方块落定、镜头慢慢停（时长 D 对应时间常数约 D/6.93）
	IN_CUBIC, ## 越来越快，退场时镜头冲过去
	IN_OUT_SINE, ## 两头慢，比 IN_OUT_CUBIC 缓，竖轨指示块来回走
}

## 时刻落在两帧边界上时算后一帧，防浮点误差：轨道到点、闪烁跳格用
const TIME_EPSILON := 0.0005
const MODULATE_ALPHA := ^"modulate:a"
const LINE_HEAD := ^"head"
const LINE_TAIL := ^"tail"
const TEXT_REVEAL := ^"reveal"


## 一条轨道。table 非空时逐格取值（闪烁），否则 from 到 to 走曲线；时长是 0 时到点直接设成 to
class Track:
	var start: float
	var duration: float
	var from: Variant
	var to: Variant
	var ease_kind: Ease = Ease.LINEAR
	var table: Array = []
	## 环境性的轨道（角标偶尔闪一下）：不算在「有东西在动」里，交互节奏去停顿时不被它挡住
	var ambient: bool = false
	## 这条轨道属于哪一步：这一步在时间表上的开始时刻。一条轨道自己是一步时就是 start；一串关键帧（keys）整串是一步，各段都记第一个关键帧的时刻。
	## 交互节奏下，步的开始时刻按 INTERACTIVE_START_SCALE 压，步里面各段离步头多远、各段多长都按 INTERACTIVE_DURATION_SCALE 压，所以一步里的各段还是首尾相接
	var step_start: float
	var scheduled_start: float
	var scheduled_duration: float

	func value_at(time: float) -> Variant:
		if scheduled_duration <= 0.0:
			return to
		if not table.is_empty():
			var cell := int((time - scheduled_start + VtChoreography.TIME_EPSILON) / scheduled_duration * table.size())
			return table[clampi(cell, 0, table.size() - 1)]
		var progress := clampf((time - scheduled_start) / scheduled_duration, 0.0, 1.0)
		return lerp(from, to, VtChoreography.ease_value(ease_kind, progress))


## 一个节点的一个属性上的全部轨道，按时间表上的开始时刻排。开始过的轨道里排在最后的那条说了算
class Channel:
	var target: Node
	var property: NodePath
	var rest: Variant
	var tracks: Array[Track] = []

	func apply(time: float) -> void:
		var value: Variant = rest
		for track in tracks:
			# 不能遇到没开始的就停：交互节奏下一串关键帧靠后的几段，可能比排在它后面的轨道开始得还晚
			if track.scheduled_start > time + VtChoreography.TIME_EPSILON:
				continue
			value = track.value_at(time)
		if target.get_indexed(property) != value:
			target.set_indexed(property, value)


var _channels: Dictionary = {}


static func ease_value(kind: Ease, u: float) -> float:
	match kind:
		Ease.IN_QUART:
			return u * u * u * u
		Ease.OUT_QUART:
			var v := 1.0 - u
			return 1.0 - v * v * v * v
		Ease.IN_OUT_CUBIC:
			var v := 2.0 * u - 2.0
			return 4.0 * u * u * u if u < 0.5 else 1.0 + v * v * v * 0.5
		Ease.OUT_CUBIC:
			var v := 1.0 - u
			return 1.0 - v * v * v
		Ease.IN_QUAD:
			return u * u
		Ease.OUT_EXPO:
			return (1.0 - pow(2.0, -10.0 * u)) / (1.0 - pow(2.0, -10.0))
		Ease.IN_CUBIC:
			return u * u * u
		Ease.IN_OUT_SINE:
			return 0.5 - 0.5 * cos(PI * u)
	return u


# ---- 原语 ----


## 任意属性走一段曲线
func ramp(target: Node, property: NodePath, start: float, duration: float, from: Variant, to: Variant, ease_kind: Ease = Ease.LINEAR) -> void:
	_add_ramp(target, property, start, duration, from, to, ease_kind, start)


## 到点直接设属性（硬切）。props 的键是属性路径
func set_at(target: Node, start: float, props: Dictionary) -> void:
	for property: Variant in props:
		ramp(target, NodePath(property), start, 0.0, props[property], props[property])


## 逐字输入：reveal 匀速从 0 到 1
func type_on(target: VtFlatText, start: float, chars_per_sec: float = VtTokens.TYPE_CHARS_PER_SEC) -> void:
	ramp(target, TEXT_REVEAL, start, target.text.length() / chars_per_sec, 0.0, 1.0)


## 文字切换：到点旧字没了，新字逐字打出来。also 是同一时刻要跟着硬切的属性，比如新字的位置、字样
func switch_text(target: VtFlatText, start: float, text: String, also: Dictionary = {}, chars_per_sec: float = VtTokens.TYPE_CHARS_PER_SEC) -> void:
	set_at(target, start, {"text": text})
	set_at(target, start, also)
	ramp(target, TEXT_REVEAL, start, text.length() / chars_per_sec, 0.0, 1.0)


## 线条伸长
func grow_line(target: VtLeadLine, start: float, duration: float, ease_kind: Ease = Ease.OUT_QUART) -> void:
	ramp(target, LINE_HEAD, start, duration, 0.0, 1.0, ease_kind)


## 线条从起点一侧缩走
func retract_line(target: VtLeadLine, start: float, duration: float = VtTokens.LINE_RETRACT_SEC, ease_kind: Ease = Ease.IN_QUART) -> void:
	ramp(target, LINE_TAIL, start, duration, 0.0, 1.0, ease_kind)


## 淡入淡出
func fade(target: CanvasItem, start: float, duration: float, from: float, to: float, ease_kind: Ease = Ease.LINEAR) -> void:
	ramp(target, MODULATE_ALPHA, start, duration, from, to, ease_kind)


## 黑条扫过（加粗的 VtLeadLine）：线头先走，线尾晚 tail_delay 跟上。tail_delay 小于 0 时线尾不动，黑条留在原地
func sweep(target: VtLeadLine, start: float, duration: float, tail_delay: float = -1.0, ease_kind: Ease = Ease.IN_OUT_CUBIC) -> void:
	ramp(target, LINE_HEAD, start, duration, 0.0, 1.0, ease_kind)
	if tail_delay >= 0.0:
		ramp(target, LINE_TAIL, start + tail_delay, duration, 0.0, 1.0, ease_kind)


## 线从两端往中间长：线分两段，gap_from、gap_to 是中间缺口的两端（占全长的比例），缺口从整条线收到 middle 就接上了
func converge_line(target: Node, start: float, duration: float, gap_from: NodePath, gap_to: NodePath, line_from: float, line_to: float, middle: float, ease_kind: Ease = Ease.OUT_CUBIC) -> void:
	ramp(target, gap_from, start, duration, line_from, middle, ease_kind)
	ramp(target, gap_to, start, duration, line_to, middle, ease_kind)


## 线的两端一起往 middle 收，收成一个点（解密线收回去，揭示的前奏）
func collapse_line(target: Node, start: float, duration: float, end_from: NodePath, end_to: NodePath, line_from: float, line_to: float, middle: float, ease_kind: Ease = Ease.OUT_CUBIC) -> void:
	ramp(target, end_from, start, duration, line_from, middle, ease_kind)
	ramp(target, end_to, start, duration, line_to, middle, ease_kind)


## 一串关键帧：[[时刻, 值], ...]，相邻两个之间走一段曲线（默认线性）。量出来是一条不规则曲线时用，比如圆环半径。第一个关键帧之前是第一个值。
## 整串算一步（Track.step_start）：交互节奏下从第一个关键帧起整条曲线一起按时长的倍数压，各段首尾相接，值不跳
func keys(target: Node, property: NodePath, keyframes: Array, ease_kind: Ease = Ease.LINEAR) -> void:
	target.set_indexed(property, keyframes[0][1])
	var step_start: float = keyframes[0][0]
	for i in range(1, keyframes.size()):
		var from: Array = keyframes[i - 1]
		var to: Array = keyframes[i]
		_add_ramp(target, property, from[0], to[0] - from[0], from[1], to[1], ease_kind, step_start)


## 落定：节点从 from_scale 倍、转 from_rotation（弧度，相对现在的角度）快速缩回现在的样子，同时淡入。方块散开时用
func settle(target: Node2D, start: float, duration: float, from_scale: float, from_rotation: float, fade_sec: float, from_opacity: float) -> void:
	var rest_rotation := target.rotation
	ramp(target, ^"scale", start, duration, target.scale * from_scale, target.scale, Ease.OUT_EXPO)
	ramp(target, ^"rotation", start, duration, rest_rotation + from_rotation, rest_rotation, Ease.OUT_EXPO)
	ramp(target, MODULATE_ALPHA, start, fade_sec, from_opacity, 1.0)


## 弹出：属性（默认控件的 scale）从 from 倍硬切进来缩回原样，不透明度同时闪（字标一个个弹出来）。opacity 是闪烁落在哪个属性上
func pop_in(target: Node, start: float, duration: float, from: float, size_property: NodePath, opacity_property: NodePath, pattern: Array[float] = VtTokens.FLICKER_POP) -> void:
	var rest: Variant = target.get_indexed(size_property)
	ramp(target, size_property, start, duration, rest * from, rest, Ease.OUT_EXPO)
	flicker(target, start, pattern, opacity_property)


## 闪烁：一个属性（默认整体不透明度）按表逐格跳，每格 frame_sec。
## ambient 表示这是环境性的闪烁，不算在「有东西在动」里
func flicker(target: Node, start: float, pattern: Array[float], property: NodePath = MODULATE_ALPHA, ambient: bool = false, frame_sec: float = VtTokens.FRAME_SEC) -> void:
	var track := Track.new()
	track.start = start
	track.duration = pattern.size() * frame_sec
	track.table = pattern
	track.to = pattern[pattern.size() - 1]
	track.ambient = ambient
	_add(target, property, track, start)


## 连闪两下（灭、亮、灭、亮，VtTokens.FLICKER_BLINK_TWICE，每 BLINK_FLIP_SEC 翻一次）：左栏黑条、标签、小图标偶尔这样闪
func blink(target: Node, start: float, property: NodePath = MODULATE_ALPHA, ambient: bool = false) -> void:
	flicker(target, start, VtTokens.FLICKER_BLINK_TWICE, property, ambient, VtTokens.BLINK_FLIP_SEC)


## 清掉重打：start 那一刻已经打出字的行全部硬切清掉，从 retype_at 起按顺序重打，每行晚 stagger。
## durations 给每行重打的时长（不给按 VtTokens.TYPE_CHARS_PER_SEC 算）。要在这些行别的轨道都加完以后调（按已有的轨道判断哪些行在显示）
func wipe_retype(lines: Array[VtFlatText], start: float, retype_at: float, stagger: float, durations: PackedFloat32Array = PackedFloat32Array()) -> void:
	var order := 0
	for i in lines.size():
		var line := lines[i]
		if not value_at(line, ^"visible", start) or float(value_at(line, TEXT_REVEAL, start)) <= 0.0:
			continue
		var duration := durations[i] if i < durations.size() else line.text.length() / VtTokens.TYPE_CHARS_PER_SEC
		set_at(line, start, {TEXT_REVEAL: 0.0})
		ramp(line, TEXT_REVEAL, retype_at + order * stagger, duration, 0.0, 1.0)
		order += 1


# ---- 节奏和求值 ----


## 按已经加好的轨道，这个属性在 time 那一刻是什么值（不改节点）。没有轨道时是节点现在的值
func value_at(target: Node, property: NodePath, time: float) -> Variant:
	var key := "%d|%s" % [target.get_instance_id(), property]
	if not _channels.has(key):
		return target.get_indexed(property)
	var channel: Channel = _channels[key]
	var value: Variant = channel.rest
	for track in channel.tracks:
		if track.scheduled_start > time + TIME_EPSILON:
			continue
		value = track.value_at(time)
	return value


func set_tempo(tempo: Tempo) -> void:
	if tempo == Tempo.ORIGINAL:
		for track in _all_tracks():
			track.scheduled_start = track.start
			track.scheduled_duration = track.duration
		return
	var warp := _build_warp()
	for track in _all_tracks():
		track.scheduled_start = _warped(warp, track.step_start) + (track.start - track.step_start) * VtTokens.INTERACTIVE_DURATION_SCALE
		track.scheduled_duration = track.duration * VtTokens.INTERACTIVE_DURATION_SCALE


func apply(time: float) -> void:
	for channel: Channel in _channels.values():
		channel.apply(time)


## 第一条轨道开始的时刻（两种节奏相同）
func start_time() -> float:
	var earliest := INF
	for track in _all_tracks():
		earliest = minf(earliest, track.start)
	return earliest if earliest < INF else 0.0


## 当前节奏下最后一条轨道结束的时刻
func end_time() -> float:
	var latest := start_time()
	for track in _all_tracks():
		latest = maxf(latest, track.scheduled_start + track.scheduled_duration)
	return latest


func _add_ramp(target: Node, property: NodePath, start: float, duration: float, from: Variant, to: Variant, ease_kind: Ease, step_start: float) -> void:
	var track := Track.new()
	track.start = start
	track.duration = duration
	track.from = from
	track.to = to
	track.ease_kind = ease_kind
	_add(target, property, track, step_start)


func _add(target: Node, property: NodePath, track: Track, step_start: float) -> void:
	var key := "%d|%s" % [target.get_instance_id(), property]
	if not _channels.has(key):
		var created := Channel.new()
		created.target = target
		created.property = property
		created.rest = target.get_indexed(property)
		_channels[key] = created
	var channel: Channel = _channels[key]
	var at := channel.tracks.size()
	while at > 0 and channel.tracks[at - 1].start > track.start:
		at -= 1
	channel.tracks.insert(at, track)
	track.step_start = step_start
	track.scheduled_start = track.start
	track.scheduled_duration = track.duration


func _all_tracks() -> Array[Track]:
	var all: Array[Track] = []
	for channel: Channel in _channels.values():
		all.append_array(channel.tracks)
	return all


## 交互节奏的时间折线，折点是 (原时刻, 新时刻)，一对一对接着存。有东西在动的时段按 INTERACTIVE_START_SCALE 压，停顿再限到 INTERACTIVE_MAX_HOLD_SEC。
## 时刻一律用 64 位存、原时刻严格递增：存进 Vector2 会变成 32 位，和 64 位的开始时刻比大小时会多出一个重合的折点，插值就除以 0
func _build_warp() -> PackedFloat64Array:
	var warp := PackedFloat64Array()
	var spans: Array[PackedFloat64Array] = []
	for track in _all_tracks():
		if not track.ambient:
			spans.append(PackedFloat64Array([track.start, track.start + track.duration]))
	spans.sort_custom(func(a: PackedFloat64Array, b: PackedFloat64Array) -> bool: return a[0] < b[0])
	var busy_until := start_time()
	var mapped := busy_until
	warp.append(busy_until)
	warp.append(mapped)
	for span in spans:
		if span[0] > busy_until:
			mapped += minf((span[0] - busy_until) * VtTokens.INTERACTIVE_START_SCALE, VtTokens.INTERACTIVE_MAX_HOLD_SEC)
			busy_until = span[0]
			warp.append(busy_until)
			warp.append(mapped)
		if span[1] > busy_until:
			mapped += (span[1] - busy_until) * VtTokens.INTERACTIVE_START_SCALE
			busy_until = span[1]
			warp.append(busy_until)
			warp.append(mapped)
	return warp


func _warped(warp: PackedFloat64Array, time: float) -> float:
	for i in range(2, warp.size(), 2):
		if time <= warp[i]:
			return lerpf(warp[i - 1], warp[i + 1], inverse_lerp(warp[i - 2], warp[i], time))
	var last := warp.size() - 2
	return warp[last + 1] + (time - warp[last]) * VtTokens.INTERACTIVE_START_SCALE
