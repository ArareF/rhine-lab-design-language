extends Control
## 展示场景的入口：一个舞台（VtStage），一次装一页。只依赖 addons/vitrine/。页的接口见 demo/README.md。
##
## 按键：← → 换页，数字键跳到第几页（1–9 是前九页，0 是第十页，再往后用 ← →），D 切亮暗，T 切节奏（原片 / 交互），R 从头重播这一页。
## 命令行：godot --path <项目> res://addons/vitrine/demo/gallery.tscn -- --page=<页名> --dark=<0|1> --tempo=<0|1>
##         --time=<秒> --capture=<绝对路径.png> --frames=<帧数>
##   --page   页名（PAGES 里的 name），默认第一页
##   --tempo  0 原片节奏，1 交互节奏（默认）
##   --time   把这一页的时钟定在这一刻，不再走。不给就从 0 开始走
##   --capture 等 --frames 帧（默认 8）后存一张 1920×1080 的成品图，然后退出
## 要两次截图逐像素相同，Godot 带 --fixed-fps 60（3D 页的颗粒按帧号走）。
##
## 这里用的是"把 stage.tscn 实例化成子节点"，不是继承它：别的项目更常见的是往自己的场景里放一个舞台，
## 展示场景就走这条路，顺带验它；入口自己的东西（换页、按键）也不用混进舞台。

## 页的清单，顺序就是 ← → 和数字键的顺序。path 是 VtDemoPage 的脚本，或者根节点是 VtDemoPage 的场景
const PAGES: Array[Dictionary] = [
	{"name": "layout", "title": "FIXED LAYOUT", "note": "PIECES THAT KEEP THEIR PLACE ON EVERY SCREEN", "path": "res://addons/vitrine/demo/pages/layout_page.gd"},
	{"name": "info", "title": "INFORMATION", "note": "LABELS, BOXES AND CALLOUTS THAT CARRY THE DATA", "path": "res://addons/vitrine/demo/pages/info_page.gd"},
	{"name": "graphics", "title": "GRAPHICS", "note": "TILES, STROKES AND QUIET BACKGROUND PATTERNS", "path": "res://addons/vitrine/demo/pages/graphics_page.gd"},
	{"name": "fx", "title": "GLITCH AND DEFOCUS", "note": "WHOLE BLOCKS BLURRED, TORN OR INVERTED", "path": "res://addons/vitrine/demo/pages/fx_page.gd"},
	{"name": "motion", "title": "MOTION PRIMITIVES", "note": "EVERY CHOREOGRAPHY METHOD, LOOPING", "path": "res://addons/vitrine/demo/pages/motion_page.gd"},
	{"name": "sequence", "title": "SEQUENCE", "note": "ONE TIMETABLE, TWO TEMPOS", "path": "res://addons/vitrine/demo/pages/sequence_page.gd"},
	{"name": "resin", "title": "MATERIALS · FROSTED RESIN", "note": "TRANSLUCENT PLATES IN ROWS, LIT FROM BEHIND", "path": "res://addons/vitrine/demo/pages/resin_page.gd"},
	{"name": "cards", "title": "MATERIALS · RESIN CARDS", "note": "LIGHT COUNTED THROUGH THE LAYERS IT CROSSES", "path": "res://addons/vitrine/demo/pages/cards_page.gd"},
	{"name": "glass", "title": "MATERIALS · GLASS PANEL", "note": "THICK CLEAR GLASS, SHOWN BY ITS BEVEL AND ITS EDGE", "path": "res://addons/vitrine/demo/pages/glass_page.gd"},
	{"name": "cover", "title": "MATERIALS · FROST TO CLEAR", "note": "FROSTED MEANS ENCRYPTED, CLEAR MEANS DECRYPTED", "path": "res://addons/vitrine/demo/pages/cover_page.gd"},
	{"name": "objects", "title": "MATERIALS · OBJECTS", "note": "ONE-OFF SUBJECTS, EACH WITH ITS OWN LIGHT MODEL", "path": "res://addons/vitrine/demo/pages/objects_page.gd"},
	{"name": "wire", "title": "MATERIALS · X-RAY AND WIRE", "note": "UNLIT SHELLS, SOLIDS AND LINES · THE ONLY SET WITH A DARK FORM", "path": "res://addons/vitrine/demo/pages/wire_page.gd"},
]
const DEFAULT_CAPTURE_FRAMES := 8
## 按键说明那一行：基线左端、不透明度
const HINT_ANCHOR := Vector2(60.0, 1047.0)
const HINT_OPACITY := 0.5
const TEMPO_NAMES: Array[String] = ["ORIGINAL", "INTERACTIVE"]

@onready var _stage: VtStage = $VtStage

var _args: Dictionary = {}
var _index: int = 0
var _dark: bool = false
var _tempo: VtChoreography.Tempo = VtChoreography.Tempo.INTERACTIVE
## 这一页的时钟（秒）。frozen 时不走
var _time: float = 0.0
var _frozen: bool = false
var _page: VtDemoPage
var _hint: VtFlatText


func _ready() -> void:
	_parse_args()
	var page_name: String = _args.get("page", PAGES[0]["name"])
	_index = _page_index(page_name)
	if _index < 0:
		push_error("没有这一页：%s" % page_name)
		get_tree().quit(1)
		return
	_dark = (_args.get("dark", "0") as String).to_int() != 0
	if _args.has("tempo"):
		_tempo = (_args["tempo"] as String).to_int() as VtChoreography.Tempo
	if _args.has("time"):
		_time = (_args["time"] as String).to_float()
		_frozen = true
	_hint = VtFlatText.new()
	_hint.position = HINT_ANCHOR
	_hint.modulate.a = HINT_OPACITY
	_stage.flat.add_child(_hint)
	_load_page()
	var capture_path: String = _args.get("capture", "")
	if not capture_path.is_empty():
		if _page == null:
			get_tree().quit(1)
			return
		# 截图时不听按键：窗口弹出来会抢到焦点，用户正好在打字就会被换页
		set_process_unhandled_key_input(false)
		var frames := (_args.get("frames", "") as String).to_int()
		_capture(capture_path, frames if frames > 0 else DEFAULT_CAPTURE_FRAMES)


func _process(delta: float) -> void:
	if _page == null:
		return
	if not _frozen:
		_time += delta
	_page.seek(_time)


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.keycode:
		KEY_LEFT:
			_go_to(posmod(_index - 1, PAGES.size()))
		KEY_RIGHT:
			_go_to(posmod(_index + 1, PAGES.size()))
		KEY_D:
			# 亮暗只换配色，时间不动
			_dark = not _dark
			_load_page()
		KEY_T:
			# 两种节奏的时间表不一样长，从头播
			_tempo = VtChoreography.Tempo.ORIGINAL if _tempo == VtChoreography.Tempo.INTERACTIVE else VtChoreography.Tempo.INTERACTIVE
			_time = 0.0
			_load_page()
		KEY_R:
			_time = 0.0
		KEY_0:
			if PAGES.size() >= 10:
				_go_to(9)
		_:
			var number := key.keycode - KEY_1
			if number >= 0 and number < mini(PAGES.size(), 9):
				_go_to(number)


func _go_to(index: int) -> void:
	_index = index
	_time = 0.0
	_load_page()


## 换上第 _index 页：旧页（连同它的 3D 内容）清掉，舞台的调色和后期参数复位，新页进树之前把亮暗、节奏、页码给它
func _load_page() -> void:
	if _page != null:
		_stage.flat.remove_child(_page)
		_page.queue_free()
		_page = null
	_stage.graded = true
	_stage.reset_film()
	var entry := PAGES[_index]
	var source: Resource = load(entry["path"])
	var page: VtDemoPage = null
	if source is PackedScene:
		page = (source as PackedScene).instantiate() as VtDemoPage
	elif source is GDScript and (source as GDScript).can_instantiate():
		page = (source as GDScript).new() as VtDemoPage
	if page == null:
		push_error("这一页不是 VtDemoPage：%s" % entry["path"])
		return
	page.stage = _stage
	page.dark = _dark
	page.tempo = _tempo
	page.page_number = _index + 1
	page.page_count = PAGES.size()
	page.page_title = entry["title"]
	page.page_note = entry["note"]
	_stage.flat.add_child(page)
	# 按键说明压在页的上面
	_stage.flat.move_child(_hint, -1)
	_page = page
	_page.seek(_time)
	_update_hint()


func _update_hint() -> void:
	_hint.style = VtTokens.STYLE_DARK_FOOTER if _dark else VtTokens.STYLE_FOOTER
	_hint.text = "← →  PAGE      %s  JUMP      D  DARK: %s      T  TEMPO: %s      R  REPLAY" % [
		_jump_keys(), "ON" if _dark else "OFF", TEMPO_NAMES[_tempo]]


## 数字键能跳到哪几页：1–9 是前九页，0 是第十页，再往后只能用 ← →
func _jump_keys() -> String:
	if PAGES.size() >= 10:
		return "1–9, 0"
	return "1–%d" % PAGES.size()


func _page_index(page_name: String) -> int:
	for i in PAGES.size():
		if PAGES[i]["name"] == page_name:
			return i
	return -1


func _parse_args() -> void:
	for arg in OS.get_cmdline_user_args():
		if not arg.begins_with("--"):
			continue
		var pair := arg.trim_prefix("--").split("=", true, 1)
		_args[pair[0]] = pair[1] if pair.size() > 1 else ""


func _capture(path: String, frames: int) -> void:
	for i in frames:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var error := _stage.grab().save_png(path)
	if error == OK:
		print("截图已保存：", path)
	else:
		push_error("截图保存失败（%s）：%s" % [error_string(error), path])
	get_tree().quit(0 if error == OK else 1)
