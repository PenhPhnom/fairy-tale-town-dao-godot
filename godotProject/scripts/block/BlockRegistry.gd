## 方块注册表 - 管理所有方块类型
class_name BlockRegistry
extends RefCounted

## 预加载方块脚本
const SnowBlock = preload("res://scripts/block/SnowBlock.gd")
const IceBlock = preload("res://scripts/block/IceBlock.gd")
const LogBlock = preload("res://scripts/block/LogBlock.gd")
const CactusBlock = preload("res://scripts/block/CactusBlock.gd")
const LeafBlock = preload("res://scripts/block/LeafBlock.gd")

## 方块实例缓存
var _blocks: Dictionary = {}

func _init():
	_register_all_blocks()

func _register_all_blocks():
	_blocks[BlockType.AIR] = AirBlock.new()
	_blocks[BlockType.DIRT] = DirtBlock.new()
	_blocks[BlockType.STONE] = StoneBlock.new()
	_blocks[BlockType.SAND] = SandBlock.new()
	_blocks[BlockType.GRASS] = GrassBlock.new()
	_blocks[BlockType.GRAVEL] = GravelBlock.new()
	_blocks[BlockType.BEDROCK] = BedrockBlock.new()
	_blocks[BlockType.WATER] = WaterBlock.new()
	_blocks[BlockType.MARKER] = MarkerBlock.new()
	_blocks[BlockType.SNOW] = SnowBlock.new()
	_blocks[BlockType.ICE] = IceBlock.new()
	_blocks[BlockType.LOG] = LogBlock.new()
	_blocks[BlockType.CACTUS] = CactusBlock.new()
	_blocks[BlockType.LEAF] = LeafBlock.new()

## 获取方块实例
func get_block(block_id: int) -> Block:
	return _blocks.get(block_id, _blocks[BlockType.AIR])

## 检查方块是否有碰撞
func has_collision(block_id: int) -> bool:
	return get_block(block_id).has_collision

## 检查方块是否可以破坏
func can_break(block_id: int) -> bool:
	return get_block(block_id).can_break

## 检查方块是否受重力影响
func is_gravity_affected(block_id: int) -> bool:
	return get_block(block_id).is_gravity_affected()

## 获取方块颜色
func get_color(block_id: int) -> Color:
	return get_block(block_id).color

## 检查方块是否暴露（需要碰撞）
func is_exposed(block_id: int, x: int, y: int, z: int, chunk) -> bool:
	return get_block(block_id).is_exposed(x, y, z, chunk)

## 检查方块是否可破坏
func can_break_block(block_id: int) -> bool:
	return get_block(block_id).can_break
