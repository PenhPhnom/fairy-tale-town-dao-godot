## 游戏主控制器
class_name GameMain
extends Node

@onready var game_manager: GameManager = $GameManager
@onready var world: Node3D = $World
@onready var player: CharacterBody3D = $Player

## 热重载信号
signal hot_reload_triggered

## 设置UI（动态加载）
var settings_ui: Control

func _ready():
	# 初始化游戏管理器（异步）
	await _game_manager_initialize()
	# 设置玩家位置
	_set_player_spawn_position()
	# 创建设置UI
	_setup_settings_ui()

func _input(event):
	if event is InputEventKey and event.pressed:
		if event.keycode == KEY_F1:
			_hot_reload()
		elif event.keycode == KEY_F2:
			# F2 打开设置
			if settings_ui:
				settings_ui.toggle()

func _setup_settings_ui():
	# 动态加载设置UI脚本
	var SettingsUIScript = load("res://scripts/ui/SettingsUI.gd")
	settings_ui = SettingsUIScript.new()
	
	# 创建一个CanvasLayer来放置UI（确保显示在游戏画面之上）
	var canvas = CanvasLayer.new()
	canvas.layer = 100  # 确保在其他UI之上
	add_child(canvas)
	canvas.add_child(settings_ui)
	
	# 设置并显示
	settings_ui.setup(game_manager.game_settings)
	settings_ui.on_settings_changed = _on_settings_changed
	settings_ui.visible = false

func _on_settings_changed():
	# 设置更改后重新加载区块
	game_manager.reload_chunks()

func _hot_reload():
	print("=== 热重载开始 ===")
	# 重新加载当前场景
	var result = get_tree().reload_current_scene()
	if result == OK:
		print("=== 热重载成功 ===")
	else:
		print("=== 热重载失败 ===")

func _game_manager_initialize():
	# 配置参数
	var block_size = 1.0
	var seed_value = 42
	var frequency = 0.05
	
	game_manager.initialize(world, block_size, seed_value, frequency)
	game_manager.set_player(player)

	# 异步加载玩家出生点周围的区块，每帧一个以避免卡顿
	# 玩家出生在 (16, 16)，对应 chunk (1, 1)
	print("Loading spawn chunks asynchronously...")
	var chunks_to_load = []
	for x in range(0, 3):  # chunk 0, 1, 2
		for z in range(0, 3):  # chunk 0, 1, 2
			chunks_to_load.append(Vector2i(x, z))
	
	# 优先加载玩家所在区块 (1, 1)
	var player_chunk = Vector2i(1, 1)
	if chunks_to_load.has(player_chunk):
		game_manager.load_chunk_sync(player_chunk.x, player_chunk.y)
		chunks_to_load.erase(player_chunk)
		await get_tree().process_frame  # 让出一帧
	
	# 加载其余区块，每帧一个
	for chunk_pos in chunks_to_load:
		game_manager.load_chunk_sync(chunk_pos.x, chunk_pos.y)
		await get_tree().process_frame  # 每帧加载一个
	
	print("Spawn chunks loaded: ", game_manager.chunks.size())
	# 放置出生点标记（已禁用紫色方块）
	# game_manager.place_spawn_marker()

func _set_player_spawn_position():
	# 找到玩家位置下方的最高方块
	var spawn_x = 16
	var spawn_z = 16
	
	print("Finding spawn point at (", spawn_x, ", ", spawn_z, ")...")
	
	# 等待物理帧确保碰撞体生效
	await get_tree().physics_frame
	await get_tree().physics_frame
	
	# 从上往下找地面
	for y in range(255, 0, -1):
		var check_pos = Vector3i(spawn_x, y, spawn_z)
		var result = game_manager.get_block_at_position(check_pos)
		var block_id = result.get("block_id", BlockType.AIR)
		
		if block_id != BlockType.AIR:
			# 找到地面，玩家放在上面
			# 方块顶部 + 玩家半高 + 小缓冲
			var spawn_height = float(y) + 1.0 + 0.9 + 0.1
			player.global_position = Vector3(spawn_x + 0.5, spawn_height, spawn_z + 0.5)
			print("Found ground at y=", y, ", spawning player at: ", player.global_position)
			return
	
	# 如果没找到，放在默认位置
	player.global_position = Vector3(spawn_x + 0.5, 25.0, spawn_z + 0.5)
	print("No ground found, spawning at default: ", player.global_position)
