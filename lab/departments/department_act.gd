class_name DepartmentAct
extends RefCounted
## 科室档案这一幕放哪几科（docs/lab-notes/R4-departments.md）。一科一份数据（lab/departments/<名字>.gd 的 DATA），后面四科在这里加名字就行。
## 时钟（DepartmentTimeline）、卡片下面那层平面（department_under）、最上面那层平面（department_layer）都从这里读。

## 按原片顺序
const IDS: Array[String] = ["stru", "nrg", "orig", "eco", "scien"]
const DATA_DIR := "res://lab/departments/"
## 本地素材（从原片抠的，只在本地，tools/r4_assets.py 生成）
const ASSETS := "res://assets/local/departments/"
## 只加载指定的科，逗号分隔（如 stru,nrg,orig）。几科并行开发时互不影响，不设就是 IDS
const IDS_ENV := "VT_DEPARTMENTS"


static func load_all() -> Array[Dictionary]:
	var ids: PackedStringArray = PackedStringArray(IDS)
	if OS.has_environment(IDS_ENV):
		ids = OS.get_environment(IDS_ENV).split(",", false)
	var all: Array[Dictionary] = []
	for id in ids:
		var source := load(DATA_DIR + id + ".gd") as GDScript
		var constants := source.get_script_constant_map()
		all.append(constants["DATA"])
	return all
