## 游戏管理器 - 工具类
## 控制方块数量和大小、区块设置、噪声函数
class_name GameManager
extends Node

## 单例实例
static var instance: GameManager

## 区块尺寸配置
const CHUNK_SIZE_X: int = 32
const CHUNK_SIZE_Y: int = 255
const CHUNK_SIZE_Z: int = 32

## 方块尺寸（米）
var block_size: float = 1.0

## 区块加载半径（以区块为单位）
var load_radius: int = 2

## 世界根节点
var world_root: Node3D

## 区块字典
var chunks: Dictionary = {}

## 噪声生成器
var noise_generator: NoiseGenerator

## 玩家节点引用
var player_node: Node3D

## 沙子物理系统
var sand_physics: Node

## 是否初始化
var is_initialized: bool = false

func _ready():
	instance = self

## 初始化游戏管理器
## @param p_world_root: 世界根节点
## @param p_block_size: 方块大小（默认1.0）
## @param p_seed: 噪声种子
## @param p_frequency: 噪声频率
func initialize(
	p_world_root: Node3D,
	p_block_size: float = 1.0,
	p_seed: int = 0,
	p_frequency: float = 0.02
):
	world_root = p_world_root
	block_size = p_block_size
	
	# 创建噪声生成器
	noise_generator = NoiseGenerator.new(p_seed, p_frequency)
	
	# 创建沙子物理系统
	_sand_physics_system()
	
	is_initialized = true

## 设置沙子物理系统
func _sand_physics_system():
	sand_physics = Node.new()
	sand_physics.name = "SandPhysics"
	world_root.add_child(sand_physics)

## 设置方块大小
## @param size: 新的方块尺寸
func set_block_size(size: float):
	block_size = max(0.1, size)

## 设置区块加载半径
## @param radius: 加载半径（区块数）
func set_load_radius(radius: int):
	load_radius = max(1, radius)

## 设置噪声种子
## @param seed: 新的种子
func set_noise_seed(seed: int):
	noise_generator.set_seed(seed)

## 设置噪声频率
## @param frequency: 新的频率
func set_noise_frequency(frequency: float):
	noise_generator.set_frequency(frequency)

## 加载以玩家位置为中心的区块
func load_chunks_around_player():
	# 确保已初始化
	if not is_initialized or not noise_generator:
		return
		
	if not player_node:
		return
		
	var player_pos = player_node.global_position
	var player_chunk_x = int(floor(player_pos.x / block_size / CHUNK_SIZE_X))
	var player_chunk_z = int(floor(player_pos.z / block_size / CHUNK_SIZE_Z))
	
	# 卸载远处的区块
	var chunks_to_unload = []
	for key in chunks.keys():
		var cx = key.x
		var cz = key.y
		var dist = max(abs(cx - player_chunk_x), abs(cz - player_chunk_z))
		if dist > load_radius + 1:
			chunks_to_unload.append(key)
	
	for key in chunks_to_unload:
		_unload_chunk(key)
	
	# 异步加载新区块
	var chunks_to_load = []
	for x in range(player_chunk_x - load_radius, player_chunk_x + load_radius + 1):
		for z in range(player_chunk_z - load_radius, player_chunk_z + load_radius + 1):
			var key = Chunk.get_chunk_key(x, z)
			if not chunks.has(key):
				chunks_to_load.append(Vector2i(x, z))
	
	# 使用call_deferred异步加载
	for i in range(min(chunks_to_load.size(), 1)):  # 每帧最多加载1个区块
		var chunk_pos = chunks_to_load[i]
		call_deferred("_load_chunk", chunk_pos.x, chunk_pos.y)

## 加载指定区块
func _load_chunk(cx: int, cz: int):
	var key = Chunk.get_chunk_key(cx, cz)
	
	# 创建区块节点
	var chunk = Chunk.new()
	chunk.name = "Chunk_%d_%d" % [cx, cz]
	chunk.setup(cx, cz, noise_generator)
	
	# 生成地形
	chunk.generate()
	
	# 添加到世界
	world_root.add_child(chunk)
	chunks[key] = chunk
	
	print("Loaded chunk %d,%d" % [cx, cz])

## 卸载指定区块
func _unload_chunk(key: Vector2i):
	if chunks.has(key):
		var chunk = chunks[key]
		chunk.queue_free()
		chunks.erase(key)

## 设置玩家引用
func set_player(player: Node3D):
	player_node = player

## 获取世界坐标对应的方块数据
## @param world_pos: 世界坐标
## @return Dictionary: {chunk: Chunk, local_pos: Vector3i, block_id: int}
func get_block_at_position(world_pos: Vector3i) -> Dictionary:
	# 计算区块坐标
	var chunk_x: int
	var chunk_z: int
	
	# 处理负坐标
	if world_pos.x >= 0:
		chunk_x = world_pos.x / CHUNK_SIZE_X
	else:
		chunk_x = (world_pos.x + 1) / CHUNK_SIZE_X - 1
	
	if world_pos.z >= 0:
		chunk_z = world_pos.z / CHUNK_SIZE_Z
	else:
		chunk_z = (world_pos.z + 1) / CHUNK_SIZE_Z - 1
	
	# 计算区块内局部坐标
	var local_x = world_pos.x - chunk_x * CHUNK_SIZE_X
	var local_z = world_pos.z - chunk_z * CHUNK_SIZE_Z
	var local_y = clampi(world_pos.y, 0, CHUNK_SIZE_Y - 1)
	
	var key = Chunk.get_chunk_key(chunk_x, chunk_z)
	if chunks.has(key):
		var chunk = chunks[key]
		var block_id = chunk.get_block(local_x, local_y, local_z)
		return {
			"chunk": chunk,
			"local_pos": Vector3i(local_x, local_y, local_z),
			"block_id": block_id
		}
	
	return {"chunk": null, "local_pos": Vector3i.ZERO, "block_id": BlockType.AIR}

## 设置方块
func set_block_at_position(world_pos: Vector3i, block_id: int):
	var result = get_block_at_position(world_pos)
	if result.chunk:
		result.chunk.set_block(
			result.local_pos.x,
			result.local_pos.y,
			result.local_pos.z,
			block_id
		)
		result.chunk._build_mesh()

## 移除方块
func remove_block_at_position(world_pos: Vector3i):
	set_block_at_position(world_pos, BlockType.AIR)

## 获取方块数据
func get_block_data(block_id: int) -> BlockType.BlockData:
	return BlockType.get_block_data(block_id)

## 检查方块是否有碰撞
func has_collision(block_id: int) -> bool:
	return BlockType.get_block_data(block_id).has_collision

## 处理沙子物理更新
func _process_sand_physics(delta: float):
	for key in chunks.keys():
		var chunk = chunks[key]
		chunk.sand_blocks_to_update.clear()
		
		for local_pos in chunk.sand_blocks_to_update.duplicate():
			_update_sand_block(chunk, local_pos)

## 更新单个沙子方块
func _update_sand_block(chunk: Chunk, local_pos: Vector3i):
	var world_pos = chunk.local_to_world(local_pos.x, local_pos.y, local_pos.z)
	var below_pos = Vector3i(world_pos.x, world_pos.y - 1, world_pos.z)
	
	var below_result = get_block_at_position(below_pos)
	var below_block_id = below_result.get("block_id", BlockType.AIR)
	
	# 如果下方是空气，沙子下落
	if below_block_id == BlockType.AIR:
		# 移除当前位置的沙子
		chunk.remove_block(local_pos.x, local_pos.y, local_pos.z)
		
		# 在下方位置放置沙子
		if below_result.chunk:
			below_result.chunk.set_block(
				below_result.local_pos.x,
				below_result.local_pos.y,
				below_result.local_pos.z,
				BlockType.SAND
			)
			below_result.chunk._build_mesh()
		
		# 重建当前区块mesh
		chunk._build_mesh()

## 破坏方块（返回是否成功）
## @param world_pos: 世界坐标
## @param has_tool: 是否有工具
func break_block(world_pos: Vector3i, has_tool: bool = false) -> bool:
	var result = get_block_at_position(world_pos)
	var block_id = result.get("block_id", BlockType.AIR)
	
	if block_id == BlockType.AIR:
		return false
		
	var block_data = BlockType.get_block_data(block_id)
	
	# 检查是否可以破坏
	if not block_data.can_break_without_tool and not has_tool:
		return false  # 需要工具
	
	# 移除方块
	remove_block_at_position(world_pos)
	
	# 如果是沙子，添加物理更新
	if block_id == BlockType.SAND:
		# 沙子会在重力作用下自然下落
		pass
		
	return true

## 放置方块
## @param world_pos: 世界坐标
## @param block_id: 方块ID
func place_block(world_pos: Vector3i, block_id: int):
	# 检查位置是否已被占用
	var result = get_block_at_position(world_pos)
	if result.get("block_id", BlockType.AIR) != BlockType.AIR:
		return false  # 位置已占用
		
	set_block_at_position(world_pos, block_id)
	return true
