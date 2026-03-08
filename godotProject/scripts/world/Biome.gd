## 生物群系枚举与映射函数
class_name Biome
extends RefCounted

const BlockType = preload("res://scripts/block/BlockType.gd")

## 生物群系类型
enum BiomeType {
	FOREST,      # 森林
	DESERT,      # 沙漠
	PLAINS,      # 平原
	SNOWY_MOUNTAIN, # 雪山
	SWAMP        # 沼泽
}

## 生物群系属性
class BiomeProperties:
	var name: String
	var surface_block: int  # 表面方块ID
	var subsoil_block: int  # 地表下方块ID（通常为泥土）
	var height_multiplier: float  # 地形高度乘数
	var height_offset: float      # 高度偏移
	var tree_density: float       # 树木密度（0-1）
	var cactus_density: float     # 仙人掌密度（0-1）
	var water_level: int          # 水面高度（相对于海平面）
	
	func _init(
		p_name: String,
		p_surface_block: int,
		p_subsoil_block: int,
		p_height_multiplier: float = 1.0,
		p_height_offset: float = 0.0,
		p_tree_density: float = 0.0,
		p_cactus_density: float = 0.0,
		p_water_level: int = 0
	):
		name = p_name
		surface_block = p_surface_block
		subsoil_block = p_subsoil_block
		height_multiplier = p_height_multiplier
		height_offset = p_height_offset
		tree_density = p_tree_density
		cactus_density = p_cactus_density
		water_level = p_water_level

## 获取生物群系属性表
static func get_biome_properties() -> Dictionary:
	var props = {}
	props[BiomeType.FOREST] = BiomeProperties.new(
		"森林",
		BlockType.GRASS,
		BlockType.DIRT,
		1.1,   # 地形稍高
		1.0,
		0.03,  # 3% 树木密度
		0.0,
		0
	)
	props[BiomeType.DESERT] = BiomeProperties.new(
		"沙漠",
		BlockType.SAND,
		BlockType.SAND,  # 沙漠中沙子很深
		0.9,   # 地形较平坦
		-2.0,
		0.0,
		0.01,  # 1% 仙人掌密度
		0
	)
	props[BiomeType.PLAINS] = BiomeProperties.new(
		"平原",
		BlockType.GRASS,
		BlockType.DIRT,
		1.0,
		0.0,
		0.005,  # 0.5% 树木密度
		0.0,
		0
	)
	props[BiomeType.SNOWY_MOUNTAIN] = BiomeProperties.new(
		"雪山",
		BlockType.SNOW,
		BlockType.STONE,  # 雪山下是石头
		1.3,   # 地形较高
		5.0,
		0.0,
		0.0,
		0
	)
	props[BiomeType.SWAMP] = BiomeProperties.new(
		"沼泽",
		BlockType.GRASS,
		BlockType.DIRT,
		1.0,   # 地形较低
		-1.0,
		0.02,  # 2% 树木密度（沼泽树）
		0.0,
		2      # 水面略高于地表
	)
	return props

## 根据温度/湿度值确定生物群系
## @param temperature 温度值 (-1 到 1)
## @param humidity 湿度值 (-1 到 1)
## @return BiomeType
static func get_biome_from_temperature_humidity(temperature: float, humidity: float) -> int:
	# 将温度/湿度归一化到 [0,1] 范围
	var t = (temperature + 1.0) * 0.5
	var h = (humidity + 1.0) * 0.5
	
	# 基于经典 Whittaker 生物群系图的简单映射
	if t < 0.2:
		# 低温区域
		if h > 0.5:
			return BiomeType.SNOWY_MOUNTAIN
		else:
			return BiomeType.PLAINS
	elif t < 0.5:
		# 中温区域
		if h > 0.7:
			return BiomeType.SWAMP
		elif h > 0.3:
			return BiomeType.FOREST
		else:
			return BiomeType.PLAINS
	else:
		# 高温区域
		if h > 0.4:
			return BiomeType.FOREST
		elif h > 0.1:
			return BiomeType.PLAINS
		else:
			return BiomeType.DESERT

## 获取生物群系间的过渡权重（用于平滑混合）
## @param temperature 温度值
## @param humidity 湿度值
## @param biome 主要生物群系
## @return 权重值 (0-1)，表示该生物群系的主导程度
static func get_biome_weight(temperature: float, humidity: float, biome: int) -> float:
	# 简化实现：计算到生物群系中心点的距离
	# 每个生物群系在温度/湿度空间中有个理想中心
	var center_t = 0.0
	var center_h = 0.0
	match biome:
		BiomeType.FOREST:
			center_t = 0.3
			center_h = 0.6
		BiomeType.DESERT:
			center_t = 0.8
			center_h = 0.2
		BiomeType.PLAINS:
			center_t = 0.4
			center_h = 0.4
		BiomeType.SNOWY_MOUNTAIN:
			center_t = 0.1
			center_h = 0.3
		BiomeType.SWAMP:
			center_t = 0.3
			center_h = 0.8
	
	# 将温度/湿度归一化
	var t = (temperature + 1.0) * 0.5
	var h = (humidity + 1.0) * 0.5
	
	# 计算欧几里得距离
	var distance = sqrt(pow(t - center_t, 2) + pow(h - center_h, 2))
	# 距离越大，权重越小
	var weight = max(0.0, 1.0 - distance * 2.0)  # 缩放因子可调整
	return weight

## 获取相邻生物群系（用于过渡）
static func get_nearest_biomes(temperature: float, humidity: float) -> Array:
	# 返回按权重排序的生物群系列表
	var biomes = [BiomeType.FOREST, BiomeType.DESERT, BiomeType.PLAINS, BiomeType.SNOWY_MOUNTAIN, BiomeType.SWAMP]
	var weights = []
	for biome in biomes:
		var w = get_biome_weight(temperature, humidity, biome)
		weights.append({"biome": biome, "weight": w})
	
	weights.sort_custom(func(a, b): return a.weight > b.weight)
	var result = []
	for item in weights:
		if item.weight > 0:
			result.append(item.biome)
	return result

## 根据生物群系调整地形高度
## @param base_height: 基础高度（来自噪声）
## @param biome: 生物群系类型
## @return 调整后的高度
static func adjust_height_by_biome(base_height: int, biome: int) -> int:
	var props = get_biome_properties()
	if props.has(biome):
		var prop = props[biome]
		var adjusted = float(base_height) * prop.height_multiplier + prop.height_offset
		return int(adjusted)
	return base_height

## 获取生物群系的表面方块ID
## @param biome: 生物群系类型
## @return 方块ID
static func get_surface_block(biome: int) -> int:
	var props = get_biome_properties()
	if props.has(biome):
		return props[biome].surface_block
	return BlockType.GRASS  # 默认草方块

## 获取生物群系的地下方块ID
static func get_subsoil_block(biome: int) -> int:
	var props = get_biome_properties()
	if props.has(biome):
		return props[biome].subsoil_block
	return BlockType.DIRT  # 默认泥土