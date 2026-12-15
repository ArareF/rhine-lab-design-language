class_name DarkRings
extends ArchiveExploded
## 暗色双环（docs/lab-notes/R6-dark.md）：几何就是 R1 的爆炸图（ArchiveExploded），材质换成暗色配方；这里只多了原片这一段才有的白线：地面上带缺口的外框线、大环顶面上的几根径向线。数据量自 292.04s、293.6s。

## 地面外框线（PC x, y），闭合，贴着地面
const OUTLINE := [
	[640.0, 300.0], [1760.0, 300.0], [1800.0, 430.0], [2540.0, 430.0], [2540.0, 1490.0], [1800.0, 1490.0], [1750.0, 1560.0], [640.0, 1560.0], [640.0, 300.0],
]
const OUTLINE_HEIGHT := 34.0
const OUTLINE_HALF_WIDTH := 2.4
## 大环顶面的径向线：方位角（度，从 +x 转向 +y），内外半径、高度
const SPOKES: Array[float] = [-103.0, -140.0, 177.0, 183.0, 100.0, 58.0, 30.0]
const SPOKE_RADII := Vector2(382.0, 513.0)
const SPOKE_HEIGHT := 198.0
const SPOKE_HALF_WIDTH := 1.4
## 径向线一根的分段
const SPOKE_POINTS := 4
## 大环脚下一排白色小柱（297.6s）：方位角、半径、下上高度、边长
const PEGS: Array[float] = [-85.0, -78.2, -71.4, -64.6, -57.8, -51.0]
const PEG_RADIUS := 560.0
const PEG_HEIGHTS := Vector2(34.0, 74.0)
const PEG_SIDE := 18.0

var _pegs: Array[MeshInstance3D] = []


func _ready() -> void:
	super()
	_add_outline()
	_add_spokes()
	_add_pegs()


func _add_outline() -> void:
	var path := PackedVector3Array()
	for point: Array in OUTLINE:
		path.append(Vector3(point[0], point[1], OUTLINE_HEIGHT))
	_solids.append(_add_mesh(VtRibbonMesh.build(path, OUTLINE_HALF_WIDTH), _center_transform(Vector2.ZERO), white_material))


func _add_spokes() -> void:
	for degrees in SPOKES:
		var direction := Vector2.from_angle(deg_to_rad(degrees))
		var path := PackedVector3Array()
		for i in SPOKE_POINTS:
			var along := lerpf(SPOKE_RADII.x, SPOKE_RADII.y, float(i) / (SPOKE_POINTS - 1.0))
			var at := BIG_CENTER + direction * along
			path.append(Vector3(at.x, at.y, SPOKE_HEIGHT))
		_solids.append(_add_mesh(VtRibbonMesh.build(path, SPOKE_HALF_WIDTH), _center_transform(Vector2.ZERO), white_material))


func _add_pegs() -> void:
	var box := BoxMesh.new()
	box.size = Vector3(PEG_SIDE, PEG_SIDE, PEG_HEIGHTS.y - PEG_HEIGHTS.x)
	for degrees in PEGS:
		var placed := _center_transform(BIG_CENTER + Vector2.from_angle(deg_to_rad(degrees)) * PEG_RADIUS)
		placed.origin.z += (PEG_HEIGHTS.x + PEG_HEIGHTS.y) * 0.5 / PC_PER_UNIT
		_pegs.append(_add_mesh(box, placed, white_material))


## 小柱在大环靠相机这一边才看得到：壳不写深度，挡不住背后的小柱，相机绕到另一边时要藏起来
func set_pegs_visible(shown: bool) -> void:
	for peg in _pegs:
		peg.visible = shown
