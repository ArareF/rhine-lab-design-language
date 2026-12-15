class_name VtRingArc
extends Control
## 圆弧：绕节点位置画一段弧，从 tail_angle 到 head_angle（度，屏幕顺时针为正，0 在右边），线头可以带一个圆点。
## 弧长是 0 时只画圆点：head_angle 是点绕圆心的方位，radius 是轨道半径；圆心放一个圆点时 radius 取 0。

@export var radius: float = 100.0:
	set(value):
		radius = value
		queue_redraw()
@export var head_angle: float = 0.0:
	set(value):
		head_angle = value
		queue_redraw()
@export var tail_angle: float = 0.0:
	set(value):
		tail_angle = value
		queue_redraw()
@export var thickness: float = VtTokens.LINE_WIDTH_LEAD:
	set(value):
		thickness = value
		queue_redraw()
@export var color: Color = VtTokens.COLOR_INK_DEEP:
	set(value):
		color = value
		queue_redraw()
## 线头圆点的半径。0 不画
@export var head_radius: float = 0.0:
	set(value):
		head_radius = value
		queue_redraw()

## 弧上每度每 100px 半径几个点，半径大的时候多一些，弧才圆
const POINTS_PER_DEGREE_PER_100PX := 0.25
const MIN_POINTS := 8
## 画不出来的太短的弧（度）
const MIN_SWEEP := 0.05


func _draw() -> void:
	var sweep := head_angle - tail_angle
	if absf(sweep) > MIN_SWEEP and radius > 0.0 and thickness > 0.0:
		var points := maxi(MIN_POINTS, ceili(absf(sweep) * radius * POINTS_PER_DEGREE_PER_100PX / 100.0))
		draw_arc(Vector2.ZERO, radius, deg_to_rad(tail_angle), deg_to_rad(head_angle), points, color, thickness, true)
	if head_radius > 0.0:
		draw_circle(Vector2.from_angle(deg_to_rad(head_angle)) * radius, head_radius, color, true, -1.0, true)
