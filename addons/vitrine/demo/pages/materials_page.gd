class_name VtDemoMaterialPage
extends VtDemoPage
## 材质页的共用底（3D 页）。材质各页（resin_page、glass_page、objects_page、cover_page、wire_page）继承它。
## 一页要写的：_build_3d(root) 建 3D 内容（这时还没进树）；_stage_3d() 在 3D 内容进树以后调，摆要等组件 _ready 完才有的东西、
## 放标注（tag、tag_at）。页面改过的视口属性、次表面尺度，离开这一页时由这里复原；film_finish 的参数和 graded 由入口复位。
##
## 暗色：这套语言的暗色只有线框那一组（wire_page 自己切）。别的质感没有暗色的样子，_has_dark() 返回假，
## 暗色时这一页只放一张说明，不把亮色的玻璃树脂硬摆进黑底。

const STUDIO_ENVIRONMENT := preload("res://addons/vitrine/env/studio_environment.tres")
const RECIPES := "res://addons/vitrine/materials/"

## 没有暗色样子的页，暗色时的说明
const LIGHT_ONLY_TITLE := "LIGHT ONLY"
const LIGHT_ONLY_LINES: Array[String] = [
	"THIS FAMILY IS BUILT ON BACKLIGHT AND A WARM WHITE STUDIO. IT HAS NO DARK FORM.",
	"THE DARK SET IS WIREFRAME, WHITE LINE AND ORANGE: SEE THE WIRE PAGE.",
]
const NOTE_TITLE_BASELINE := 340.0
const NOTE_LINE_BASELINE := 392.0
const NOTE_LINE_STEP := 30.0
## 标注前面的小方块：边长、和字的间隔
const TAG_MARK := 6.0
const TAG_GAP := 8.0
## 标注下面的说明，每行往下多少
const TAG_NOTE_DROP := 20.0
const TAG_NAME_OPACITY := 0.85
const TAG_NOTE_OPACITY := 0.55

## 这一页的相机（_build_3d 里用 add_camera 建）
var camera: Camera3D
var _view_before: Dictionary = {}
var _sss_changed: bool = false


func _ready() -> void:
	super()
	if _content_3d != null:
		_stage_3d()


func _exit_tree() -> void:
	for property: StringName in _view_before:
		stage.view_3d.set(property, _view_before[property])
	_view_before.clear()
	if _sss_changed:
		RenderingServer.sub_surface_scattering_set_scale(
				ProjectSettings.get_setting("rendering/environment/subsurface_scattering/subsurface_scattering_scale", 0.05),
				ProjectSettings.get_setting("rendering/environment/subsurface_scattering/subsurface_scattering_depth_scale", 0.01))
	super()


func _compose() -> void:
	if dark and not _has_dark():
		add_backdrop()
		add_chrome()
		text(LIGHT_ONLY_TITLE, VtTokens.STYLE_DARK_NO, Vector2(CONTENT.position.x, NOTE_TITLE_BASELINE))
		for i in LIGHT_ONLY_LINES.size():
			label(LIGHT_ONLY_LINES[i], Vector2(CONTENT.position.x, NOTE_LINE_BASELINE + NOTE_LINE_STEP * i))
		return
	add_chrome()


func _compose_3d() -> Node3D:
	if dark and not _has_dark():
		return null
	var root := Node3D.new()
	_build_3d(root)
	return root


## 子类：这一页有没有暗色的样子
func _has_dark() -> bool:
	return false


## 子类：建 3D 内容，挂到 root 下（root 这时还没进树，组件的 _ready 还没跑）
func _build_3d(_root: Node3D) -> void:
	pass


## 子类：3D 内容进树以后。放标注，摆要等组件建好才有的东西
func _stage_3d() -> void:
	pass


# ---- 搭 3D 的小工具 ----


## 影棚环境的一份副本，按 overrides 改几个属性（键是 Environment 的属性名）。共用的那份不动
func add_environment(root: Node3D, overrides: Dictionary = {}) -> Environment:
	var environment := STUDIO_ENVIRONMENT.duplicate() as Environment
	for property: String in overrides:
		environment.set(property, overrides[property])
	var world := WorldEnvironment.new()
	world.environment = environment
	root.add_child(world)
	return environment


## 相机：看向 target，方位角 0 是从 +Z 一侧看过去（影棚的主柔光箱和逆光在 -Z 一侧），frame_height 是注视点处画面的高度（世界单位）
func add_camera(root: Node3D, target: Vector3, azimuth_deg: float, elevation_deg: float, distance: float, frame_height: float) -> Camera3D:
	camera = Camera3D.new()
	camera.current = true
	camera.far = 400.0
	root.add_child(camera)
	orbit(camera, target, azimuth_deg, elevation_deg, distance)
	camera.fov = rad_to_deg(2.0 * atan(frame_height * 0.5 / distance))
	return camera


## 把相机或灯摆到绕 target 的球面上，-Z 朝 target
static func orbit(node: Node3D, target: Vector3, azimuth_deg: float, elevation_deg: float, distance: float) -> void:
	var azimuth := deg_to_rad(azimuth_deg)
	var elevation := deg_to_rad(elevation_deg)
	var offset := Vector3(sin(azimuth) * cos(elevation), sin(elevation), cos(azimuth) * cos(elevation)) * distance
	node.look_at_from_position(target + offset, target, Vector3.UP)


## 改 3D 视口的一个属性（比如 use_taa），离开这一页时复原
func set_view(property: StringName, value: Variant) -> void:
	if not _view_before.has(property):
		_view_before[property] = stage.view_3d.get(property)
	stage.view_3d.set(property, value)


## 次表面散射的尺度（全局的，跟内容的世界大小走），离开这一页时回到项目设置的值
func set_subsurface_scale(scale: float, depth_scale: float) -> void:
	_sss_changed = true
	RenderingServer.sub_surface_scattering_set_scale(scale, depth_scale)


## 库里的一份配方。changes 不空时给的是副本，按它改着色器参数（配方文件不动）
func recipe(recipe_name: String, changes: Dictionary = {}) -> Material:
	var material := load(RECIPES + recipe_name + ".tres") as Material
	if changes.is_empty():
		return material
	var copy := material.duplicate() as ShaderMaterial
	for parameter: StringName in changes:
		copy.set_shader_parameter(parameter, changes[parameter])
	return copy


func add_mesh(parent: Node3D, mesh: Mesh, material: Material, at: Transform3D = Transform3D.IDENTITY) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.transform = at
	parent.add_child(instance)
	return instance


static func rounded_box(size: Vector3, radius: float, segments: int = 8) -> VtRoundedBoxMesh:
	var box := VtRoundedBoxMesh.new()
	box.size = size
	box.radius = radius
	box.edge_segments = segments
	return box


# ---- 标注 ----


## 标注：一个小方块加配方名（或类名），下面几行（note 里用换行分）写它要的前提。at 是舞台像素，方块的左上角
func tag_at(at: Vector2, words: String, note: String = "") -> void:
	var mark := ColorRect.new()
	mark.color = ink_soft()
	mark.size = Vector2.ONE * TAG_MARK
	mark.position = at
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(mark)
	var baseline := at + Vector2(TAG_MARK + TAG_GAP, TAG_MARK + 3.0)
	var name_text := text(words, pick(VtTokens.STYLE_FOOTER_BOLD, VtTokens.STYLE_DARK_FOOTER_BOLD), baseline)
	name_text.modulate.a = TAG_NAME_OPACITY
	var lines := note.split("\n", false)
	for i in lines.size():
		var note_text := label(lines[i], baseline + Vector2(0.0, TAG_NOTE_DROP * (i + 1)))
		note_text.modulate.a = TAG_NOTE_OPACITY


## 标注放在 3D 里一个点投到屏幕上的位置，再挪 nudge 个像素
func tag(world: Vector3, words: String, note: String = "", nudge: Vector2 = Vector2.ZERO) -> void:
	tag_at((camera.unproject_position(world) + nudge).round(), words, note)


# ---- 玻璃珠串成的分子（glass_bead、glass_bead_clear 的几何前提）----


## 球和连杆。配方要每个部件自己的实例参数：lens_radius（球取球半径，杆取杆半径）；液体模式再要 liquid_kind（0 球、1 管）、
## liquid_seed、tube_ends（管两头的球：沿管的本地 Y，球心和半径）。bonds 两个一组，是原子的序号
func add_molecule(parent: Node3D, atoms: PackedVector3Array, radii: PackedFloat32Array, bonds: PackedInt32Array, bond_radius: float, material: Material, layer_mask: int) -> Array[MeshInstance3D]:
	var parts: Array[MeshInstance3D] = []
	for i in atoms.size():
		var sphere := SphereMesh.new()
		sphere.radius = radii[i]
		sphere.height = radii[i] * 2.0
		sphere.radial_segments = 64
		sphere.rings = 32
		var atom := add_mesh(parent, sphere, material, Transform3D(Basis.IDENTITY, atoms[i]))
		atom.set_instance_shader_parameter(&"lens_radius", radii[i])
		atom.set_instance_shader_parameter(&"liquid_kind", 0.0)
		parts.append(atom)
	for b in range(0, bonds.size(), 2):
		var from := atoms[bonds[b]]
		var to := atoms[bonds[b + 1]]
		var length := from.distance_to(to)
		var tube := CylinderMesh.new()
		tube.top_radius = bond_radius
		tube.bottom_radius = bond_radius
		tube.height = length
		tube.radial_segments = 32
		tube.rings = 1
		var along := (to - from) / length
		var side := along.cross(Vector3.RIGHT if absf(along.x) < 0.9 else Vector3.UP).normalized()
		var bond := add_mesh(parent, tube, material, Transform3D(Basis(side, along, side.cross(along)), (from + to) * 0.5))
		bond.set_instance_shader_parameter(&"lens_radius", bond_radius)
		bond.set_instance_shader_parameter(&"liquid_kind", 1.0)
		bond.set_instance_shader_parameter(&"tube_ends", Vector4(-length * 0.5, radii[bonds[b]], length * 0.5, radii[bonds[b + 1]]))
		parts.append(bond)
	for i in parts.size():
		parts[i].layers = layer_mask
		parts[i].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parts[i].set_instance_shader_parameter(&"liquid_seed", float(i) * 7.31)
	return parts
