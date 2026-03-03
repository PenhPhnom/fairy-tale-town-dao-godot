## 游戏管理器 - 工具类
## 控制方块数量和大小、区块设置、噪声函数
class_name GameManager
extends Node

## 单例实例
static var instance: GameManager

## 区块尺寸配置（与Minecraft类似）
const CHUNK_SIZE_X: int = 16
const CHUNK_SIZE_Y: int = 128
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
var is_loading: bool = false

## 多线程相关
var worker_thread: Thread = null
var thread_mutex: Mutex = null
var thread_semaphore: Semaphore = null
var thread_running: bool = true
var chunks_to_add: Array = []  # 主线程需要添加的区块
var use_threading: bool = true  # 是否使用多线程
var threading_enabled: bool = false  # 是否启用多线程（初始化后启用）

## 上次加载的玩家位置（用于检测移动）
var last_player_chunk: Vector2i = Vector2i.ZERO

func _ready():
	instance = self
	# 初始化游戏设置
	var GameSettingsScript = load("res://scripts/GameSettings.gd")
	game_settings = GameSettingsScript.new()
	game_settings.load_settings()
	
	# 检测是否支持多线程（移动端和桌面端都支持）
	use_threading = OS.get_processor_count() > 1
	
	# 初始化多线程
	if use_threading:
		thread_mutex = Mutex.new()
		thread_semaphore = Semaphore.new()
		thread_running = true
		worker_thread = Thread.new()
		worker_thread.start(_thread_worker)
		print("多线程区块加载已启用，处理器核心数: ", OS.get_processor_count())
	else:
		print("单线程模式运行")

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

	print("GameManager initialized - chunk size: 16x128x16, render distance: ", game_settings.get_render_distance_name())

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
	# 卸载距离比加载距离多1，防止玩家脚下的区块被卸载
	var unload_radius = load_radius + 1

	var player_pos = player_node.global_position
	var player_chunk_x = int(floor(player_pos.x / block_size / CHUNK_SIZE_X))
	var player_chunk_z = int(floor(player_pos.z / block_size / CHUNK_SIZE_Z))

	# 检查是否需要重新加载（玩家移动到新区块时）
	var current_player_chunk = Vector2i(player_chunk_x, player_chunk_z)
	if current_player_chunk == last_player_chunk:
		# 玩家没移动，不需要重新计算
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

	# 添加到加载队列（使用新的线程安全方法）
	for chunk_pos in chunks_to_load:
		_add_chunk_to_queue(chunk_pos.x, chunk_pos.y)

	# 卸载远处区块
	for key in chunks_to_unload:
		_unload_chunk(key)

## 异步加载处理（协程模式，单线程时使用）
func _process_async_loading():
	if is_loading:
		return

	if pending_chunks.is_empty():
		return

	is_loading = true

	# 从设置获取每帧最大加载区块数
	var max_per_frame = game_settings.max_chunks_per_frame if game_settings else 1
	
	# 使用协程分散加载
	for i in range(max_per_frame):
		if pending_chunks.is_empty():
			break
			
		var chunk_pos = pending_chunks.pop_front()
		
		# 协程方式加载，让每帧都有机会执行其他代码
		_load_chunk_deferred(chunk_pos.x, chunk_pos.y)
		
		# 让出执行权
		if Engine.get_main_loop():
			await Engine.get_main_loop().process_frame

	is_loading = false

## 添加区块到加载队列
func _add_chunk_to_queue(cx: int, cz: int):
	var key = Chunk.get_chunk_key(cx, cz)
	if chunks.has(key):
		return
	
	var chunk_pos = Vector2i(cx, cz)
	
	# 只有在多线程启用后才使用线程
	if use_threading and threading_enabled:
		thread_mutex.lock()
		if not pending_chunks.has(chunk_pos):
			pending_chunks.append(chunk_pos)
		thread_mutex.unlock()
		_notify_thread()
	else:
		if not pending_chunks.has(chunk_pos):
			pending_chunks.append(chunk_pos)

## 延迟加载区块（协程模式，单线程时使用）
func _load_chunk_deferred(cx: int, cz: int):
	var key = Chunk.get_chunk_key(cx, cz)

	if chunks.has(key):
		return

	# 创建区块节点
	var chunk = Chunk.new()
	chunk.name = "Chunk_%d_%d" % [cx, cz]
	chunk.setup(cx, cz, noise_generator)

	# 生成地形
	chunk.generate()

	# 添加到世界
	world_root.add_child(chunk)
	chunks[key] = chunk

## 清理（退出时调用）
func _exit_tree():
	thread_running = false
	if thread_semaphore:
		thread_semaphore.post()
	if worker_thread and worker_thread.is_alive():
		worker_thread.wait_to_finish()

## 同步加载区块（用于初始化）
func load_chunk_sync(cx: int, cz: int):
	var key = Chunk.get_chunk_key(cx, cz)

	if chunks.has(key):
		return

	# 创建区块节点
	var chunk = Chunk.new()
	chunk.name = "Chunk_%d_%d" % [cx, cz]
	chunk.setup(cx, cz, noise_generator)

	# 同步生成地形（初始化时使用）
	chunk.generate()

	# 添加到世界
	world_root.add_child(chunk)
	chunks[key] = chunk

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

## 移除方块
func remove_block_at_position(world_pos: Vector3i):
	set_block_at_position(world_pos, BlockType.AIR)

## 获取方块数据
func get_block_data(block_id: int) -> BlockType.BlockData:
	return BlockType.get_block_data(block_id)

## 检查方块是否有碰撞
func has_collision(block_id: int) -> bool:
	return BlockType.get_block_data(block_id).has_collision

## 定期检查区块加载（每帧调用）
var _frame_counter: int = 0
var _initial_load_done: bool = false

func _process(_delta: float):
	_frame_counter += 1
	
	# 初始化完成后启用多线程
	if not _initial_load_done and _frame_counter > 120:
		threading_enabled = true
		_initial_load_done = true
	
	# 处理多线程加载的区块
	if threading_enabled:
		_process_threaded_chunks()

	# 如果不使用多线程，使用协程加载
	if not use_threading or not threading_enabled:
		_process_async_loading()

	# 每60帧检查一次区块加载
	if _frame_counter % 60 == 0:
		load_chunks_around_player()

	# 每120帧更新一次区块可见性（减少计算）
	if _frame_counter % 120 == 0:
		var player_pos = player_node.global_position
		for key in chunks.keys():
			var chunk = chunks[key]
			chunk.update_visibility(player_pos)

## 多线程工作函数
func _thread_worker():
	while thread_running:
		# 等待信号
		thread_semaphore.wait()
		
		if not thread_running:
			break
		
		# 获取下一个要加载的区块
		thread_mutex.lock()
		var chunk_pos = null
		if not pending_chunks.is_empty():
			chunk_pos = pending_chunks.pop_front()
		thread_mutex.unlock()
		
		if chunk_pos:
			# 在后台线程生成区块数据
			var chunk_data = _generate_chunk_data(chunk_pos.x, chunk_pos.y)
			
			# 将结果放入队列，等待主线程添加
			thread_mutex.lock()
			chunks_to_add.append(chunk_data)
			thread_mutex.unlock()

## 在后台线程生成区块数据
func _generate_chunk_data(cx: int, cz: int) -> Dictionary:
	var key = Chunk.get_chunk_key(cx, cz)
	
	# 创建区块并生成地形数据（不涉及场景树操作）
	var chunk = Chunk.new()
	chunk.name = "Chunk_%d_%d" % [cx, cz]
	chunk.setup(cx, cz, noise_generator)
	chunk.generate_data_only()  # 只生成数据，不创建mesh
	
	return {
		"key": key,
		"chunk": chunk,
		"cx": cx,
		"cz": cz
	}

## 处理多线程生成的区块（主线程调用）
func _process_threaded_chunks():
	if not use_threading:
		return
	
	thread_mutex.lock()
	var chunks_to_process = chunks_to_add.duplicate()
	chunks_to_add.clear()
	thread_mutex.unlock()
	
	# 每帧最多添加2个区块到场景树
	var added = 0
	for chunk_data in chunks_to_process:
		if added >= 2:
			# 剩余的放回队列
			thread_mutex.lock()
			chunks_to_add.append(chunk_data)
			thread_mutex.unlock()
			break
		
		var key = chunk_data.key
		var chunk = chunk_data.chunk
		
		if not chunks.has(key):
			# 在主线程完成mesh和碰撞体创建
			chunk.finish_generation()
			world_root.add_child(chunk)
			chunks[key] = chunk
			added += 1

## 通知线程有新工作
func _notify_thread():
	if use_threading and thread_semaphore:
		thread_semaphore.post()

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
