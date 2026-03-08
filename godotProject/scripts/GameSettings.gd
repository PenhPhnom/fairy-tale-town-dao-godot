## 游戏设置管理器
extends RefCounted

## 渲染距离预设
enum RenderDistance {
	VERY_SHORT = 2,  # 5x5 = 25 chunks
	SHORT = 3,       # 7x7 = 49 chunks
	MEDIUM = 4,      # 9x9 = 81 chunks
	FAR = 5,         # 11x11 = 121 chunks
	VERY_FAR = 6,    # 13x13 = 169 chunks
	EXTRA_FAR = 12,  # 25x25 = 625 chunks (~6倍)
	ULTRA_FAR = 15   # 31x31 = 961 chunks (~10倍)
}

## 渲染距离名称
const RENDER_DISTANCE_NAMES = {
	RenderDistance.VERY_SHORT: "极近 (2)",
	RenderDistance.SHORT: "近 (3)",
	RenderDistance.MEDIUM: "中 (4)",
	RenderDistance.FAR: "远 (5)",
	RenderDistance.VERY_FAR: "极远 (6)",
	RenderDistance.EXTRA_FAR: "超大 (12)",
	RenderDistance.ULTRA_FAR: "超大2 (15)"
}

## 单例
static var instance: RefCounted

## 当前设置
var render_distance: int = RenderDistance.EXTRA_FAR  # 默认超大（12），约6倍地形
var max_chunks_per_frame: int = 1  # 每帧最大加载区块数（默认1更流畅）
var enable_lod: bool = true  # 是否启用LOD
var enable_shadows: bool = true  # 是否启用阴影
var enable_threaded_loading: bool = true  # 是否启用线程加载

func _init():
	instance = self

## 获取渲染距离显示名称
func get_render_distance_name() -> String:
	return RENDER_DISTANCE_NAMES.get(render_distance, "未知")

## 设置渲染距离
func set_render_distance(distance: int):
	render_distance = clampi(distance, RenderDistance.VERY_SHORT, RenderDistance.ULTRA_FAR)
	print("渲染距离设置为: ", get_render_distance_name())

## 增加渲染距离
func increase_render_distance():
	if render_distance < RenderDistance.VERY_FAR:
		render_distance += 1
		print("渲染距离: ", get_render_distance_name())

## 减少渲染距离
func decrease_render_distance():
	if render_distance > RenderDistance.VERY_SHORT:
		render_distance -= 1
		print("渲染距离: ", get_render_distance_name())

## 获取预计加载区块数量
func get_estimated_chunk_count() -> int:
	var radius = render_distance
	return (radius * 2 + 1) * (radius * 2 + 1)

## 保存设置到文件
func save_settings():
	var config = ConfigFile.new()
	config.set_value("performance", "render_distance", render_distance)
	config.set_value("performance", "max_chunks_per_frame", max_chunks_per_frame)
	config.set_value("performance", "enable_threaded_loading", enable_threaded_loading)
	config.set_value("graphics", "enable_lod", enable_lod)
	config.set_value("graphics", "enable_shadows", enable_shadows)
	config.save("user://settings.cfg")

## 加载设置
func load_settings():
	var config = ConfigFile.new()
	if config.load("user://settings.cfg") == OK:
		render_distance = config.get_value("performance", "render_distance", RenderDistance.VERY_SHORT)
		max_chunks_per_frame = config.get_value("performance", "max_chunks_per_frame", 1)
		enable_threaded_loading = config.get_value("performance", "enable_threaded_loading", true)
		enable_lod = config.get_value("graphics", "enable_lod", true)
		enable_shadows = config.get_value("graphics", "enable_shadows", true)
