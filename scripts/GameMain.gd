## 游戏主控制器
class_name GameMain
extends Node

@onready var game_manager: GameManager = $GameManager
@onready var world: Node3D = $World
@onready var player: CharacterBody3D = $Player

## 热重载信号
signal hot_reload_triggered

func _ready():
	# 初始化游戏管理器
	_game_manager_initialize()
	# 设置玩家位置
	_set_player_spawn_position()

func _input(event):
	if event is InputEventKey and event.pressed:
		if event.keycode == KEY_F1:
			_hot_reload()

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
	var load_radius = 2
	
	print("Initializing GameManager...")
	
	game_manager.initialize(world, block_size, seed_value, frequency)
	game_manager.set_load_radius(load_radius)
	game_manager.set_player(player)
	
	# 加载初始区块（包含玩家出生点）
	for x in range(-1, 2):
		for z in range(-1, 2):
			game_manager._load_chunk(x, z)
	
	print("GameManager initialized, chunks: ", game_manager.chunks.size())

func _set_player_spawn_position():
	# 找到玩家位置下方的最高方块
	var spawn_x = 16
	var spawn_z = 16
	
	print("Finding spawn point at (", spawn_x, ", ", spawn_z, ")...")
	
	# 从上往下找地面
	for y in range(50, 0, -1):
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
