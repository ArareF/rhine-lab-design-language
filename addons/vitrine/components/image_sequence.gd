class_name VtImageSequence
extends VtImageSlot
## 抽帧序列的图像槽：frame 换到哪一帧就读哪一张（从硬盘解码，留最近几张）。文件在外面，库里不带；目录不存在或缺帧时画占位框，不崩。
## 时间只决定 frame，所以定格、往回跳都准。

## 目录（res:// 或绝对路径），外部传入
@export var directory: String = "":
	set(value):
		directory = value
		_cache.clear()
		_order.clear()
		_show(frame)
## 文件名格式，%d 是帧号
@export var file_pattern: String = "f%04d.jpg"
@export var frame: int = 0:
	set(value):
		if frame == value:
			return
		frame = value
		_show(frame)

## 留最近几张，来回跳的时候不重新解码
const CACHE_SIZE := 4

var _cache: Dictionary = {}
var _order: Array[int] = []
var _warned: bool = false


func _show(index: int) -> void:
	if directory.is_empty():
		return
	if not _cache.has(index):
		var loaded := _load_frame(index)
		if loaded == null:
			texture = null
			return
		_cache[index] = loaded
		_order.append(index)
		if _order.size() > CACHE_SIZE:
			_cache.erase(_order.pop_front())
	texture = _cache[index]


func _load_frame(index: int) -> Texture2D:
	var path := ProjectSettings.globalize_path(directory.path_join(file_pattern % index))
	if not FileAccess.file_exists(path):
		if not _warned:
			_warned = true
			push_warning("图像序列缺帧（占位框代替）：%s" % path)
		return null
	var image := Image.load_from_file(path)
	if image == null:
		return null
	return ImageTexture.create_from_image(image)
