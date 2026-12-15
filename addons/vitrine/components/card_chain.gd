class_name VtCardChain
extends Node3D
## 一串 3D 卡片，在两套姿势之间切换（卡片螺旋的粗版）：每张卡有一个 blend（0 是 A 姿势，1 是 B 姿势），时间表走这个值，一波一波传过去就是错开给时间。
## 世界坐标直接用舞台像素（x 向右，y = -舞台 y，z 朝相机），配一台正交相机（size = 舞台高度）。姿势按屏幕上量的值给，所以不用解算相机。
## 卡片的材质、正面的印刷外部传入。序号大的在前面。
## 卡片是有厚度的盒子：相机是正交的，深度轴带一个屏幕方向的偏移（斜投影，depth_slant），所以露得出侧面。受光（card_resin）要知道身后有几张卡（stack_behind）。
## 也可以当传送带用（build_conveyor）：姿势属于槽位，不属于卡片。scroll 让卡片沿槽位往序号大的一头走，第一个和最后一个槽位要在屏幕外（走到头绕回去）；wave_progress、wave_to 是一波换姿势，整条链一个进度，按槽位错开。

## 卡片的长宽比（高 ÷ 宽）、厚度、倒角（都是宽度的倍数）。网格是宽 1 的，节点的基向量带尺寸
const CARD_HEIGHT_RATIO := 0.84
const CARD_THICKNESS := 0.06
const CARD_BEVEL := 0.012
## 相邻两张的前后距离（世界单位，只用来排前后）
const DEPTH_STEP := 10.0
## 透明排序时每差一个序号（槽位）错开多少（世界单位）：要远大于卡片在屏幕上散开造成的离相机距离差。透视相机按到相机的直线距离排，DEPTH_STEP 被镜头压扁后只剩千分之一，不加这个会让离画面中心近的卡压在前面的卡上
const SORT_STEP := 1000.0
## 正中间那一刻翻过去多少（度），姿势切换时读成卡片翻了一下
const FLIP_TILT_DEG := 38.0


## 一张卡的屏幕姿势
class Pose:
	## 右上角（屏幕像素）
	var corner: Vector2
	## 宽（屏幕像素）
	var width: float
	## 高 ÷ 宽相对标准比例的倍数（透视压扁）
	var squash: float
	## 在屏幕上逆时针转多少（度）
	var roll: float
	## 竖边往右倒多少（度），读成透视
	var shear: float

	static func make(corner_px: Vector2, width_px: float, roll_deg: float, shear_deg: float = 0.0, squash_ratio: float = 1.0) -> Pose:
		var pose := Pose.new()
		pose.corner = corner_px
		pose.width = width_px
		pose.roll = roll_deg
		pose.shear = shear_deg
		pose.squash = squash_ratio
		return pose


## 一张卡：blend 决定姿势
class Card:
	extends MeshInstance3D
	var from_pose: Pose
	var to_pose: Pose
	var order: int = 0
	## 传送带模式下是所在的链，普通模式是 null
	var chain: VtCardChain = null
	## 所在的链（两种模式都有）
	var host: VtCardChain = null
	var blend: float = 0.0:
		set(value):
			blend = value
			_arrange()

	func _arrange() -> void:
		var u := blend
		var from_p := from_pose
		var to_p := to_pose
		var depth_order := float(order)
		if chain != null:
			depth_order = chain.slot_of(order)
			u = chain.blend_at_slot(depth_order)
			from_p = chain.pose_at_slot(depth_order, false)
			to_p = chain.pose_at_slot(depth_order, true)
			set_instance_shader_parameter(&"defocus", chain.defocus_at_slot(depth_order))
		var corner := from_p.corner.lerp(to_p.corner, u)
		var width := lerpf(from_p.width, to_p.width, u)
		var squash := lerpf(from_p.squash, to_p.squash, u)
		var roll := deg_to_rad(lerpf(from_p.roll, to_p.roll, u))
		var shear := deg_to_rad(lerpf(from_p.shear, to_p.shear, u))
		var tilt := deg_to_rad(VtCardChain.FLIP_TILT_DEG) * sin(PI * u)
		var right := Vector3(cos(roll), sin(roll), 0.0)
		var up := Vector3(-sin(roll - shear), cos(roll - shear), 0.0)
		var depth := Vector3.BACK
		# 翻转：绕卡片的横轴转，竖向变短、带一点 z
		var up_tilted := (up * cos(tilt) + depth * sin(tilt)).normalized()
		var height := width * VtCardChain.CARD_HEIGHT_RATIO * squash
		var corner_world := Vector3(corner.x, -corner.y, 0.0)
		var center := corner_world - right * width * 0.5 - up_tilted * height * 0.5
		center.z = depth_order * VtCardChain.DEPTH_STEP
		var unit_up := up_tilted * (height / VtCardChain.CARD_HEIGHT_RATIO)
		var slant := host.depth_slant
		var depth_axis := Vector3(slant.x, slant.y, 1.0) * width
		transform = Transform3D(Basis(right * width, unit_up, depth_axis), center)
		sorting_offset = depth_order * VtCardChain.SORT_STEP
		set_instance_shader_parameter(&"stack_behind", maxf(depth_order - lerpf(host.stack_first_a, host.stack_first_b, u), 0.0))


## 卡片材质（card_resin 之类）
@export var card_material: Material
## 正面的印刷，留空没有
@export var face_print: Texture2D
## 深度轴在屏幕上的偏移（世界 xy，每单位深度）：背面往这个方向错开，朝这边的侧面露出来
@export var depth_slant := Vector2.ZERO
## 从第几张开始算「身后有卡」（序号或槽位），A、B 两个姿势各一个：更靠链尾的卡光几乎不穿过别的卡；B 姿势沿弧线排得密，要穿过的多
@export var stack_first_a: float = 0.0
@export var stack_first_b: float = 0.0
## 镜头走调色管线时打开（card_resin 的 scene_referred）
@export var scene_referred := false
## 这串卡在透明物体里的先后（材质的 render_priority）
@export var material_priority: int = 0
## 卡片的渲染层：镜头里还有别的灯时，单独放一层，只让卡片的灯照它
@export_flags_3d_render var card_layers: int = 1

## 传送带：卡片沿槽位走了多少格
var scroll: float = 0.0:
	set(value):
		scroll = value
		_arrange_all()
## 传送带：这一波换姿势的进度（0–1）、换到哪个姿势（0 是 A，1 是 B）
var wave_progress: float = 1.0:
	set(value):
		wave_progress = value
		_arrange_all()
var wave_to: float = 0.0:
	set(value):
		wave_to = value
		_arrange_all()
## 传送带：一波里错开的比例（0 全部一起，越大越错开）。从序号大的一头开始
var wave_spread: float = 0.45
## 传送带：每个槽位的虚焦（card_resin 的 defocus）
var slot_defocus: PackedFloat32Array = PackedFloat32Array()

var _cards: Array[Card] = []
var _slot_poses_a: Array[Pose] = []
var _slot_poses_b: Array[Pose] = []


## 建卡片。poses_a、poses_b 一一对应
func build(poses_a: Array[Pose], poses_b: Array[Pose]) -> void:
	for old in _cards:
		old.queue_free()
	_cards.clear()
	var box := VtRoundedBoxMesh.new()
	box.size = Vector3(1.0, CARD_HEIGHT_RATIO, CARD_THICKNESS)
	box.radius = CARD_BEVEL
	var recipe := card_material
	if recipe is ShaderMaterial:
		recipe = recipe.duplicate()
		var shader_recipe := recipe as ShaderMaterial
		shader_recipe.render_priority = material_priority
		shader_recipe.set_shader_parameter(&"plate_half", box.size * 0.5)
		shader_recipe.set_shader_parameter(&"scene_referred", scene_referred)
		var world_basis := global_basis
		shader_recipe.set_shader_parameter(&"depth_squash", world_basis.z.length() / world_basis.x.length())
		if face_print != null:
			shader_recipe.set_shader_parameter(&"face_print", face_print)
			shader_recipe.set_shader_parameter(&"has_print", true)
	for i in poses_a.size():
		var card := Card.new()
		card.mesh = box
		card.material_override = recipe
		card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# 卡片不写深度，前后全靠透明排序。正交相机默认按包围盒最靠前的那个点排，卡片一翻包围盒就变厚，会越过相邻的卡（DEPTH_STEP 只有 10）。改成按节点原点排，再按序号加 sorting_offset（SORT_STEP），前后就只由序号决定，正交、透视相机都一样
		card.sorting_use_aabb_center = false
		card.layers = card_layers
		card.host = self
		card.from_pose = poses_a[i]
		card.to_pose = poses_b[i]
		card.order = i
		add_child(card)
		card.blend = 0.0
		_cards.append(card)


## 建传送带：卡片数 = 槽位数。姿势按槽位给，第一个和最后一个槽位要在屏幕外
func build_conveyor(poses_a: Array[Pose], poses_b: Array[Pose]) -> void:
	_slot_poses_a = poses_a
	_slot_poses_b = poses_b
	build(poses_a, poses_b)
	for card in _cards:
		card.chain = self
	_arrange_all()


## 这张卡现在在哪个槽位（小数）
func slot_of(order: int) -> float:
	return fposmod(order + scroll, _slot_poses_a.size())


## 槽位上的姿势（在相邻两个槽位之间插值）。最后一个槽位到第一个不插值：两头都在屏幕外，直接绕回去
func pose_at_slot(slot: float, pose_b: bool) -> Pose:
	var poses := _slot_poses_b if pose_b else _slot_poses_a
	var low := int(slot)
	var high := mini(low + 1, poses.size() - 1)
	var u := slot - low
	var a := poses[low]
	var b := poses[high]
	return Pose.make(a.corner.lerp(b.corner, u), lerpf(a.width, b.width, u), lerpf(a.roll, b.roll, u), lerpf(a.shear, b.shear, u), lerpf(a.squash, b.squash, u))


## 这个槽位现在是 A 还是 B（0–1）
func blend_at_slot(slot: float) -> float:
	var last := maxf(_slot_poses_a.size() - 1.0, 1.0)
	var delay := (last - slot) / last * wave_spread
	var u := clampf((wave_progress - delay) / maxf(1.0 - wave_spread, 0.001), 0.0, 1.0)
	return lerpf(1.0 - wave_to, wave_to, VtChoreography.ease_value(VtChoreography.Ease.IN_OUT_CUBIC, u))


func defocus_at_slot(slot: float) -> float:
	if slot_defocus.is_empty():
		return 0.0
	var low := clampi(int(slot), 0, slot_defocus.size() - 1)
	var high := mini(low + 1, slot_defocus.size() - 1)
	return lerpf(slot_defocus[low], slot_defocus[high], slot - low)


func _arrange_all() -> void:
	for card in _cards:
		card._arrange()


func card_count() -> int:
	return _cards.size()


func card_at(index: int) -> Card:
	return _cards[index]
