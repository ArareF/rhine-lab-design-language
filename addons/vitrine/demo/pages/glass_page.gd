extends VtDemoMaterialPage
## 材质 · 厚玻璃面板：VtGlassStack 的五层（受光的后板、glass_slab 厚玻璃、frost_film 磨砂膜、物体、悬浮印刷），
## 板前的玻璃珠分子（glass_bead）、受光的标签条（VtLabelStrip）、带印刷的浅青玻璃片（VtGlassPane + glass_pane）。
## 玻璃自己几乎不画东西，靠三盏灯显形：贴着后板左上角的面光（板的明暗）、一盏只照玻璃那一层的长条面光（倒角上的长高光）、一盏弱的正面补光。
## 屏幕纹理只有不透明的东西，所以玻璃后面必须是不透明的板，半透明的膜和印刷排在玻璃前面。

# ---- 环境和相机（面板段的底色比别的段冷一点）----
const BACKGROUND := Color(0.9255, 0.9176, 0.902)
const FOG_ENERGY := 2.541
const FOG_RANGE := Vector2(70.0, 120.0)
## 画面里有整块比背景亮得多的白板，泛光的阈值要提到它之上
const GLOW_THRESHOLD := 12.0
## 相机正对 -Z，往左平移一点：面板靠画面右边，左边留给标注
const CAMERA_AT := Vector3(-1.9, 5.0, 34.37)
const CAMERA_FRAME_HEIGHT := 15.0
const GRAIN := 0.005

# ---- 面板 ----
const STACK_ORIGIN := Vector3(3.776, 5.009, 0.0)
const STACK_YAW_DEG := -39.92
## 后板立在一块看不见的暖色地面上：高度、往前伸多远、亮度
const FLOOR_Y := -0.2
const FLOOR_REACH := 4.0
const FLOOR_RADIANCE := Color(0.7, 0.5, 0.28)
## 玻璃板的副本改的参数：后板离玻璃 2.6，配方默认的雾化系数会把板边糊掉；颜色收到近中性
const SLAB_CHANGES := {
	&"haze_spread": 0.008,
	&"absorb_tint": Color(0.965, 0.958, 0.945),
	&"milk_color": Color(0.94, 0.935, 0.92),
}
## 玻璃和分子在第 1、2 层：第 2 层只给倒角高光那盏灯
const GLASS_LAYERS := 3
const BEVEL_LAYER := 2

# ---- 分子（面板局部坐标）----
const ATOMS: Array[Vector3] = [Vector3(0.34, 2.343, 0.9), Vector3(4.993, 1.359, 2.3), Vector3(4.394, 0.133, 2.8), Vector3(4.962, -1.867, 1.6), Vector3(0.56, -2.65, 0.9), Vector3(-2.147, -0.179, 0.75)]
const ATOM_RADII: Array[float] = [0.46, 0.62, 0.6, 0.49, 0.46, 0.44]
const BONDS: Array[int] = [0, 1, 0, 5, 5, 4, 4, 3, 3, 1, 1, 2]
const BOND_RADIUS := 0.075

# ---- 玻璃片（面板局部坐标）----
const PANE_SIZE := Vector3(4.6, 4.2, 0.12)
const PANE_AT := Vector3(-6.3, -2.6, 2.4)
const PANE_PRINT_PIXELS := Vector2i(460, 420)
const PANE_PRINT_MARGIN := 40.0
## 印刷一轮：揭开多久、停多久
const PANE_WIPE_SEC := 0.84
const PANE_HOLD_SEC := 3.2

const STRIP_SCENE := "res://addons/vitrine/components/label_strip.tscn"
const STRIP_INK := Color(0.06, 0.075, 0.07)

var _stack: VtGlassStack
var _pane: VtGlassPane
var _print: SubViewport


func _build_3d(root: Node3D) -> void:
	stage.film.set_shader_parameter(&"aberration_px", 0.0)
	stage.film.set_shader_parameter(&"vignette_strength", 0.0)
	stage.film.set_shader_parameter(&"grain_strength", GRAIN)
	add_environment(root, {
		"background_color": BACKGROUND,
		"fog_light_color": BACKGROUND,
		"fog_light_energy": FOG_ENERGY,
		"fog_depth_begin": FOG_RANGE.x,
		"fog_depth_end": FOG_RANGE.y,
		"glow_hdr_threshold": GLOW_THRESHOLD,
	})
	camera = Camera3D.new()
	camera.current = true
	camera.position = CAMERA_AT
	camera.fov = rad_to_deg(2.0 * atan(CAMERA_FRAME_HEIGHT * 0.5 / CAMERA_AT.z))
	camera.far = 400.0
	root.add_child(camera)

	# 板的明暗：一块小面光贴在后板左上方，朝上打
	var board_light := AreaLight3D.new()
	board_light.light_energy = 40.0
	board_light.light_specular = 0.0
	board_light.shadow_enabled = true
	board_light.shadow_opacity = 0.2
	board_light.shadow_blur = 3.0
	board_light.area_size = Vector2(5.0, 5.0)
	board_light.area_range = 60.0
	root.add_child(board_light)
	orbit(board_light, Vector3(0.7, 12.0, -2.6), -80.0, -30.0, 5.0)
	var fill_light := AreaLight3D.new()
	fill_light.light_energy = 1.0
	fill_light.light_specular = 0.0
	fill_light.area_size = Vector2(12.0, 12.0)
	fill_light.area_range = 60.0
	root.add_child(fill_light)
	orbit(fill_light, Vector3(3.776, 5.0, 0.0), 25.0, 15.0, 18.0)
	# 倒角上的长条高光：只照玻璃那一层
	var bevel_light := AreaLight3D.new()
	bevel_light.light_color = Color(1.0, 0.99, 0.97)
	bevel_light.light_energy = 90.0
	bevel_light.light_cull_mask = BEVEL_LAYER
	bevel_light.area_size = Vector2(24.0, 6.0)
	bevel_light.area_range = 60.0
	bevel_light.transform = Transform3D(Basis(Vector3(0.767, 0.0, 0.642), Vector3(0.603, 0.344, -0.72), Vector3(-0.221, 0.939, 0.264)), Vector3(-1.2, 16.26, -0.94))
	root.add_child(bevel_light)

	_stack = VtGlassStack.new()
	_stack.slab_recipe = recipe("glass_slab", SLAB_CHANGES)
	_stack.film_recipe = recipe("frost_film")
	_stack.floor_y = FLOOR_Y
	_stack.floor_reach = FLOOR_REACH
	_stack.floor_radiance = FLOOR_RADIANCE
	_stack.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(STACK_YAW_DEG)), STACK_ORIGIN)
	root.add_child(_stack)

	# 玻璃片上印的图：库里不带图，这里拿一张 2D 视口当图（图像槽没给图时的占位框）
	_print = SubViewport.new()
	_print.disable_3d = true
	_print.transparent_bg = true
	_print.size = PANE_PRINT_PIXELS
	_print.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_print)
	var slot := VtImageSlot.new()
	slot.pivot_ratio = Vector2.ZERO
	slot.image_size = Vector2(PANE_PRINT_PIXELS) - Vector2.ONE * PANE_PRINT_MARGIN * 2.0
	slot.position = Vector2.ONE * PANE_PRINT_MARGIN
	_print.add_child(slot)
	_pane = VtGlassPane.new()
	_pane.recipe = recipe("glass_pane") as ShaderMaterial
	_pane.pane_size = PANE_SIZE
	_pane.print_image = _print.get_texture()
	_pane.wipe = 1.0
	_pane.position = PANE_AT
	_stack.add_child(_pane)


func _stage_3d() -> void:
	_stack.veil = 0.0
	add_molecule(_stack.content, PackedVector3Array(ATOMS), PackedFloat32Array(ATOM_RADII), PackedInt32Array(BONDS), BOND_RADIUS, recipe("glass_bead"), GLASS_LAYERS)
	_compose_back(_stack.back)
	_compose_front(_stack.front)
	_add_strips()
	tag_at(Vector2(520.0, 230.0), "VtGlassStack", "LIT BOARD · GLASS SLAB · FROST FILM\nCONTENT · FLOATING PRINT")
	tag_at(Vector2(520.0, 310.0), "glass_slab", "NEEDS AN OPAQUE BOARD BEHIND IT\nAND A LONG AREA LIGHT FOR THE BEVEL")
	tag_at(Vector2(520.0, 390.0), "frost_film", "A QUAD JUST IN FRONT OF THE SLAB")
	tag_at(Vector2(520.0, 450.0), "glass_bead", "SPHERES AND RODS · lens_radius PER PART")
	tag_at(Vector2(520.0, 510.0), "VtLabelStrip  ·  VtPrintSheet", "LIT STRIPS IN 3D · FLAT PRINT ON A QUAD\n(BOARD IS LIT, FLOATING PRINT IS NOT)")
	tag(_stack.to_global(PANE_AT + Vector3(-PANE_SIZE.x * 0.5, -PANE_SIZE.y * 0.5, 0.0)), "glass_pane  ·  VtGlassPane", "OPAL PANE, PRINT WIPES DOWN", Vector2(0.0, 22.0))


func seek(time: float) -> void:
	super(time)
	if _pane != null:
		var within := fposmod(time, PANE_WIPE_SEC + PANE_HOLD_SEC)
		# 定格在 0 秒时给揭开完的样子
		_pane.wipe = 1.0 if within >= PANE_WIPE_SEC or time <= 0.0 else within / PANE_WIPE_SEC


## 后板：不透明、受灯。上面印模糊的大字和底纹，玻璃折射得到它
func _compose_back(sheet: VtPrintSheet) -> void:
	var hex := VtHexField.new()
	hex.size = sheet.canvas.size
	hex.cell = 120.0
	hex.color = Color(0.62, 0.62, 0.62)
	hex.fade_x = Vector2(sheet.canvas.size.x * 0.45, sheet.canvas.size.x * 0.8)
	sheet.canvas.add_child(hex)
	var word := VtFlatText.new()
	word.text = "SECTION"
	word.style = VtTokens.STYLE_HEADLINE
	word.position = sheet.local_to_pixels(Vector2(-2.6, -2.7))
	word.scale = Vector2(2.4, 2.4)
	word.modulate = Color(1.0, 1.0, 1.0, 0.5)
	sheet.canvas.add_child(word)


## 悬浮印刷：透明、不受灯，离玻璃 1.3，斜着看和后面的东西有视差
func _compose_front(sheet: VtPrintSheet) -> void:
	var bar := VtPrintBox.new()
	bar.box_size = Vector2(250.0, 30.0)
	bar.fill = Color(0.42, 0.42, 0.41)
	bar.text = "GENERAL ACCESS"
	bar.style = VtTokens.STYLE_FOOTER_BOLD
	bar.text_color = VtTokens.COLOR_CAPTION
	bar.text_origin = Vector2(125.0, 22.0)
	bar.center_text = true
	bar.position = sheet.local_to_pixels(Vector2(4.4, 3.1))
	sheet.canvas.add_child(bar)
	var outlined := VtPrintBox.new()
	outlined.box_size = Vector2(250.0, 30.0)
	outlined.fill = VtTokens.COLOR_INK_CONSOLE
	outlined.outline_width = 2.0
	outlined.text = "ARCHIVE CONTENT"
	outlined.style = VtTokens.STYLE_FOOTER
	outlined.text_color = VtTokens.COLOR_INK_CONSOLE
	outlined.text_origin = Vector2(125.0, 22.0)
	outlined.center_text = true
	outlined.position = sheet.local_to_pixels(Vector2(4.4, 3.5))
	sheet.canvas.add_child(outlined)
	var hatch := VtHatchBlock.new()
	hatch.box_size = Vector2(170.0, 150.0)
	hatch.color = Color(VtTokens.COLOR_SIGNAL_ORANGE, 0.55)
	hatch.position = sheet.local_to_pixels(Vector2(-4.6, 3.0))
	sheet.canvas.add_child(hatch)
	var small := VtFlatText.new()
	small.text = "SECTION  PROFILE"
	small.style = VtTokens.STYLE_FOOTER
	small.position = sheet.local_to_pixels(Vector2(-6.2, 3.55))
	sheet.canvas.add_child(small)


## 受光的标签条：实心、描边各一，浮在玻璃前面
func _add_strips() -> void:
	var scene := load(STRIP_SCENE) as PackedScene
	var title := scene.instantiate() as VtLabelStrip
	title.text = "GLASS\nPANEL"
	title.size = Vector2(5.0, 1.257)
	title.text_size = 0.64
	title.line_spacing = -0.36
	title.alignment = HORIZONTAL_ALIGNMENT_LEFT
	title.color = STRIP_INK
	title.padding = 0.63
	title.thickness = 0.04
	title.position = Vector3(-1.45, -0.731, 1.3)
	_stack.content.add_child(title)
	var bar := scene.instantiate() as VtLabelStrip
	bar.text = ""
	bar.size = Vector2(0.246, 1.258)
	bar.color = STRIP_INK
	bar.thickness = 0.04
	bar.position = Vector3(-4.347, -0.737, 1.3)
	_stack.content.add_child(bar)
	var outline := scene.instantiate() as VtLabelStrip
	outline.text = "LIT LABEL STRIP"
	outline.size = Vector2(3.2, 0.42)
	outline.style = VtLabelStrip.Style.OUTLINE
	outline.text_color = VtLabelStrip.INK
	outline.text_size = 0.2
	outline.outline_width = 0.022
	outline.position = Vector3(3.6, -4.0, 1.3)
	_stack.content.add_child(outline)
