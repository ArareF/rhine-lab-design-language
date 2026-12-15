extends VtDemoMaterialPage
## 材质 · 特殊物体：装乳白液体的玻璃珠（glass_bead_clear）、透明薄壳（vein_shell）、不透明碎晶（shard_crystal）。
## 原片里它们各自悬在一块面板前面；这里并排摆在影棚的白底前，光是一块左上前方的大面光加一块后上方的逆光。
## 三样都要各自的几何前提（每个部件的实例参数、前后两层壳、逐面法线带顶点色的碎片），见各段注释。
## 透明液体（liquid_matte）要一组记透过率、高光、厚度的贴图，库里不带，这一页只留一个标注，不摆东西。

# ---- 环境、相机、光 ----
const CAMERA_TARGET := Vector3(2.3, 0.2, 0.0)
const CAMERA_ELEVATION := 4.0
const CAMERA_DISTANCE := 32.0
const CAMERA_FRAME_HEIGHT := 11.6
const FOG_RANGE := Vector2(70.0, 120.0)
const GRAIN := 0.006
## 主光：左上前方的大面光（碎晶的切面、珠子的高光靠它）
const KEY_ENERGY := 4.0
const KEY_SIZE := Vector2(10.0, 10.0)
const KEY_ORBIT := Vector3(-38.0, 42.0, 16.0)
## 逆光：后上方
const BACK_ENERGY := 5.0
const BACK_SIZE := Vector2(24.0, 8.0)
const BACK_ORBIT := Vector3(180.0, 40.0, 18.0)

# ---- 玻璃珠分子 ----
const MOLECULE_AT := Vector3(-0.2, 0.3, 0.0)
const ATOMS: Array[Vector3] = [Vector3(-1.25, 1.05, 0.0), Vector3(0.95, 1.5, 0.5), Vector3(0.35, -0.75, 0.9), Vector3(-1.55, -1.4, 0.2)]
const ATOM_RADII: Array[float] = [0.6, 0.78, 0.72, 0.55]
const BONDS: Array[int] = [0, 1, 1, 2, 2, 3, 3, 0]
const BOND_RADIUS := 0.13
## 每个球里的气泡：相对球心的位置和半径，以球半径为单位
const BUBBLES: Array[Vector4] = [Vector4(0.35, 0.15, 0.45, 0.12), Vector4(0.4, 0.42, 0.3, 0.2), Vector4(-0.3, -0.35, 0.45, 0.1), Vector4(0.12, -0.45, 0.45, 0.14)]

# ---- 薄壳球 ----
const SHELL_AT := Vector3(4.5, 0.75, 0.0)
const SHELL_RADIUS := 1.75
## 倒影：在球下面多远（半径的倍数）、压扁多少
const SHELL_ECHO_DROP := 1.72
const SHELL_ECHO_SCALE := Vector3(0.98, 0.62, 0.98)
const SHELL_SPIN_START := -10.0
const SHELL_SPIN_PER_SEC := 6.0

# ---- 碎晶 ----
const CRYSTAL_AT := Vector3(8.9, -0.9, 0.0)
const CRYSTAL_SHARDS := 34
const CRYSTAL_SEED := 11
## 碎片从芯往外长：芯的高度（配方里内部光源的位置）、根部离芯多远
const CRYSTAL_CORE_Y := 0.88
const CRYSTAL_ROOT_SPREAD := 0.45
const CRYSTAL_SPIN_PER_SEC := 9.0

var _shells: Array[ShaderMaterial] = []
var _crystal: Node3D
var _crystal_material: ShaderMaterial


func _build_3d(root: Node3D) -> void:
	stage.film.set_shader_parameter(&"aberration_px", 0.0)
	stage.film.set_shader_parameter(&"vignette_strength", 0.0)
	stage.film.set_shader_parameter(&"grain_strength", GRAIN)
	# 不要泛光：珠子透出来的影棚光很亮，一泛光就糊成一团
	add_environment(root, {"fog_depth_begin": FOG_RANGE.x, "fog_depth_end": FOG_RANGE.y, "glow_enabled": false})
	add_camera(root, CAMERA_TARGET, 0.0, CAMERA_ELEVATION, CAMERA_DISTANCE, CAMERA_FRAME_HEIGHT)
	var key := AreaLight3D.new()
	key.light_energy = KEY_ENERGY
	key.area_size = KEY_SIZE
	key.area_range = 60.0
	root.add_child(key)
	orbit(key, CAMERA_TARGET, KEY_ORBIT.x, KEY_ORBIT.y, KEY_ORBIT.z)
	var back := AreaLight3D.new()
	back.light_color = Color(1.0, 0.97, 0.93)
	back.light_energy = BACK_ENERGY
	back.area_size = BACK_SIZE
	back.area_range = 60.0
	root.add_child(back)
	orbit(back, CAMERA_TARGET, BACK_ORBIT.x, BACK_ORBIT.y, BACK_ORBIT.z)

	_build_molecule(root)
	_build_shell(root)
	_build_crystal(root)


func _stage_3d() -> void:
	tag(MOLECULE_AT + Vector3(-2.2, -2.4, 0.0), "glass_bead_clear", "THIN SHELL FILLED WITH MILKY LIQUID\nPER-PART: lens_radius, liquid_kind,\nliquid_seed, tube_ends, bubble_a/b", Vector2(0.0, 30.0))
	tag(SHELL_AT + Vector3(-SHELL_RADIUS, -2.9, 0.0), "vein_shell", "A SPHERE DRAWN THREE TIMES:\nBACK SHELL, FRONT SHELL, ECHO BELOW", Vector2(0.0, 30.0))
	tag(CRYSTAL_AT + Vector3(-1.5, -2.3, 0.0), "shard_crystal", "FLAT-SHADED SHARDS WITH VERTEX\nCOLOR AND BARYCENTRIC UV · A KEY LIGHT", Vector2(0.0, 30.0))
	tag_at(Vector2(520.0, 250.0), "liquid_matte", "NOT SHOWN: IT NEEDS KEY TEXTURES\n(R TRANSMITTANCE, G HIGHLIGHT, B THICKNESS)\nTHE LIBRARY SHIPS NONE")


func seek(time: float) -> void:
	super(time)
	for material in _shells:
		material.set_shader_parameter(&"spin_deg", SHELL_SPIN_START + SHELL_SPIN_PER_SEC * time)
	if _crystal != null:
		_crystal.rotation_degrees.y = CRYSTAL_SPIN_PER_SEC * time
		_push_crystal()


# ---- 玻璃珠：球和管，每个部件自己的实例参数 ----


func _build_molecule(root: Node3D) -> void:
	var rig := Node3D.new()
	rig.position = MOLECULE_AT
	root.add_child(rig)
	var parts := add_molecule(rig, PackedVector3Array(ATOMS), PackedFloat32Array(ATOM_RADII), PackedInt32Array(BONDS), BOND_RADIUS, recipe("glass_bead_clear"), 1)
	for i in ATOMS.size():
		parts[i].set_instance_shader_parameter(&"bubble_a", BUBBLES[i])


# ---- 薄壳：同一个球画三遍 ----


func _build_shell(root: Node3D) -> void:
	var sphere := SphereMesh.new()
	sphere.radius = SHELL_RADIUS
	sphere.height = SHELL_RADIUS * 2.0
	sphere.radial_segments = 96
	sphere.rings = 48
	var base := recipe("vein_shell") as ShaderMaterial
	var priority := base.render_priority
	# 倒影最先画，再是后半壳，前半壳盖在最上面
	var echo := base.duplicate() as ShaderMaterial
	echo.render_priority = priority - 1
	echo.set_shader_parameter(&"echo", true)
	var echo_at := Transform3D(Basis.from_scale(SHELL_ECHO_SCALE), SHELL_AT + Vector3(0.0, -SHELL_RADIUS * SHELL_ECHO_DROP, 0.0))
	add_mesh(root, sphere, echo, echo_at).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shells.append(echo)
	for back_side: bool in [true, false]:
		var shell := base.duplicate() as ShaderMaterial
		shell.render_priority = priority - 1 + (0 if back_side else 1)
		shell.set_shader_parameter(&"back_side", back_side)
		add_mesh(root, sphere, shell, Transform3D(Basis.IDENTITY, SHELL_AT)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_shells.append(shell)


# ---- 碎晶：一簇尖的棱柱，逐面法线 ----


func _build_crystal(root: Node3D) -> void:
	_crystal = Node3D.new()
	_crystal.position = CRYSTAL_AT
	root.add_child(_crystal)
	# 配方默认把深度压扁到面板和悬浮印刷之间的缝里；单独摆的时候不压（squash_scale = 1 就是真实深度）
	_crystal_material = recipe("shard_crystal", {&"squash_scale": 1.0}) as ShaderMaterial
	add_mesh(_crystal, _crystal_mesh(), _crystal_material).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## 压扁深度用的面板原点和法线：取相机正对的方向，过物体中心
func _push_crystal() -> void:
	_crystal_material.set_shader_parameter(&"plate_origin", _crystal.global_position)
	_crystal_material.set_shader_parameter(&"plate_normal", camera.global_basis.z)


## 顶点色：r 这个面的反照率倍数，g 粗糙度偏移，b 1 表示内部的芯，a 这个面的随机数。UV 是重心坐标
func _crystal_mesh() -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = CRYSTAL_SEED
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var core := Vector3(0.0, CRYSTAL_CORE_Y, 0.0)
	# 芯：一个小八面体，标成内部
	_add_shard(surface, rng, core - Vector3.UP * 0.55, Vector3.UP, 1.1, 0.42, 4, 1.0)
	for i in CRYSTAL_SHARDS:
		var azimuth := rng.randf() * TAU
		var lean := rng.randf_range(0.03, 0.62)
		var axis := Vector3(sin(lean) * cos(azimuth), cos(lean), sin(lean) * sin(azimuth))
		# 少数往下长，短一些
		var downward := rng.randf() < 0.22
		if downward:
			axis.y = -axis.y
		var length := rng.randf_range(1.6, 4.0) * (1.0 - lean * 0.6) * (0.55 if downward else 1.0)
		var width := rng.randf_range(0.26, 0.62)
		var from := core + Vector3(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0)) * CRYSTAL_ROOT_SPREAD
		_add_shard(surface, rng, from, axis, length, width, 3 + rng.randi() % 3, 0.0)
	return surface.commit()


## 一根碎片：根部一圈、腰上一圈、一个尖。每个三角形自己的法线
func _add_shard(surface: SurfaceTool, rng: RandomNumberGenerator, from: Vector3, axis: Vector3, length: float, width: float, sides: int, inner: float) -> void:
	var side_a := axis.cross(Vector3.RIGHT if absf(axis.x) < 0.9 else Vector3.UP).normalized()
	var side_b := axis.cross(side_a)
	var turn := rng.randf() * TAU
	var flatten := rng.randf_range(0.45, 1.0)
	var waist_at := rng.randf_range(0.25, 0.6)
	var base: Array[Vector3] = []
	var waist: Array[Vector3] = []
	for s in sides:
		var angle := turn + TAU * s / sides
		var around := side_a * cos(angle) + side_b * sin(angle) * flatten
		base.append(from + around * width * 0.45)
		waist.append(from + axis * length * waist_at + around * width)
	var tip := from + axis * length
	var tail := from - axis * width * 0.6
	for s in sides:
		var next := (s + 1) % sides
		var center := from + axis * length * 0.5
		_add_face(surface, rng, base[s], base[next], waist[next], center, inner)
		_add_face(surface, rng, base[s], waist[next], waist[s], center, inner)
		_add_face(surface, rng, waist[s], waist[next], tip, center, inner)
		_add_face(surface, rng, base[next], base[s], tail, center, inner)


func _add_face(surface: SurfaceTool, rng: RandomNumberGenerator, a: Vector3, b: Vector3, c: Vector3, inside: Vector3, inner: float) -> void:
	var normal := (b - a).cross(c - a).normalized()
	# Godot 的正面是顺时针：法线要朝外，绕序反过来
	if normal.dot((a + b + c) / 3.0 - inside) < 0.0:
		var swap := b
		b = c
		c = swap
		normal = -normal
	var color := Color(rng.randf_range(0.7, 1.3), rng.randf_range(-0.08, 0.22), inner, rng.randf())
	var corners: Array[Vector3] = [a, c, b]
	var weights: Array[Vector2] = [Vector2(1.0, 0.0), Vector2(0.0, 0.0), Vector2(0.0, 1.0)]
	for i in 3:
		surface.set_normal(normal)
		surface.set_color(color)
		surface.set_uv(weights[i])
		surface.add_vertex(corners[i])
