## 方块类型枚举
class_name BlockType
extends RefCounted

## 方块ID
const AIR: int = 0
const DIRT: int = 1
const STONE: int = 2
const SAND: int = 3
const GRASS: int = 4
const GRAVEL: int = 5
const BEDROCK: int = 6
const WATER: int = 7
const MARKER: int = 8
const SNOW: int = 9
const ICE: int = 10
const LOG: int = 11
const CACTUS: int = 12
const LEAF: int = 13

## 方块实例缓存（静态）
static var _registry: BlockRegistry = null

## 获取注册表（确保初始化）
static func _get_registry() -> BlockRegistry:
	if not _registry:
		_registry = BlockRegistry.new()
	return _registry

## 获取方块实例
static func get_block(block_id: int) -> Block:
	return _get_registry().get_block(block_id)

## 检查方块是否有碰撞
static func has_collision(block_id: int) -> bool:
	return _get_registry().has_collision(block_id)

## 检查方块是否受重力影响
static func is_gravity_affected(block_id: int) -> bool:
	return _get_registry().is_gravity_affected(block_id)

## 检查方块是否可以破坏
static func can_break(block_id: int) -> bool:
	return _get_registry().can_break(block_id)

## 获取方块颜色
static func get_color(block_id: int) -> Color:
	return _get_registry().get_color(block_id)

## 检查方块是否暴露
static func is_exposed(block_id: int, x: int, y: int, z: int, chunk) -> bool:
	return _get_registry().is_exposed(block_id, x, y, z, chunk)
