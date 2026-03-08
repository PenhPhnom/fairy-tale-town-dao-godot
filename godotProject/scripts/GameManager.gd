## 游戏管理器 - 工具类
## 控制方块数量和大小、区块设置、噪声函数
class_name GameManager
extends Node

## 单例实例
static var instance: GameManager

## 区块尺寸配置（与Minecraft类似）
const CHUNK_SIZE_X: int = 16
const CHUNK_SIZE_Y: int = 256
const CHUNK_SIZE_Z: int = 16

## 方块尺寸（米）
var block_size: float = 1.0

## 游戏设置（动态加载）
var game_settings: RefCounted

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

## 异步加载队列
var pending_chunks: Array[Vector2i] = []
var is_async_loading: bool = false

## 上次加载的玩家位置（用于检测移动）
var last_player_chunk: Vector2i = Vector2i.ZERO

func _ready():
	instance = self
	# 初始化游戏设置
	var GameSettingsScript = load("res://scripts/GameSettings.gd")
	game_settings = GameSettingsScript.new()
	game_settings.load_settings()
	print("GameManager initialized - chunk size: 16x256x16, render distance: ", game_settings.get_render_distance_name())
	
	# 测试：在出生点上方放置一个泥土方块
	call_deferred("_add_test_block")

## 测试：在出生点上方放置一个泥土方块
func _add_test_block():
	var test_pos = Vector3i(0, 100, 0)
	set_block_at_position(test_pos, BlockType.DIRT)
	print("测试方块已放置于 ", test_pos)

## 初始化游戏管理器
## @param p_world_root: 世界根节点
## @param p_block_size: 方块大小（默认1.0）
## @param p_seed: 噪声种子
## @param p_frequency: 噪声频率
func initialize(
	p_world_root: Node3D,
	p_block_size: float = 1.0,
	p_seed: int = 0,
	p_frequency: float = 0.003  # 降低频率，地貌会大6-7倍（原来是0.02）
):
	world_root = p_world_root
	block_size = p_block_size

	# 创建噪声生成器
	noise_generator = NoiseGenerator.new(p_seed, p_frequency)

	# 创建沙子物理系统
	_sand_physics_system()

	is_initialized = true

	print("GameManager initialized - chunk size: 16x256x16, render distance: ", game_settings.get_render_distance_name())
	# 加载保存的标记
	load_markers()
	# 加载修改过的方块
	load_modified_blocks()

## 设置沙子物理系统
func _sand_physics_system():
	sand_physics = Node.new()
	sand_physics.name = "SandPhysics"
	world_root.add_child(sand_physics)

## 设置方块大小
## @param size: 新的方块尺寸
func set_block_size(size: float):
	block_size = max(0.1, size)

## 设置区块加载半径（已废弃，使用GameSettings）
func set_load_radius(radius: int):
	if game_settings:
		game_settings.set_render_distance(radius)

## 重新加载区块（设置更改后调用）
func reload_chunks():
	# 不立即清除所有区块，而是重置状态让系统自然更新
	last_player_chunk = Vector2i.ZERO  # 强制重新计算需要加载的区块
	print("渲染距离已更改，将渐进式更新区块")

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
	
	# 从设置获取渲染距离
	var load_radius = game_settings.render_distance if game_settings else 3
	# 卸载距离比加载距离多1
	var unload_radius = load_radius + 1

	var player_pos = player_node.global_position
	var player_chunk_x = int(floor(player_pos.x / block_size / CHUNK_SIZE_X))
	var player_chunk_z = int(floor(player_pos.z / block_size / CHUNK_SIZE_Z))

	# 检查是否需要重新加载（玩家移动到新区块时）
	var current_player_chunk = Vector2i(player_chunk_x, player_chunk_z)
	if current_player_chunk == last_player_chunk:
		return

	last_player_chunk = current_player_chunk

	# 计算需要加载的区块
	var chunks_to_load: Array[Vector2i] = []
	var chunks_to_unload: Array[Vector2i] = []

	# 标记当前应该存在的区块（加载范围）
	var should_exist: Dictionary = {}

	for x in range(player_chunk_x - load_radius, player_chunk_x + load_radius + 1):
		for z in range(player_chunk_z - load_radius, player_chunk_z + load_radius + 1):
			var key = Chunk.get_chunk_key(x, z)
			should_exist[key] = true
			if not chunks.has(key):
				chunks_to_load.append(Vector2i(x, z))

	# 找出需要卸载的区块（超出卸载范围才卸载）
	for key in chunks.keys():
		var chunk = chunks[key]
		var dx = abs(chunk.chunk_x - player_chunk_x)
		var dz = abs(chunk.chunk_z - player_chunk_z)
		# 只有超出卸载距离才卸载
		if dx > unload_radius or dz > unload_radius:
			chunks_to_unload.append(key)

	# 按距离排序（优先加载近的区块）
	chunks_to_load.sort_custom(func(a, b): 
		return a.distance_squared_to(current_player_chunk) < b.distance_squared_to(current_player_chunk))

	# 添加到加载队列
	for chunk_pos in chunks_to_load:
		_add_chunk_to_queue(chunk_pos.x, chunk_pos.y)

	# 卸载远处区块
	for key in chunks_to_unload:
		_unload_chunk(key)
	
	# 启动异步加载（如果需要）
	if chunks_to_load.size() > 0:
		_start_async_loading()

func _start_async_loading():
	if is_async_loading:
		return
	is_async_loading = true
	_async_load_next_chunk()

func _async_load_next_chunk():
	# 找到最近的需要加载的区块
	var player_pos = player_node.global_position if player_node else Vector3.ZERO
	var player_chunk = Vector2i(
		int(floor(player_pos.x / block_size / CHUNK_SIZE_X)),
		int(floor(player_pos.z / block_size / CHUNK_SIZE_Z))
	)
	
	# 从pending_chunks中找到最近的
	var closest_chunk = Vector2i.ZERO
	var closest_dist = INF
	
	for pos in pending_chunks:
		var dist = pos.distance_squared_to(player_chunk)
		if dist < closest_dist:
			closest_dist = dist
			closest_chunk = pos
	
	if pending_chunks.has(closest_chunk):
		pending_chunks.erase(closest_chunk)
		await load_chunk_async(closest_chunk.x, closest_chunk.y)
	
	# 继续加载（每帧加载1个）
	if pending_chunks.size() > 0:
		await get_tree().process_frame
		_async_load_next_chunk()
	else:
		is_async_loading = false

## 添加区块到加载队列
func _add_chunk_to_queue(cx: int, cz: int):
	var key = Chunk.get_chunk_key(cx, cz)
	if chunks.has(key):
		return
	
	var chunk_pos = Vector2i(cx, cz)
	
	# 添加到待加载队列
	if not pending_chunks.has(chunk_pos):
		pending_chunks.append(chunk_pos)

## 清理（退出时调用）
func _exit_tree():
	pass

## 同步加载区块（用于初始化）
func load_chunk_sync(cx: int, cz: int):
	var key = Chunk.get_chunk_key(cx, cz)

	if chunks.has(key):
		return

	# 创建区块节点
	var chunk = Chunk.new()
	chunk.name = "Chunk_%d_%d" % [cx, cz]
	chunk.setup(cx, cz, noise_generator)

	# 先添加到场景树
	world_root.add_child(chunk)
	
	# 然后生成地形和碰撞体
	chunk.generate()

	chunks[key] = chunk
	
	# 在该区块中放置标记方块（如果存在）
	for marker_pos in marker_positions:
		var marker_chunk_x = marker_pos.x / CHUNK_SIZE_X
		var marker_chunk_z = marker_pos.z / CHUNK_SIZE_Z
		# 处理负坐标
		if marker_pos.x < 0:
			marker_chunk_x = (marker_pos.x + 1) / CHUNK_SIZE_X - 1
		if marker_pos.z < 0:
			marker_chunk_z = (marker_pos.z + 1) / CHUNK_SIZE_Z - 1
		if marker_chunk_x == cx and marker_chunk_z == cz:
			place_block(marker_pos, BlockType.MARKER)
	
	# 在该区块中放置修改过的方块（如果存在）
	var chunk_key = Chunk.get_chunk_key(cx, cz)
	if modified_blocks_by_chunk.has(chunk_key):
		var chunk_modified = modified_blocks_by_chunk[chunk_key]
		for local_pos in chunk_modified:
			var block_id = chunk_modified[local_pos]
			chunk.set_block(local_pos.x, local_pos.y, local_pos.z, block_id)
		# 批量重建一次
		chunk.needs_rebuild = true
		chunk._build_mesh()
		chunk._build_collision()

## 异步加载区块（协程）
func load_chunk_async(cx: int, cz: int):
	var key = Chunk.get_chunk_key(cx, cz)
	if chunks.has(key):
		return
	
	# 创建区块节点
	var chunk = Chunk.new()
	chunk.name = "Chunk_%d_%d" % [cx, cz]
	chunk.setup(cx, cz, noise_generator)
	
	# 先添加到场景树
	world_root.add_child(chunk)
	
	# 异步生成地形和装饰
	await chunk.generate_async()
	
	chunks[key] = chunk
	
	# 在该区块中放置标记方块（如果存在）
	for marker_pos in marker_positions:
		var marker_chunk_x = marker_pos.x / CHUNK_SIZE_X
		var marker_chunk_z = marker_pos.z / CHUNK_SIZE_Z
		# 处理负坐标
		if marker_pos.x < 0:
			marker_chunk_x = (marker_pos.x + 1) / CHUNK_SIZE_X - 1
		if marker_pos.z < 0:
			marker_chunk_z = (marker_pos.z + 1) / CHUNK_SIZE_Z - 1
		if marker_chunk_x == cx and marker_chunk_z == cz:
			place_block(marker_pos, BlockType.MARKER)
	
	# 在该区块中放置修改过的方块（如果存在）
	var chunk_key = Chunk.get_chunk_key(cx, cz)
	if modified_blocks_by_chunk.has(chunk_key):
		var chunk_modified = modified_blocks_by_chunk[chunk_key]
		for local_pos in chunk_modified:
			var block_id = chunk_modified[local_pos]
			chunk.set_block(local_pos.x, local_pos.y, local_pos.z, block_id)
		# 批量重建一次
		chunk.needs_rebuild = true
		chunk._build_mesh()
		chunk._build_collision()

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
		# 强制重建mesh和碰撞体
		result.chunk.needs_rebuild = true
		result.chunk._build_mesh()
		result.chunk._build_collision()
		
		# 同时更新相邻区块（因为方块可能影响相邻区块的暴露面）
		var directions = [
			Vector3i(1, 0, 0),
			Vector3i(-1, 0, 0),
			Vector3i(0, 1, 0),
			Vector3i(0, -1, 0),
			Vector3i(0, 0, 1),
			Vector3i(0, 0, -1)
		]
		for dir in directions:
			var neighbor_pos = world_pos + dir
			var neighbor_result = get_block_at_position(neighbor_pos)
			if neighbor_result.chunk and neighbor_result.chunk != result.chunk:
				neighbor_result.chunk.needs_rebuild = true
				neighbor_result.chunk._build_mesh()
				neighbor_result.chunk._build_collision()

## 移除方块
func remove_block_at_position(world_pos: Vector3i):
	modified_blocks[world_pos] = BlockType.AIR
	# 更新按区块分组的字典
	var chunk_x: int
	var chunk_z: int
	if world_pos.x >= 0:
		chunk_x = world_pos.x / CHUNK_SIZE_X
	else:
		chunk_x = (world_pos.x + 1) / CHUNK_SIZE_X - 1
	if world_pos.z >= 0:
		chunk_z = world_pos.z / CHUNK_SIZE_Z
	else:
		chunk_z = (world_pos.z + 1) / CHUNK_SIZE_Z - 1
	var chunk_key = Chunk.get_chunk_key(chunk_x, chunk_z)
	var local_x = world_pos.x - chunk_x * CHUNK_SIZE_X
	var local_z = world_pos.z - chunk_z * CHUNK_SIZE_Z
	var local_pos = Vector3i(local_x, world_pos.y, local_z)
	if not modified_blocks_by_chunk.has(chunk_key):
		modified_blocks_by_chunk[chunk_key] = {}
	modified_blocks_by_chunk[chunk_key][local_pos] = BlockType.AIR
	
	save_modified_blocks()
	set_block_at_position(world_pos, BlockType.AIR)

## 检查方块是否有碰撞
func has_collision(block_id: int) -> bool:
	return BlockType.has_collision(block_id)

## 定期检查区块加载（每帧调用）
var _frame_counter: int = 0
var _last_collision_update_pos: Vector3 = Vector3.ZERO

func _process(_delta: float):
	_frame_counter += 1
	
	# 每45帧检查一次区块加载
	if _frame_counter % 45 == 0:
		load_chunks_around_player()
	
	# 每10帧处理重力方块
	if _frame_counter % 10 == 0:
		_process_gravity_physics()
	
	# 玩家移动超过4格时更新碰撞
	if player_node:
		var player_pos = player_node.global_position
		if _last_collision_update_pos.distance_to(player_pos) > 4.0:
			_last_collision_update_pos = player_pos
			_update_collision_around_player()

## 更新玩家周围的碰撞
func _update_collision_around_player():
	if not player_node:
		return
	
	var player_pos = player_node.global_position
	var player_chunk_x = int(floor(player_pos.x / block_size / CHUNK_SIZE_X))
	var player_chunk_z = int(floor(player_pos.z / block_size / CHUNK_SIZE_Z))
	
	# 更新玩家所在区块及相邻区块的碰撞
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			var key = Chunk.get_chunk_key(player_chunk_x + dx, player_chunk_z + dz)
			if chunks.has(key):
				chunks[key]._build_collision()

## 处理重力方块物理更新
func _process_gravity_physics():
	# 收集所有需要检查的重力方块
	var blocks_to_check: Array = []
	
	for key in chunks.keys():
		var chunk = chunks[key]
		for local_pos in chunk.sand_blocks_to_update:
			blocks_to_check.append({
				"chunk": chunk,
				"local_pos": local_pos
			})
		chunk.sand_blocks_to_update.clear()
	
	# 处理每个重力方块
	for block_info in blocks_to_check:
		_fall_gravity_block(block_info.chunk, block_info.local_pos)

## 处理单个重力方块下落
func _fall_gravity_block(chunk: Chunk, local_pos: Vector3i):
	# 获取当前方块类型
	var block_id = chunk.get_block(local_pos.x, local_pos.y, local_pos.z)
	
	# 检查是否是重力方块
	if not BlockType.is_gravity_affected(block_id):
		return
	
	var world_pos = chunk.local_to_world(local_pos.x, local_pos.y, local_pos.z)
	var below_pos = Vector3i(world_pos.x, world_pos.y - 1, world_pos.z)
	
	var below_result = get_block_at_position(below_pos)
	var below_block_id = below_result.get("block_id", BlockType.AIR)
	
	# 如果下方是空气，方块下落
	if below_block_id == BlockType.AIR:
		# 移除当前位置的方块
		chunk.set_block(local_pos.x, local_pos.y, local_pos.z, BlockType.AIR)
		chunk._build_mesh()
		chunk._build_collision()
		
		# 在下方位置放置方块
		if below_result.chunk:
			below_result.chunk.set_block(
				below_result.local_pos.x,
				below_result.local_pos.y,
				below_result.local_pos.z,
				block_id
			)
			below_result.chunk._build_mesh()
			below_result.chunk._build_collision()
			
			# 继续检查是否需要继续下落
			below_result.chunk.sand_blocks_to_update.append(below_result.local_pos)

## 破坏方块（返回是否成功）
## @param world_pos: 世界坐标
## @param has_tool: 是否有工具
func break_block(world_pos: Vector3i, has_tool: bool = false) -> bool:
	var result = get_block_at_position(world_pos)
	var block_id = result.get("block_id", BlockType.AIR)
	
	if block_id == BlockType.AIR:
		return false
	
	# 检查是否可以破坏（使用面向对象方式）
	if not BlockType.can_break(block_id):
		return false  # 无法破坏
		
	# 移除方块
	remove_block_at_position(world_pos)
	
	# 检查上方是否有重力方块需要下落
	var above_pos = Vector3i(world_pos.x, world_pos.y + 1, world_pos.z)
	var above_result = get_block_at_position(above_pos)
	var above_block_id = above_result.get("block_id", BlockType.AIR)
	
	if BlockType.is_gravity_affected(above_block_id) and above_result.chunk:
		above_result.chunk.sand_blocks_to_update.append(above_result.local_pos)
	
	# 如果破坏的是标记方块，从列表中移除
	if block_id == BlockType.MARKER:
		remove_marker(world_pos)
		
	return true

## === 地图标记系统 ===

## 标记方块列表
var marker_positions: Array[Vector3i] = []

## 修改过的方块记录（世界坐标 -> 方块ID，0表示空气）
var modified_blocks: Dictionary = {}
## 按区块分组的修改方块（区块坐标 -> 局部坐标 -> 方块ID）
var modified_blocks_by_chunk: Dictionary = {}

## 在指定位置放置标记方块
func place_marker(world_pos: Vector3i) -> bool:
	# 检查是否已有标记
	for pos in marker_positions:
		if pos == world_pos:
			return false  # 已存在
	# 放置紫色方块（已禁用）
	# if place_block(world_pos, BlockType.MARKER):
	marker_positions.append(world_pos)
	save_markers()
	return true
	return false

## 移除标记方块
func remove_marker(world_pos: Vector3i) -> bool:
	for i in range(marker_positions.size()):
		if marker_positions[i] == world_pos:
			marker_positions.remove_at(i)
			# remove_block_at_position(world_pos)  # 紫色方块已禁用
			save_markers()
			return true
	return false

## 保存标记到文件
func save_markers():
	var config = ConfigFile.new()
	for i in range(marker_positions.size()):
		var pos = marker_positions[i]
		config.set_value("markers", "marker_" + str(i), { "x": pos.x, "y": pos.y, "z": pos.z })
	config.save("user://markers.cfg")

## 从文件加载标记
func load_markers():
	marker_positions.clear()
	var config = ConfigFile.new()
	if config.load("user://markers.cfg") == OK:
		var keys = config.get_section_keys("markers")
		for key in keys:
			var dict = config.get_value("markers", key)
			var pos = Vector3i(dict["x"], dict["y"], dict["z"])
			marker_positions.append(pos)
			# 在世界上放置标记方块（确保区块已加载）
			# place_block(pos, BlockType.MARKER)  # 紫色方块已禁用

## 在玩家出生点放置初始标记
func place_spawn_marker():
	var spawn_x = 16
	var spawn_z = 16
	# 找到地面
	for y in range(255, 0, -1):
		var check_pos = Vector3i(spawn_x, y, spawn_z)
		var result = get_block_at_position(check_pos)
		var block_id = result.get("block_id", BlockType.AIR)
		if block_id != BlockType.AIR:
			# 放置标记在该方块上方一格（使其可见）
			var marker_pos = Vector3i(spawn_x, y + 1, spawn_z)
			place_marker(marker_pos)
			print("放置出生点标记在 ", marker_pos)
			return
	print("未找到地面，无法放置出生点标记")

## 保存修改过的方块
func save_modified_blocks():
	var config = ConfigFile.new()
	for world_pos in modified_blocks:
		var key = "%d,%d,%d" % [world_pos.x, world_pos.y, world_pos.z]
		config.set_value("modified_blocks", key, modified_blocks[world_pos])
	config.save("user://modified_blocks.cfg")

## 加载修改过的方块
func load_modified_blocks():
	modified_blocks.clear()
	modified_blocks_by_chunk.clear()
	var config = ConfigFile.new()
	if config.load("user://modified_blocks.cfg") == OK:
		var keys = config.get_section_keys("modified_blocks")
		for key in keys:
			var block_id = config.get_value("modified_blocks", key)
			var parts = key.split(",")
			if parts.size() == 3:
				var world_pos = Vector3i(int(parts[0]), int(parts[1]), int(parts[2]))
				modified_blocks[world_pos] = block_id
				# 添加到按区块分组的字典
				var chunk_x: int
				var chunk_z: int
				if world_pos.x >= 0:
					chunk_x = world_pos.x / CHUNK_SIZE_X
				else:
					chunk_x = (world_pos.x + 1) / CHUNK_SIZE_X - 1
				if world_pos.z >= 0:
					chunk_z = world_pos.z / CHUNK_SIZE_Z
				else:
					chunk_z = (world_pos.z + 1) / CHUNK_SIZE_Z - 1
				var chunk_key = Chunk.get_chunk_key(chunk_x, chunk_z)
				var local_x = world_pos.x - chunk_x * CHUNK_SIZE_X
				var local_z = world_pos.z - chunk_z * CHUNK_SIZE_Z
				var local_pos = Vector3i(local_x, world_pos.y, local_z)
				if not modified_blocks_by_chunk.has(chunk_key):
					modified_blocks_by_chunk[chunk_key] = {}
				modified_blocks_by_chunk[chunk_key][local_pos] = block_id

## 放置方块
## @param world_pos: 世界坐标
## @param block_id: 方块ID
func place_block(world_pos: Vector3i, block_id: int):
	# 检查位置是否已被占用（空气方块可以替换任何方块）
	var result = get_block_at_position(world_pos)
	if block_id != BlockType.AIR and result.get("block_id", BlockType.AIR) != BlockType.AIR:
		return false  # 位置已占用且不是放置空气
	
	if not result.chunk:
		return false  # 没有区块
	
	modified_blocks[world_pos] = block_id
	# 更新按区块分组的字典
	var chunk_x: int
	var chunk_z: int
	if world_pos.x >= 0:
		chunk_x = world_pos.x / CHUNK_SIZE_X
	else:
		chunk_x = (world_pos.x + 1) / CHUNK_SIZE_X - 1
	if world_pos.z >= 0:
		chunk_z = world_pos.z / CHUNK_SIZE_Z
	else:
		chunk_z = (world_pos.z + 1) / CHUNK_SIZE_Z - 1
	var chunk_key = Chunk.get_chunk_key(chunk_x, chunk_z)
	var local_x = world_pos.x - chunk_x * CHUNK_SIZE_X
	var local_z = world_pos.z - chunk_z * CHUNK_SIZE_Z
	var local_pos = Vector3i(local_x, world_pos.y, local_z)
	if not modified_blocks_by_chunk.has(chunk_key):
		modified_blocks_by_chunk[chunk_key] = {}
	modified_blocks_by_chunk[chunk_key][local_pos] = block_id
	
	save_modified_blocks()
	set_block_at_position(world_pos, block_id)
	return true
