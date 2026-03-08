## 噪声地形生成器
class_name NoiseGenerator
extends RefCounted

## 噪声类型
enum NoiseType {
	FBM,      # 分形布朗运动
	PERLIN,   # Perlin噪声
	SIMPLEX   # Simplex噪声
}

## 地形类型
enum TerrainType {
	PLAIN,      # 平原
	HILL,       # 丘陵
	MOUNTAIN,   # 高山
	OCEAN       # 海洋
}

var noise: FastNoiseLite
var temperature_noise: FastNoiseLite
var humidity_noise: FastNoiseLite
var noise_type: NoiseType = NoiseType.FBM
var seed_value: int = 0
var frequency: float = 0.003  # 降低频率，让地貌更大更开阔（原来是0.02）
var fractal_octaves: int = 4
var fractal_lacunarity: float = 2.0
var fractal_gain: float = 0.5

func _init(
	p_seed: int = 0,
	p_frequency: float = 0.003,  # 默认频率0.003，地貌会大很多
	p_noise_type: NoiseType = NoiseType.FBM
):
	seed_value = p_seed
	frequency = p_frequency
	noise_type = p_noise_type
	_setup_noise()

func _setup_noise():
	noise = FastNoiseLite.new()
	noise.seed = seed_value
	noise.noise_type = FastNoiseLite.TYPE_PERLIN
	noise.frequency = frequency
	noise.fractal_octaves = fractal_octaves
	noise.fractal_lacunarity = fractal_lacunarity
	noise.fractal_gain = fractal_gain
	
	# 初始化温度噪声
	temperature_noise = FastNoiseLite.new()
	temperature_noise.seed = seed_value + 1
	temperature_noise.noise_type = FastNoiseLite.TYPE_PERLIN
	temperature_noise.frequency = frequency * 0.5
	temperature_noise.fractal_octaves = fractal_octaves
	temperature_noise.fractal_lacunarity = fractal_lacunarity
	temperature_noise.fractal_gain = fractal_gain
	
	# 初始化湿度噪声
	humidity_noise = FastNoiseLite.new()
	humidity_noise.seed = seed_value + 2
	humidity_noise.noise_type = FastNoiseLite.TYPE_PERLIN
	humidity_noise.frequency = frequency * 0.5
	humidity_noise.fractal_octaves = fractal_octaves
	humidity_noise.fractal_lacunarity = fractal_lacunarity
	humidity_noise.fractal_gain = fractal_gain

## 设置种子
func set_seed(new_seed: int):
	seed_value = new_seed
	noise.seed = seed_value
	if temperature_noise:
		temperature_noise.seed = seed_value + 1
	if humidity_noise:
		humidity_noise.seed = seed_value + 2

## 设置频率
func set_frequency(freq: float):
	frequency = freq
	noise.frequency = frequency
	if temperature_noise:
		temperature_noise.frequency = frequency * 0.5
	if humidity_noise:
		humidity_noise.frequency = frequency * 0.5

## 获取2D噪声值 (-1 到 1)
func get_noise_2d(x: float, z: float) -> float:
	return noise.get_noise_2d(x, z)

## 获取3D噪声值 (-1 到 1)
func get_noise_3d(x: float, y: float, z: float) -> float:
	return noise.get_noise_3d(x, y, z)

## 获取温度值 (-1 到 1)
func get_temperature(x: float, z: float) -> float:
	return temperature_noise.get_noise_2d(x, z)

## 获取湿度值 (-1 到 1)
func get_humidity(x: float, z: float) -> float:
	return humidity_noise.get_noise_2d(x, z)

## 获取地形高度
## @param x: 世界X坐标
## @param z: 世界Z坐标
## @param sea_level: 海平面高度
## @param terrain_height: 地形高度范围
func get_terrain_height(x: int, z: int, sea_level: int = 20, terrain_height: int = 16, terrain_type: TerrainType = TerrainType.PLAIN) -> int:
	# 根据地形类型调整海平面和高度范围
	match terrain_type:
		TerrainType.PLAIN:
			sea_level = 64
			terrain_height = 24
		TerrainType.HILL:
			sea_level = 56
			terrain_height = 64
		TerrainType.MOUNTAIN:
			sea_level = 32
			terrain_height = 128
		TerrainType.OCEAN:
			sea_level = 48  # 降低海平面，让海洋更浅
			terrain_height = 16
	
	# 注意：noise已经设置了frequency，不需要再乘
	var noise_val = get_noise_2d(float(x), float(z))
	# 将噪声值从 [-1, 1] 映射到 [0, terrain_height]
	var height = int((noise_val + 1.0) * 0.5 * terrain_height)
	return height + sea_level - terrain_height / 2

## 生成方块类型
## @param x: 方块X坐标
## @param y: 方块Y坐标  
## @param z: 方块Z坐标
## @param surface_height: 表面高度
func get_block_type(x: int, y: int, z: int, surface_height: int) -> int:
	var block_type = BlockType.AIR
	
	# y <= surface_height 表示从地面到表面都生成方块
	if y <= surface_height:
		# 基岩层 - 只有最底层(y=0)生成基岩
		if y == 0:
			block_type = BlockType.BEDROCK
		# 表面层 - 草方块（只有最顶层）
		elif y == surface_height:
			block_type = BlockType.GRASS
		# 地表层 - 泥土（表面下3层）
		elif y >= surface_height - 3:
			block_type = BlockType.DIRT
		# 深层 - 石头
		else:
			block_type = BlockType.STONE
		
		# 使用3D噪声在地下生成沙子和砂砾变化
		if y < surface_height - 5 and y > 1:
			var ore_noise = get_noise_3d(float(x) * 0.1, float(y) * 0.1, float(z) * 0.1)
			if ore_noise > 0.5:
				block_type = BlockType.SAND
			elif ore_noise > 0.3:
				block_type = BlockType.GRAVEL
			
	return block_type
