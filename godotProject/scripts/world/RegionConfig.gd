## 区域配置
## 整个地图由9个区域组成，每个区域是9x9的区块
class_name RegionConfig
extends RefCounted

## 区域大小
const REGION_SIZE: int = 9  # 9x9区块
const TOTAL_REGIONS: int = 9  # 9个区域

## 地形类型（与NoiseGenerator.TerrainType保持一致）
enum TerrainType {
	PLAIN,      # 平原
	HILL,       # 丘陵
	MOUNTAIN,   # 高山
	OCEAN       # 海洋
}

## 区域索引 (0-8)
## 布局:
## 0 | 1 | 2
## 3 | 4 | 5
## 6 | 7 | 8

## 区域范围配置 (起始区块坐标, 结束区块坐标)
class Region:
	var start_x: int  # 起始X区块
	var end_x: int    # 结束X区块 (不含)
	var start_z: int  # 起始Z区块
	var end_z: int    # 结束Z区块 (不含)
	var region_index: int  # 区域索引
	var terrain_type: TerrainType  # 地形类型

	func _init(p_start_x: int, p_end_x: int, p_start_z: int, p_end_z: int, p_index: int, p_terrain_type: TerrainType = TerrainType.PLAIN):
		start_x = p_start_x
		end_x = p_end_x
		start_z = p_start_z
		end_z = p_end_z
		region_index = p_index
		terrain_type = p_terrain_type

	## 检查区块是否属于此区域
	func contains_chunk(cx: int, cz: int) -> bool:
		return cx >= start_x and cx < end_x and cz >= start_z and cz < end_z

	## 获取区域的中心区块坐标
	func get_center() -> Vector2:
		return Vector2((start_x + end_x) / 2.0, (start_z + end_z) / 2.0)

	## 计算从某点到区域中心的距离（区块数）
	func distance_to(cx: int, cz: int) -> float:
		var center = get_center()
		var dx = cx - center.x
		var dz = cz - center.y
		return sqrt(dx * dx + dz * dz)

var regions: Array[Region] = []

func _init():
	_generate_regions()

func _generate_regions():
	regions.clear()
	# 生成9个区域，每个区域9x9区块
	# 区域0: -36 ~ -28
	# 区域1: -28 ~ -20
	# ...
	# 整个地图: -36 ~ 36 (72x72区块)

	var region_width = REGION_SIZE  # 9
	var offset = -((TOTAL_REGIONS / 2) * region_width + region_width / 2)  # -36

	for r in range(TOTAL_REGIONS):
		var row = r / 3  # 0, 1, 2
		var col = r % 3  # 0, 1, 2

		var start_x = offset + col * region_width
		var start_z = offset + row * region_width
		
		# 根据区域索引分配地形类型
		var terrain: TerrainType
		if r == 4:
			terrain = TerrainType.PLAIN  # 中心区域为平原
		elif r == 0 or r == 2 or r == 6 or r == 8:
			terrain = TerrainType.MOUNTAIN  # 角落区域为高山
		elif r == 1 or r == 7:
			terrain = TerrainType.OCEAN  # 顶部中间和底部中间为海洋
		else:
			terrain = TerrainType.HILL  # 其余边缘区域为丘陵

		regions.append(Region.new(
			start_x, start_x + region_width,
			start_z, start_z + region_width,
			r,
			terrain
		))

## 根据区块坐标获取区域索引
func get_region_index(cx: int, cz: int) -> int:
	for i in range(regions.size()):
		if regions[i].contains_chunk(cx, cz):
			return i
	return -1

## 获取最近的区域索引
func get_nearest_region(cx: int, cz: int) -> int:
	var nearest_idx = -1
	var nearest_dist = INF

	for i in range(regions.size()):
		var dist = regions[i].distance_to(cx, cz)
		if dist < nearest_dist:
			nearest_dist = dist
			nearest_idx = i

	return nearest_idx

## 获取最近的N个区域
func get_nearest_regions(cx: int, cz: int, count: int) -> Array[int]:
	var region_distances: Array = []

	for i in range(regions.size()):
		var dist = regions[i].distance_to(cx, cz)
		region_distances.append({"index": i, "distance": dist})

	region_distances.sort_custom(func(a, b): return a.distance < b.distance)

	var result: Array[int] = []
	for i in range(min(count, region_distances.size())):
		result.append(region_distances[i].index)

	return result

## 获取区域内的所有区块坐标
func get_chunks_in_region(region_index: int) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	if region_index < 0 or region_index >= regions.size():
		return result

	var region = regions[region_index]
	for x in range(region.start_x, region.end_x):
		for z in range(region.start_z, region.end_z):
			result.append(Vector2i(x, z))

	return result

## 检查区块是否需要加载（根据玩家位置）
func should_load_chunk(player_cx: int, player_cz: int, cx: int, cz: int, load_distance: int) -> bool:
	var dx = abs(cx - player_cx)
	var dz = abs(cz - player_cz)
	return dx <= load_distance and dz <= load_distance

## 获取玩家应该加载的区块列表
func get_chunks_to_load(player_cx: int, player_cz: int, load_radius: int) -> Array[Vector2i]:
	var result: Array[Vector2i] = []

	# 加载玩家周围 radius 范围内的区块
	for x in range(player_cx - load_radius, player_cx + load_radius + 1):
		for z in range(player_cz - load_radius, player_cz + load_radius + 1):
			result.append(Vector2i(x, z))

	return result
