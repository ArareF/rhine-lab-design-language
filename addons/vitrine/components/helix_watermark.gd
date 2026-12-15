class_name VtHelixWatermark
extends Control
## 底纹：几条双螺旋，沿给定的脊线画两股细线，比底色略亮。phase 走动就是在缓慢漂。图形参数外部传入。

## 用 VtHelixWatermark.helix() 造
var helices: Array[Dictionary] = []:
	set(value):
		helices = value
		queue_redraw()
@export var color: Color = Color(1.0, 1.0, 1.0, 0.2):
	set(value):
		color = value
		queue_redraw()
## 相位（圈数），每条螺旋再乘自己的 drift
@export var phase: float = 0.0:
	set(value):
		phase = value
		queue_redraw()

## 脊线上每隔多少 px 取一个点
const SAMPLE_STEP := 8.0


## spine 脊线折线；amplitude 振幅；wavelength 一圈的长度；width 线宽；drift 相位走的倍数
static func helix(spine: PackedVector2Array, amplitude: float, wavelength: float, width: float, drift: float = 1.0) -> Dictionary:
	return {"spine": spine, "amplitude": amplitude, "wavelength": wavelength, "width": width, "drift": drift}


func _draw() -> void:
	for item: Dictionary in helices:
		for strand: float in [0.0, 0.5]:
			draw_polyline(_strand_points(item, strand), color, item["width"], true)


func _strand_points(item: Dictionary, strand: float) -> PackedVector2Array:
	var spine: PackedVector2Array = item["spine"]
	var amplitude: float = item["amplitude"]
	var wavelength: float = item["wavelength"]
	var drift: float = item["drift"]
	var points := PackedVector2Array()
	var walked := 0.0
	for i in spine.size() - 1:
		var from := spine[i]
		var to := spine[i + 1]
		var span := from.distance_to(to)
		var normal := (to - from).normalized().orthogonal()
		var along := 0.0
		while along < span:
			var wave := sin(TAU * ((walked + along) / wavelength + phase * drift + strand))
			points.append(from.lerp(to, along / span) + normal * wave * amplitude)
			along += SAMPLE_STEP
		walked += span
	return points
