class_name VtImageSlot
extends Node2D
## 图像占位槽（立绘、剪影、大标）：节点位置是 pivot 落在屏幕上的位置，贴图按 image_size 画，image_size * pivot_ratio 对准节点位置，绕它缩放、旋转。
## 贴图外部传入，库里不带。没传时画一个灰色方框和对角线，表示这里缺一张图。

@export var texture: Texture2D:
	set(value):
		texture = value
		queue_redraw()
## 1 倍时的尺寸（px）
@export var image_size: Vector2 = Vector2(512.0, 512.0):
	set(value):
		image_size = value
		queue_redraw()
## 贴图上哪一点对准节点位置（0–1）
@export var pivot_ratio: Vector2 = Vector2(0.5, 0.5):
	set(value):
		pivot_ratio = value
		queue_redraw()
@export var tint: Color = Color.WHITE:
	set(value):
		tint = value
		queue_redraw()

## 占位框的线宽和不透明度
const PLACEHOLDER_LINE := 2.0
const PLACEHOLDER_OPACITY := 0.5


func _draw() -> void:
	var rect := Rect2(-image_size * pivot_ratio, image_size)
	if texture != null:
		draw_texture_rect(texture, rect, false, tint)
		return
	var color := VtTokens.COLOR_TILE_GRAY
	color.a *= PLACEHOLDER_OPACITY
	draw_rect(rect, color, false, PLACEHOLDER_LINE)
	draw_line(rect.position, rect.end, color, PLACEHOLDER_LINE)
	draw_line(Vector2(rect.end.x, rect.position.y), Vector2(rect.position.x, rect.end.y), color, PLACEHOLDER_LINE)


## 读一张本地图（外部素材不进 res 的导入流程）。读不到时打错误并返回 null，槽会画占位框
static func load_texture(path: String) -> Texture2D:
	var image := Image.load_from_file(ProjectSettings.globalize_path(path))
	if image == null:
		push_error("图像槽读不到图：%s（占位框代替）" % path)
		return null
	return ImageTexture.create_from_image(image)
