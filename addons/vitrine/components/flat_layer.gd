class_name VtFlatLayer
extends Control
## 平面层的根：子类在 _compose 里摆元件，在 _choreograph 里写编排。文案、时间表都在子类，库里不写。
## 时间有两种走法：外面调 seek（follow 接到一个时钟就是这样，复刻镜头跟着 3D 的时间线，定格、逐帧都准）；没接时钟就自己走（交互用）。
## 任意时刻的画面只由时间决定，所以可以往回跳、定格。

## 节奏：默认交互节奏，复刻镜头用原片节奏
@export var tempo: VtChoreography.Tempo = VtChoreography.Tempo.INTERACTIVE:
	set(value):
		tempo = value
		if is_node_ready():
			choreography.set_tempo(tempo)
			seek(_time)
## 自己走的时候播完从头再来
@export var loop: bool = false

var choreography := VtChoreography.new()
var _time: float = 0.0


func _ready() -> void:
	size = VtTokens.STAGE_SIZE
	_compose()
	_choreograph(choreography)
	choreography.set_tempo(tempo)
	seek(choreography.start_time())


func _process(delta: float) -> void:
	var next_time := _time + delta
	var end_time := choreography.end_time()
	if next_time >= end_time:
		next_time = choreography.start_time() if loop else end_time
		set_process(loop)
	seek(next_time)


## 跟着 clock 的 time_changed(秒) 走，不再自己走
func follow(clock: Object) -> void:
	set_process(false)
	if not clock.has_signal(&"time_changed"):
		push_error("平面层的时钟没有 time_changed 信号：%s" % clock)
		return
	clock.connect(&"time_changed", seek)


## 跳到这个时刻。时间和编排写的时间同一套数；交互节奏下是压缩以后的时间表上的时刻
func seek(time: float) -> void:
	_time = time
	choreography.apply(time)


## 子类：建元件
func _compose() -> void:
	pass


## 子类：写编排
func _choreograph(_motion: VtChoreography) -> void:
	pass
