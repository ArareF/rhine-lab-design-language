class_name DepartmentSection
extends RefCounted
## 一科的 3D 部分：斜放的玻璃面板、面板上的印刷、物体、主任卡的玻璃片（docs/lab-notes/R4-departments.md）。内容全在数据里（lab/departments/<名字>.gd），这里只管怎么摆、怎么动，五科共用。
## 印刷的位置是原片屏幕像素（量的时候面板在哪，就按当时面板的位置换算回面板上的坐标），所以照着原片帧读数就能写数据，不用算透视。
## 时间表分两份：这一科从进场到退场的那些动作写进时钟给的整幕时间表；「点开主任卡」那一次触发（物体那一层让位、玻璃片滑入、名牌、立绘、INFO、PROFILE）
## 单独一份 director_motion，可以单独切交互节奏。两份走同一个时钟（原片秒数），一个属性只归其中一份管。

# ---- 面板的摆放：P0-C 对金帧 1:38 解的，五科相同 ----
const STACK_ORIGIN := Vector3(3.776, 5.009, 0.0)
const STACK_YAW_DEG := -39.92
## 面板每一科都有一个很慢的推近：所有东西以屏幕 x = 810 为中心放大。每科从头来过，所以数据里写 drift_ref（这一科几秒的时候是 1 倍）、drift_per_sec。下面是 STRU 的（92→112s 量的，98.0 是金帧）
const DRIFT_REF_TIME := 98.0
const DRIFT_PER_SEC := 0.002
const DRIFT_PIVOT_X := 810.0
## 退场：往右飞、放大（屏幕像素、倍数），慢起快收
const EXIT_SHIFT_PX := 1500.0
const EXIT_SCALE := 0.4
## 相机：和 panel 镜头相同
const CAMERA_POSITION := Vector3(0.0, 5.0, 34.37)
const FRAME_HEIGHT := 12.79
const CAMERA_DISTANCE := 34.37
const STAGE_SIZE := VtTokens.STAGE_SIZE

const SLAB_RECIPE := preload("res://addons/vitrine/materials/glass_slab.tres")
const FILM_RECIPE := preload("res://addons/vitrine/materials/frost_film.tres")
const PANE_RECIPE := preload("res://addons/vitrine/materials/glass_pane.tres")
## 后面的板下面的地面（五科相同，docs/lab-notes/R4-departments.md「板子的打光」）：板的下沿差不多就在地上。地面在面板的影子里，亮度比板低、偏暖
const FLOOR_Y := -0.2
const FLOOR_REACH := 4.0
const FLOOR_RADIANCE := Color(0.7, 0.5, 0.28)
## 玻璃板的雾化（背后距离 × 这个值）：库里的配方是给 panel 镜头的，这里后面的板离得远，雾化大了板子的边就糊了。原片隔着玻璃边还是硬的
const SLAB_HAZE_SPREAD := 0.008
## 玻璃板的颜色：库里的配方偏暖，隔着它看整块板都偏暖，原片只有靠近地面的地方才暖，所以收到近中性。
## F8 第四轮从偏蓝（B > R）改成略暖：原来的值让面板下部、透过玻璃看到的页面底比原片冷 4 级（R−B 8 对 12），改后差 2–3 级，面板亮处 R−B 和原片差 1
const SLAB_ABSORB_TINT := Color(0.965, 0.958, 0.945)
const SLAB_MILK := Color(0.94, 0.935, 0.92)
const PANE_THICKNESS := 0.12
## 虚焦组的范围留多大（文字算不进 CanvasGroup 的范围）
const SHADOW_FIT_MARGIN := 400.0
## 弧线分多少段
const ARC_SEGMENTS := 72
## 夹层印刷的透明通道优先级：和膜一样，比物体早
const MID_SHEET_PRIORITY := 1
## 拖尾玻璃片的颜色：库里的配方偏青（给主任卡的立绘底），这块原片是中性的白，乳白更重（云纹留着，淡了几乎看不见）
const TRAIL_RECIPE := {
	&"tint": Color(0.95, 0.95, 0.945),
	&"cloud_light": Color(0.985, 0.985, 0.98),
	&"cloud_deep": Color(0.9, 0.9, 0.895),
	&"opal_color": Color(0.95, 0.95, 0.945),
	&"milk_amount": 0.35,
	&"edge_tint": Color(1.0, 1.0, 1.0),
}
## 拖尾玻璃片比主任卡的玻璃片厚：原片斜着看得到一道亮的侧面（139.2 约占片宽的 1/8）。这个配方下加厚了侧面也不亮，读不太出来
const TRAIL_THICKNESS := 0.45

var data: Dictionary
var stack: VtGlassStack
var pane: VtGlassPane
var object: Node3D
var _pane_rest := Vector3.ZERO
var _drift_ref: float = DRIFT_REF_TIME
var _drift_per_sec: float = DRIFT_PER_SEC
var _groups: Dictionary = {}
## 可选的夹层印刷（数据写 mid_sheet）：夹在玻璃板和物体之间。物体压在印刷上、标题又压在物体上时用
var _mid: VtPrintSheet = null
## 「点开主任卡」那一次触发的时间表。没有主任卡的科（SCIEN）是空的
var director_motion := VtChoreography.new()
## 要动的印刷：整幕时间表管的、主任卡那一次触发管的（数据里 group 是 director 的）
var _animated: Array[Array] = []
var _director_animated: Array[Array] = []
var _proxy: _SectionProxy = null
## 可选的拖尾玻璃片（数据写 trail_pane）：面板飞走以后留在原地、再往远处缩走的一块玻璃。挂在 build 给的父节点下，不跟面板飞
var _trail: VtGlassPane = null
var _trail_rest := Vector3.ZERO


func _init(section_data: Dictionary) -> void:
	data = section_data
	_drift_ref = data.get("drift_ref", DRIFT_REF_TIME)
	_drift_per_sec = data.get("drift_per_sec", DRIFT_PER_SEC)


# ---- 摆放 ----


func stack_transform(time: float, exit: float = 0.0) -> Transform3D:
	var zoom := 1.0 + _drift_per_sec * (time - _drift_ref)
	var world_per_px := FRAME_HEIGHT / STAGE_SIZE.y
	var shift_px := (DRIFT_PIVOT_X - STAGE_SIZE.x * 0.5) * (1.0 - zoom)
	var exit_zoom := 1.0 + EXIT_SCALE * exit
	var total := zoom * exit_zoom
	var origin := STACK_ORIGIN
	origin.x += (shift_px + EXIT_SHIFT_PX * exit) * world_per_px
	origin.z += CAMERA_DISTANCE * (1.0 - 1.0 / total)
	return Transform3D(Basis(Vector3.UP, deg_to_rad(STACK_YAW_DEG)), origin)


## 屏幕像素 → 面板局部坐标（在局部 z 这个平面上），面板在 time 那一刻的位置
func screen_to_local(screen: Vector2, z: float, time: float) -> Vector2:
	var rig := stack_transform(time)
	var tan_half := FRAME_HEIGHT * 0.5 / CAMERA_DISTANCE
	var ray := Vector3((screen.x / STAGE_SIZE.x * 2.0 - 1.0) * tan_half * STAGE_SIZE.x / STAGE_SIZE.y, (1.0 - screen.y / STAGE_SIZE.y * 2.0) * tan_half, -1.0)
	var normal := rig.basis.z
	var point := rig * Vector3(0.0, 0.0, z)
	var hit := CAMERA_POSITION + ray * ((point - CAMERA_POSITION).dot(normal) / ray.dot(normal))
	var local := rig.affine_inverse() * hit
	return Vector2(local.x, local.y)


# ---- 建 ----


func build(parent: Node3D, plate_source: SubViewport) -> void:
	stack = VtGlassStack.new()
	var slab_recipe := SLAB_RECIPE.duplicate() as ShaderMaterial
	slab_recipe.set_shader_parameter(&"haze_spread", SLAB_HAZE_SPREAD)
	slab_recipe.set_shader_parameter(&"absorb_tint", SLAB_ABSORB_TINT)
	slab_recipe.set_shader_parameter(&"milk_color", SLAB_MILK)
	stack.slab_recipe = slab_recipe
	stack.film_recipe = FILM_RECIPE
	stack.plate_source = plate_source
	stack.floor_y = FLOOR_Y
	stack.floor_reach = FLOOR_REACH
	stack.floor_radiance = FLOOR_RADIANCE
	stack.name = "Stack_" + str(data["id"])
	parent.add_child(stack)
	stack.visible = false
	# 可选：悬浮印刷放在别的渲染层（数据写 front_layers），物体自己的离屏相机可以不拍它（STRU 的分子，F6）
	if data.has("front_layers"):
		stack.front.layers = data["front_layers"]
	var sheet_names: Array[String] = ["front", "back"]
	if data.has("mid_sheet"):
		_build_mid_sheet(data["mid_sheet"])
		sheet_names.append("mid")
	for sheet_name: String in sheet_names:
		var sheet := _sheet(sheet_name)
		var groups := {}
		for group_name: String in ["always", "object", "director"]:
			var group := Control.new()
			sheet.canvas.add_child(group)
			groups[group_name] = group
		_groups[sheet_name] = groups
	_build_object()
	_build_pane()
	_build_trail(parent)
	for spec: Dictionary in data["prints"]:
		var sheet_name: String = spec["sheet"]
		var group_name: String = spec["group"]
		_add_print(spec, _groups[sheet_name][group_name], _sheet(sheet_name), Vector2.ZERO, _ref_of(spec), _director_animated if group_name == "director" else _animated)


func _sheet(sheet_name: String) -> VtPrintSheet:
	if sheet_name == "mid":
		return _mid
	return stack.front if sheet_name == "front" else stack.back


## {z, from, to（屏幕像素，物体的 ref 那一刻）, sort}。尺寸只开用到的那一块，多一张视口就多一份开销。sort 让它排在膜的后面画（同一个优先级，按距离排不可靠）
func _build_mid_sheet(spec: Dictionary) -> void:
	var z: float = spec["z"]
	var ref: float = data.get("object_ref", _drift_ref)
	var corner_a := screen_to_local(spec["from"], z, ref)
	var corner_b := screen_to_local(spec["to"], z, ref)
	_mid = VtPrintSheet.new()
	_mid.mode = VtPrintSheet.Mode.FLOAT
	_mid.sheet_size = (corner_b - corner_a).abs()
	_mid.pixels_per_unit = stack.front_pixels_per_unit
	_mid.priority = MID_SHEET_PRIORITY
	_mid.sorting_offset = spec["sort"]
	var center := (corner_a + corner_b) * 0.5
	_mid.position = Vector3(center.x, center.y, z)
	stack.add_child(_mid)


func _sheet_z(sheet: VtPrintSheet) -> float:
	return sheet.position.z


func _ref_of(spec: Dictionary) -> float:
	if spec.has("ref"):
		return spec["ref"]
	if spec.has("at") and spec["at"] is float:
		return spec["at"]
	return _drift_ref


func _build_object() -> void:
	var script := load(data["object_script"]) as GDScript
	object = script.new()
	var config: Dictionary = data["object_config"].duplicate()
	# screen_points：物体要的位置按屏幕像素写，这里换算成面板局部坐标 {名字: [屏幕点, 局部 z]}
	var points: Dictionary = config.get("screen_points", {})
	for point_name: String in points:
		var entry: Array = points[point_name]
		var local := screen_to_local(entry[0], entry[1], data.get("object_ref", _drift_ref))
		config[point_name] = Vector3(local.x, local.y, entry[1])
	object.configure(config)
	object.reveal = 0.0
	stack.content.add_child(object)


func _build_pane() -> void:
	# SCIEN 没有主任卡
	if not data.has("pane_rect"):
		return
	var ref: float = data["pane_ref"]
	var z: float = data["pane_z"]
	var corner_a := screen_to_local(data["pane_rect"][0], z, ref)
	var corner_b := screen_to_local(data["pane_rect"][1], z, ref)
	var extent := (corner_b - corner_a).abs()
	var center := (corner_a + corner_b) * 0.5
	pane = VtGlassPane.new()
	pane.recipe = PANE_RECIPE
	pane.pane_size = Vector3(extent.x, extent.y, PANE_THICKNESS)
	pane.print_image = VtImageSlot.load_texture(DepartmentAct.ASSETS + data["pane_print"])
	pane.print_rect = data["pane_print_rect"]
	_pane_rest = Vector3(center.x, center.y, z)
	pane.position = _pane_rest
	pane.visible = false
	stack.add_child(pane)


## 拖尾玻璃片：和主任卡的玻璃片同样大、同一个配方，不带印刷，颜色换成不偏青的（139.2 原片是白里带一点灰，侧面一道亮边）
func _build_trail(parent: Node3D) -> void:
	if not data.has("trail_pane") or pane == null:
		return
	_trail = VtGlassPane.new()
	var recipe := PANE_RECIPE.duplicate() as ShaderMaterial
	for parameter: StringName in TRAIL_RECIPE:
		recipe.set_shader_parameter(parameter, TRAIL_RECIPE[parameter])
	_trail.recipe = recipe
	_trail.pane_size = Vector3(pane.pane_size.x, pane.pane_size.y, TRAIL_THICKNESS)
	_trail.visible = false
	_trail_rest = _pane_rest
	parent.add_child(_trail)


func _to_pixels(screen: Vector2, sheet: VtPrintSheet, ref: float) -> Vector2:
	var local := screen_to_local(screen, _sheet_z(sheet), ref)
	return sheet.local_to_pixels(local - Vector2(sheet.position.x, sheet.position.y))


## 这个位置上 1 屏幕像素对应多少印刷像素（横、竖）
func _pixels_per_screen(screen: Vector2, sheet: VtPrintSheet, ref: float) -> Vector2:
	var center := _to_pixels(screen, sheet, ref)
	return Vector2((_to_pixels(screen + Vector2(10.0, 0.0), sheet, ref) - center).x, (_to_pixels(screen + Vector2(0.0, 10.0), sheet, ref) - center).y) / 10.0


## animated：这块印刷的动画记到哪张单子上（归哪份时间表管），子印刷跟着父印刷
func _add_print(spec: Dictionary, parent: Control, sheet: VtPrintSheet, origin: Vector2, ref: float, animated: Array[Array]) -> void:
	var host: Node = parent
	if spec.has("blur"):
		var blur := VtDefocusGroup.new()
		blur.blur = spec["blur"]
		blur.fit_margin = SHADOW_FIT_MARGIN
		blur.clear_margin = SHADOW_FIT_MARGIN
		parent.add_child(blur)
		host = blur
	var node: CanvasItem = null
	match spec["kind"]:
		"box":
			if spec.has("shadow"):
				_add_shadow(spec, parent, sheet, origin, ref, animated)
			node = _make_box(spec, sheet, origin, ref)
		"hatch":
			node = _make_hatch(spec, sheet, origin, ref)
		"image":
			node = _make_image(spec, sheet, origin, ref)
		"rings":
			node = _make_rings(spec, sheet, origin, ref)
		"stroke":
			node = _make_stroke(spec, sheet, origin, ref)
		"group":
			node = _make_group(spec, sheet, origin, ref)
		"arc":
			node = _make_arc(spec, sheet, origin, ref)
		"callout":
			node = _make_callout(spec, sheet, origin, ref)
		"hexes":
			node = _make_hexes(spec, sheet, origin, ref)
		_:
			push_error("不认识的印刷：%s" % spec["kind"])
			return
	host.add_child(node)
	if spec["kind"] == "group":
		for child: Dictionary in spec["children"]:
			_add_print(child, node as Control, sheet, (node as Control).position + origin, ref, animated)
	animated.append([spec.duplicate(), node if host == parent else host, node, sheet, ref, origin])


func _add_shadow(spec: Dictionary, parent: Control, sheet: VtPrintSheet, origin: Vector2, ref: float, animated: Array[Array]) -> void:
	var shadow: Dictionary = spec["shadow"]
	var blur := VtDefocusGroup.new()
	blur.blur = shadow["blur"]
	blur.fit_margin = SHADOW_FIT_MARGIN
	blur.clear_margin = SHADOW_FIT_MARGIN
	parent.add_child(blur)
	var box_spec := {"from": spec["from"], "to": spec["to"], "fill": shadow["color"]}
	var box := _make_box(box_spec, sheet, origin, ref)
	box.position += (shadow["offset"] as Vector2) * _pixels_per_screen(spec["from"], sheet, ref)
	blur.add_child(box)
	var anim := {}
	for key: String in ["open_x", "open_y", "show", "fade", "flick", "slide", "from_right"]:
		if spec.has(key):
			anim[key] = spec[key]
	box.from_right = spec.get("from_right", false)
	animated.append([anim, blur, box, sheet, ref])


func _rect(spec: Dictionary, sheet: VtPrintSheet, origin: Vector2, ref: float) -> Rect2:
	var from: Vector2 = spec["from"]
	var to: Vector2 = spec["to"]
	# h：左边缘量的高度（屏幕 px）。面板是斜的，只有左边缘的竖直距离才是框的高；不给 h 时 to 就是右下角
	if spec.has("h"):
		to.y = from.y + float(spec["h"])
	var a := _to_pixels(from, sheet, ref) - origin
	var b := _to_pixels(Vector2(from.x, to.y), sheet, ref) - origin if spec.has("h") else _to_pixels(to, sheet, ref) - origin
	if spec.has("h"):
		b.x = (_to_pixels(Vector2(to.x, from.y), sheet, ref) - origin).x
	return Rect2(a.min(b), (b - a).abs())


func _make_box(spec: Dictionary, sheet: VtPrintSheet, origin: Vector2, ref: float) -> VtPrintBox:
	var rect := _rect(spec, sheet, origin, ref)
	var box := VtPrintBox.new()
	box.position = rect.position
	box.box_size = rect.size
	if spec.has("thin"):
		box.box_size = Vector2(rect.size.x, spec["thin"])
	box.fill = spec.get("fill", Color.TRANSPARENT)
	box.from_right = spec.get("from_right", false)
	if spec.has("outline"):
		box.outline_width = spec["outline"]
	if spec.has("text"):
		var ratio := _pixels_per_screen(spec["from"], sheet, ref)
		box.text = spec["text"]
		box.style = spec.get("style", VtTokens.STYLE_ROLE)
		box.font_px = roundi(float(spec["font"]) * ratio.y)
		box.text_color = spec.get("color", VtTokens.COLOR_INK_CONSOLE)
		box.text_origin = (spec.get("text_at", Vector2.ZERO) as Vector2) * ratio
		box.line_gap = float(spec.get("line_gap", 0.0)) * ratio.y
		box.text_stretch = spec.get("stretch", 1.0)
	return box


func _make_hatch(spec: Dictionary, sheet: VtPrintSheet, origin: Vector2, ref: float) -> VtHatchBlock:
	var rect := _rect(spec, sheet, origin, ref)
	var ratio := _pixels_per_screen(spec["from"], sheet, ref)
	var hatch := VtHatchBlock.new()
	hatch.position = rect.position
	hatch.box_size = rect.size
	hatch.color = spec["color"]
	hatch.background = spec.get("background", Color.TRANSPARENT)
	hatch.spacing = float(spec["spacing"]) * ratio.x
	hatch.line_width = float(spec["width"]) * ratio.x
	return hatch


func _make_image(spec: Dictionary, sheet: VtPrintSheet, origin: Vector2, ref: float) -> VtImageSlot:
	var rect := _rect(spec, sheet, origin, ref)
	var image := VtImageSlot.new()
	image.texture = VtImageSlot.load_texture(DepartmentAct.ASSETS + spec["image"])
	image.image_size = rect.size
	image.position = rect.get_center()
	return image


func _make_rings(spec: Dictionary, sheet: VtPrintSheet, origin: Vector2, ref: float) -> VtRingRow:
	var ratio := _pixels_per_screen(spec["at"], sheet, ref)
	var rings := VtRingRow.new()
	rings.position = _to_pixels(spec["at"], sheet, ref) - origin
	rings.radius = float(spec["radius"]) * ratio.y
	rings.line_width = float(spec["line"]) * ratio.y
	rings.count = spec["count"]
	rings.spacing = float(spec["spacing"]) * ratio.x
	if spec.has("color"):
		rings.color = spec["color"]
	if spec.has("dim"):
		rings.dim_color = spec["dim"]
	return rings


func _make_stroke(spec: Dictionary, sheet: VtPrintSheet, origin: Vector2, ref: float) -> VtStrokeMark:
	var path := PackedVector2Array()
	for point: Vector2 in spec["path"]:
		path.append(_to_pixels(point, sheet, ref) - origin)
	var stroke := VtStrokeMark.new()
	stroke.path = path
	stroke.width = float(spec["width"]) * _pixels_per_screen(spec["path"][0], sheet, ref).y
	stroke.color = spec["color"]
	# 虚焦组按元件的矩形算范围，Control 默认 0 大小
	stroke.size = sheet.canvas.size
	return stroke


## 屏幕上是圆（不是版面上的圆）的一段弧：屏幕点一个个换算到版面上，所以斜放的面板上不会被压扁。from_deg、to_deg 从 3 点钟顺时针，默认一整圈
func _make_arc(spec: Dictionary, sheet: VtPrintSheet, origin: Vector2, ref: float) -> VtStrokeMark:
	var center: Vector2 = spec["center"]
	var radius: float = spec["radius"]
	var from_rad := deg_to_rad(float(spec.get("from_deg", 0.0)))
	var to_rad := deg_to_rad(float(spec.get("to_deg", 360.0)))
	var path := PackedVector2Array()
	for i in ARC_SEGMENTS + 1:
		var angle := lerpf(from_rad, to_rad, float(i) / ARC_SEGMENTS)
		path.append(_to_pixels(center + Vector2(cos(angle), sin(angle)) * radius, sheet, ref) - origin)
	var stroke := VtStrokeMark.new()
	stroke.path = path
	stroke.width = float(spec["width"]) * _pixels_per_screen(center, sheet, ref).y
	stroke.color = spec["color"]
	stroke.size = sheet.canvas.size
	return stroke


## 引线标注（VtLeadCallout）：点都写屏幕像素，字号跟着当地比例。标题、副文字、黑条都是可选的
func _make_callout(spec: Dictionary, sheet: VtPrintSheet, origin: Vector2, ref: float) -> VtLeadCallout:
	var ratio := _pixels_per_screen(spec["anchor"], sheet, ref)
	var callout := VtLeadCallout.new()
	callout.scale = ratio
	var scaled := func(point: Vector2) -> Vector2: return (_to_pixels(point, sheet, ref) - origin) / ratio
	callout.anchor = scaled.call(spec["anchor"])
	callout.elbow = scaled.call(spec.get("elbow", spec["anchor"]))
	callout.line_end = scaled.call(spec["line_end"])
	callout.chip_at = scaled.call(spec.get("chip_at", spec["anchor"]))
	callout.chip_text = spec.get("chip_text", "")
	callout.title_lines = PackedStringArray(spec.get("title_lines", []))
	callout.body_lines = PackedStringArray(spec.get("body_lines", []))
	return callout


## 六边形底纹（VtHexField）：格子大小、线宽写屏幕像素
func _make_hexes(spec: Dictionary, sheet: VtPrintSheet, origin: Vector2, ref: float) -> VtHexField:
	var rect := _rect(spec, sheet, origin, ref)
	var ratio := _pixels_per_screen(spec["from"], sheet, ref)
	var hexes := VtHexField.new()
	hexes.position = rect.position
	hexes.size = rect.size
	hexes.cell = float(spec["cell"]) * ratio.y
	hexes.line_width = float(spec["line"]) * ratio.y
	hexes.color = spec["color"]
	hexes.fade_x = spec.get("fade_x", Vector2.ZERO)
	return hexes


func _make_group(spec: Dictionary, sheet: VtPrintSheet, origin: Vector2, ref: float) -> Control:
	var group := Control.new()
	group.position = _to_pixels(spec["pivot"], sheet, ref) - origin
	return group


# ---- 时间表 ----


func choreograph(motion: VtChoreography) -> void:
	var t_in: float = data["t_stack_in"]
	var t_out: float = data["t_stack_out"]
	var out_sec: float = data["stack_out_sec"]
	motion.set_at(stack, t_in, {"visible": true})
	motion.set_at(stack, t_out + out_sec, {"visible": false})
	motion.ramp(self_proxy(), ^"veil", t_in, data["stack_in_sec"], 1.0, 0.0, VtChoreography.Ease.IN_OUT_SINE)
	motion.ramp(self_proxy(), ^"exit_progress", t_out, out_sec, 0.0, 1.0, VtChoreography.Ease.IN_CUBIC)

	motion.ramp(object, ^"reveal", data["t_object_reveal"], data["object_reveal_sec"], 0.0, 1.0)
	motion.keys(object, ^"spin", data["object_spin_keys"])
	# 物体自己的其他动画（可选）：{属性: 关键帧}
	var object_keys: Dictionary = data.get("object_keys", {})
	for property: String in object_keys:
		motion.keys(object, NodePath(property), object_keys[property])

	# 物体那一层让位：有主任卡的科，这是「点开主任卡」的第一步；没有主任卡的科（SCIEN），它就是这一科的收尾
	_choreograph_object_out(motion if pane == null else director_motion)
	if pane != null:
		_choreograph_pane(director_motion)

	_animate_all(motion, _animated)
	_animate_all(director_motion, _director_animated)

	if _trail != null:
		var trail: Dictionary = data["trail_pane"]
		motion.set_at(_trail, trail["show"], {"visible": true})
		motion.set_at(_trail, trail["hide"], {"visible": false})


## 物体和物体那一段的印刷一起淡掉
func _choreograph_object_out(motion: VtChoreography) -> void:
	var t_object_out: float = data["t_object_out"]
	var object_out_sec: float = data["object_out_sec"]
	for sheet_name: String in _groups:
		motion.fade(_groups[sheet_name]["object"], t_object_out, object_out_sec, 1.0, 0.0)
	motion.ramp(object, ^"fade", t_object_out, object_out_sec, 1.0, 0.0)
	motion.set_at(object, t_object_out + object_out_sec, {"visible": false})


## 主任卡的玻璃片：滑进来、飞入时的横向模糊、立绘自上而下揭开
func _choreograph_pane(motion: VtChoreography) -> void:
	motion.set_at(pane, data["t_pane_in"], {"visible": true})
	var keys: Array = []
	for point: Array in data["pane_path"]:
		keys.append([point[0], Vector2(point[1], point[2])])
	motion.keys(self_proxy(), ^"pane_offset", keys)
	if data.has("pane_blur_keys"):
		motion.keys(self_proxy(), ^"pane_blur", data["pane_blur_keys"])
	motion.ramp(pane, ^"wipe", data["t_pane_wipe"], data["pane_wipe_sec"], 0.0, 1.0)


func _animate_all(motion: VtChoreography, animated: Array[Array]) -> void:
	for entry: Array in animated:
		_animate(motion, entry[0], entry[1], entry[2])
		if entry[2] is VtStrokeMark and (entry[0] as Dictionary).has("wave"):
			_animate_wave(motion, entry[0], entry[2] as VtStrokeMark, entry[3], entry[5], entry[4])


func self_proxy() -> Node:
	if _proxy == null:
		_proxy = _SectionProxy.new()
		stack.add_child(_proxy)
	return _proxy


## 时间表写的值放在这里（时间表只能写 Node），push 再送进去
class _SectionProxy:
	extends Node
	var veil: float = 1.0
	var exit_progress: float = 0.0
	var pane_offset: Vector2 = Vector2.ZERO
	## 玻璃片飞进来时整屏的横向模糊（UV），时钟取各科里最大的送给后期
	var pane_blur: float = 0.0


func _animate(motion: VtChoreography, spec: Dictionary, wrapper: CanvasItem, node: CanvasItem) -> void:
	if spec.has("show"):
		wrapper.modulate.a = 0.0
		motion.set_at(wrapper, spec["show"], {"modulate:a": 1.0})
	if spec.has("flick"):
		wrapper.modulate.a = 0.0
		motion.flicker(wrapper, spec["flick"], VtTokens.FLICKER_IN)
	if spec.has("fade"):
		wrapper.modulate.a = 0.0
		motion.fade(wrapper, spec["fade"][0], spec["fade"][1], 0.0, 1.0)
	if spec.has("slide"):
		var slide: Array = spec["slide"]
		var rest: Vector2 = wrapper.position if wrapper is Control else (wrapper as Node2D).position
		var offset: Vector2 = slide[2]
		var from_position := rest + offset
		wrapper.modulate.a = 0.0
		motion.set_at(wrapper, slide[0], {"modulate:a": 1.0})
		motion.ramp(wrapper, ^"position", slide[0], slide[1], from_position, rest, VtChoreography.Ease.OUT_EXPO)
	if spec.has("scale_in"):
		var scale_in: Array = spec["scale_in"]
		motion.ramp(wrapper, ^"scale", scale_in[0], scale_in[1], Vector2.ONE * float(scale_in[2]), Vector2.ONE, VtChoreography.Ease.OUT_EXPO)
	if spec.has("rotate_in"):
		var rotate_in: Array = spec["rotate_in"]
		motion.ramp(wrapper, ^"rotation", rotate_in[0], rotate_in[1], deg_to_rad(rotate_in[2]), 0.0, VtChoreography.Ease.OUT_EXPO)
	# 任意属性走关键帧（可选，线性）：{属性: 关键帧}。一直在慢慢动的东西（标题的转、进度条的长）用
	if spec.has("keys"):
		var key_tracks: Dictionary = spec["keys"]
		for property: String in key_tracks:
			motion.keys(wrapper if property == "modulate:a" else node, NodePath(property), key_tracks[property])
	if node is VtStrokeMark and spec.has("grow"):
		(node as VtStrokeMark).head = 0.0
		motion.ramp(node, ^"head", spec["grow"][0], spec["grow"][1], 0.0, 1.0, VtChoreography.Ease.OUT_CUBIC)
	if node is VtLeadCallout:
		_animate_callout(motion, spec, node as VtLeadCallout)
	if node is VtPrintBox:
		var box := node as VtPrintBox
		if spec.has("open_x"):
			_open(motion, box, ^"open_x", spec["open_x"])
		if spec.has("open_y"):
			_open(motion, box, ^"open_y", spec["open_y"])
		if spec.has("type"):
			box.reveal = 0.0
			motion.ramp(box, ^"reveal", spec["type"][0], spec["type"][1], 0.0, 1.0)
		if spec.has("texts"):
			for change: Array in spec["texts"]:
				motion.set_at(box, change[0], {"text": change[1]})
	# 连闪两下（可选）：[时刻, ...]
	if spec.has("blink"):
		for start: float in spec["blink"]:
			motion.blink(wrapper, start)


## 线上的波（数据写 wave，屏幕像素和秒）：length 波长；amp 振幅的关键帧；crest [时刻, 屏幕 x] 那一刻有一个波峰（y 最小）在这个 x；speed 往右走多快；until 走到哪一刻
func _animate_wave(motion: VtChoreography, spec: Dictionary, stroke: VtStrokeMark, sheet: VtPrintSheet, origin: Vector2, ref: float) -> void:
	var wave: Dictionary = spec["wave"]
	var first: Vector2 = spec["path"][0]
	var crest: Array = wave["crest"]
	# 面板是斜的，比例沿线在变：按波峰那一点算
	var ratio := _pixels_per_screen(Vector2(crest[1], first.y), sheet, ref)
	stroke.wave_length = float(wave["length"]) * ratio.x
	var amp_keys: Array = []
	for key: Array in wave["amp"]:
		amp_keys.append([key[0], float(key[1]) * ratio.y])
	motion.keys(stroke, ^"wave_amplitude", amp_keys)
	# 波峰在 sin = -1 的地方：x − shift = −λ/4
	var crest_x := (_to_pixels(Vector2(crest[1], first.y), sheet, ref) - origin).x
	var speed := float(wave["speed"]) * ratio.x
	var shift_at := func(time: float) -> float: return crest_x + stroke.wave_length * 0.25 + speed * (time - float(crest[0]))
	var t_from: float = amp_keys[0][0]
	var t_to: float = wave["until"]
	motion.keys(stroke, ^"wave_shift", [[t_from, shift_at.call(t_from)], [t_to, shift_at.call(t_to)]])


## 没写时间的部分一直是关着的（只要引线不要标题时就只写 line）
func _animate_callout(motion: VtChoreography, spec: Dictionary, callout: VtLeadCallout) -> void:
	for field: Array in [["line", ^"line_head"], ["dot", ^"dot_opacity"], ["bracket", ^"bracket_open"], ["chip", ^"chip_grow"], ["chip_type", ^"chip_reveal"], ["title", ^"title_reveal"], ["body", ^"body_reveal"]]:
		callout.set_indexed(field[1], 0.0)
		if spec.has(field[0]):
			motion.ramp(callout, field[1], spec[field[0]][0], spec[field[0]][1], 0.0, 1.0, VtChoreography.Ease.OUT_CUBIC)


func _open(motion: VtChoreography, box: VtPrintBox, property: NodePath, steps: Array) -> void:
	box.set_indexed(property, steps[0][2])
	for step: Array in steps:
		motion.ramp(box, property, step[0], step[1], step[2], step[3], VtChoreography.Ease.OUT_CUBIC)


# ---- 每一帧 ----


## 退场飞的进度。飞完面板就藏了，这里回到 0：不然这一科的模糊会一直留在后面几科上
func exit_progress_value() -> float:
	if _proxy == null or _proxy.exit_progress >= 1.0:
		return 0.0
	return _proxy.exit_progress


## 玻璃片飞进来的模糊（UV）
func pane_blur_value() -> float:
	return _proxy.pane_blur if _proxy != null else 0.0


func push(time: float) -> void:
	if _proxy == null:
		return
	stack.transform = stack_transform(time, _proxy.exit_progress)
	stack.veil = _proxy.veil
	# 没轮到的科不画版面（每科两张大视口）
	stack.back.live = stack.visible
	stack.front.live = stack.visible
	if _mid != null:
		_mid.live = stack.visible
	object.sync()
	if pane != null:
		var offset: Vector2 = _proxy.pane_offset
		pane.position = _pane_rest + Vector3(offset.x, 0.0, offset.y)
	if _trail != null and _trail.visible:
		_place_trail(time)


## 拖尾玻璃片：关键帧 [时刻, 屏幕中心, 看上去多大（1 = 和主任卡的玻璃片在原位时一样大）]，相邻两帧之间线性插值。
## 中心沿相机射线放，离相机的距离 = 玻璃片原位的距离 ÷ 大小，所以越缩越远；朝向和面板相同
func _place_trail(time: float) -> void:
	var rig := stack_transform(time)
	var rest_depth := CAMERA_POSITION.z - (rig * _trail_rest).z
	var keys: Array = data["trail_pane"]["keys"]
	var center: Vector2 = keys[0][1]
	var size: float = keys[0][2]
	for i in range(1, keys.size()):
		var a: Array = keys[i - 1]
		var b: Array = keys[i]
		if time >= float(b[0]):
			center = b[1]
			size = b[2]
			continue
		if time > float(a[0]):
			var u := inverse_lerp(float(a[0]), float(b[0]), time)
			center = (a[1] as Vector2).lerp(b[1], u)
			size = lerpf(a[2], b[2], u)
		break
	var depth := rest_depth / maxf(size, 0.001)
	var tan_half := FRAME_HEIGHT * 0.5 / CAMERA_DISTANCE
	var ray := Vector3((center.x / STAGE_SIZE.x * 2.0 - 1.0) * tan_half * STAGE_SIZE.x / STAGE_SIZE.y, (1.0 - center.y / STAGE_SIZE.y * 2.0) * tan_half, -1.0)
	_trail.transform = Transform3D(rig.basis, CAMERA_POSITION + ray * depth)
