class_name VtStrokeMark
extends Control
## 一笔画出来的图形：一条折线，只画 tail 到 head 这一段（0–1，按长度算）。路径从外面给，库里不放具体图形。节点位置是路径的原点。

## 路径（px）
var path: PackedVector2Array = PackedVector2Array():
	set(value):
		path = value
		_rebuild_lengths()
		queue_redraw()
@export var width: float = 4.0:
	set(value):
		width = value
		queue_redraw()
@export var color: Color = VtTokens.COLOR_INK_DEEP:
	set(value):
		color = value
		queue_redraw()
## 线头的位置（0–1）
@export_range(0.0, 1.0) var head: float = 1.0:
	set(value):
		head = value
		queue_redraw()
## 线尾的位置（0–1）
@export_range(0.0, 1.0) var tail: float = 0.0:
	set(value):
		tail = value
		queue_redraw()
## 可选的缺口：tail 到 head 之间 gap_from 到 gap_to 这一段不画（0–1，按长度算）。gap_to 不大于 gap_from 时没有缺口（默认）
@export_range(0.0, 1.0) var gap_from: float = 0.0:
	set(value):
		gap_from = value
		queue_redraw()
@export_range(0.0, 1.0) var gap_to: float = 0.0:
	set(value):
		gap_to = value
		queue_redraw()
## 可选的波：每个点沿 y 偏 wave_amplitude × sin(2π (x − wave_shift) / wave_length)（px）。wave_shift 随时间走就是波在往右走。振幅 0 时不变（默认）
@export var wave_amplitude: float = 0.0:
	set(value):
		wave_amplitude = value
		queue_redraw()
@export var wave_length: float = 100.0:
	set(value):
		wave_length = value
		queue_redraw()
@export var wave_shift: float = 0.0:
	set(value):
		wave_shift = value
		queue_redraw()

## 有波的时候，沿路径每隔多少 px 取一个点
const WAVE_STEP := 2.0

var _lengths: PackedFloat32Array = PackedFloat32Array()


func _draw() -> void:
	var total := _lengths[-1] if not _lengths.is_empty() else 0.0
	if total <= 0.0 or head <= tail:
		return
	if gap_to > gap_from and gap_to > tail and gap_from < head:
		_draw_span(tail * total, maxf(gap_from, tail) * total)
		_draw_span(minf(gap_to, head) * total, head * total)
	else:
		_draw_span(tail * total, head * total)


## 画沿路径 from 到 to（px）这一段
func _draw_span(from: float, to: float) -> void:
	if to <= from:
		return
	var shown := PackedVector2Array()
	if wave_amplitude != 0.0:
		var steps := maxi(ceili((to - from) / WAVE_STEP), 1)
		for i in steps + 1:
			shown.append(_waved(_point_at(lerpf(from, to, float(i) / steps))))
	else:
		shown.append(_point_at(from))
		for i in range(1, path.size() - 1):
			if _lengths[i] > from and _lengths[i] < to:
				shown.append(path[i])
		shown.append(_point_at(to))
	draw_polyline(shown, color, width, true)


func _waved(point: Vector2) -> Vector2:
	return point + Vector2(0.0, wave_amplitude * sin(TAU * (point.x - wave_shift) / wave_length))


func _rebuild_lengths() -> void:
	_lengths.resize(path.size())
	var walked := 0.0
	for i in path.size():
		if i > 0:
			walked += path[i - 1].distance_to(path[i])
		_lengths[i] = walked


func _point_at(along: float) -> Vector2:
	for i in range(1, path.size()):
		if along <= _lengths[i]:
			var span := _lengths[i] - _lengths[i - 1]
			return path[i - 1].lerp(path[i], (along - _lengths[i - 1]) / span if span > 0.0 else 0.0)
	return path[path.size() - 1]
