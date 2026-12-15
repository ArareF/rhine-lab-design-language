class_name LabShot
extends Node3D
## 实验室镜头：自带内容、Camera3D 和影棚。lab.gd 用 --shot=<名字> 加载 res://lab/shots/<名字>.tscn。

## 对应的金帧文件名（reference/frames/ 下），对照层和 tools/capture.sh 都读它
@export var golden_frame: String = ""

@export_group("次表面")
## 次表面散射的尺度（约等于世界单位的模糊半径）和深度尺度，和场景的世界尺寸有关
@export var sss_scale: float = 0.05
@export var sss_depth_scale: float = 0.01

@export_group("环境覆盖")
## 按镜头覆盖影棚环境的个别属性，键是 Environment 的属性名。
## 雾的距离和高度随机位与内容走，各镜头不同，放在这里；其余沿用共用的 studio_environment.tres。
## 覆盖时复制一份环境给本镜头用，不改共用资源。
@export var environment_overrides: Dictionary = {}

@export_group("视口覆盖")
## 按镜头覆盖舞台（VtStage）3D 视口（View3D）的个别属性，键是 Viewport 的属性名，如 {"use_taa": true}。
## lab.gd 加载镜头时设置，切走时恢复。用抖动透明的材质（frosted_resin_translucent）需要开 TAA。
@export var viewport_overrides: Dictionary = {}

@export_group("后期覆盖")
## 按镜头覆盖 film_finish 的个别参数，键是着色器参数名，如 {"grain_strength": 0.008}。
## lab.gd 加载镜头时设置，切走时恢复。
@export var film_overrides: Dictionary = {}

@export_group("平面层")
## 贴在舞台（VtStage）Flat 层上的平面层场景（根节点 VtFlatLayer）。留空时镜头没有平面层，行为不变
@export var flat_layer: PackedScene
## 平面层跟哪个节点的时间走（要有 time_changed(秒) 信号），相对镜头根节点。留空时平面层自己走
@export var flat_clock: NodePath


func _ready() -> void:
	RenderingServer.sub_surface_scattering_set_scale(sss_scale, sss_depth_scale)
	if not environment_overrides.is_empty():
		_override_environment()


func _override_environment() -> void:
	for node in find_children("*", "WorldEnvironment", true, false):
		var world_environment := node as WorldEnvironment
		var environment := world_environment.environment.duplicate() as Environment
		for property: String in environment_overrides:
			if not property in environment:
				push_error("环境覆盖：Environment 没有属性 %s" % property)
				continue
			environment.set(property, environment_overrides[property])
		world_environment.environment = environment
