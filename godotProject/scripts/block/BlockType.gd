## 方块类型枚举
## 六个独立面纹理支持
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

## 纹理图集配置（8列 x 16行瓦片，2的次幂）
const TEXTURE_ATLAS_COLS: int = 6   # 列数（2的次幂，前6个用于方向）
const TEXTURE_ATLAS_ROWS: int = 16  # 行数（方块ID数）

## 方向到纹理图集列索引的映射（0‑based）
## 图集布局：每行对应一个方块ID，每列对应一个方向
const DIR_COL_UP: int = 0      # Y+  (Vector3.UP)
const DIR_COL_DOWN: int = 1    # Y-  (Vector3.DOWN)
const DIR_COL_NORTH: int = 2   # Z+  (Vector3.BACK)
const DIR_COL_SOUTH: int = 3   # Z-  (Vector3.FORWARD)
const DIR_COL_EAST: int = 5    # X+  (Vector3.RIGHT)
const DIR_COL_WEST: int = 4    # X-  (Vector3.LEFT)

## 方块ID到瓦片坐标的映射（列，行），0‑based
## 每个方向一个字典，允许每个面完全独立
const UP_TILE_COORDS: Dictionary = {
	AIR: Vector2i(-1, -1),
	DIRT: Vector2i(DIR_COL_UP, 1),
	STONE: Vector2i(DIR_COL_UP, 2),
	SAND: Vector2i(DIR_COL_UP, 3),
	GRASS: Vector2i(DIR_COL_UP, 4),
	GRAVEL: Vector2i(DIR_COL_UP, 5),
	BEDROCK: Vector2i(DIR_COL_UP, 6),
	WATER: Vector2i(DIR_COL_UP, 7),
	MARKER: Vector2i(DIR_COL_UP, 8),
	SNOW: Vector2i(DIR_COL_UP, 9),
	ICE: Vector2i(DIR_COL_UP, 10),
	LOG: Vector2i(DIR_COL_UP, 11),
	CACTUS: Vector2i(DIR_COL_UP, 12),
	LEAF: Vector2i(DIR_COL_UP, 13)
}

const DOWN_TILE_COORDS: Dictionary = {
	AIR: Vector2i(-1, -1),
	DIRT: Vector2i(DIR_COL_DOWN, 1),
	STONE: Vector2i(DIR_COL_DOWN, 2),
	SAND: Vector2i(DIR_COL_DOWN, 3),
	GRASS: Vector2i(DIR_COL_DOWN, 4),
	GRAVEL: Vector2i(DIR_COL_DOWN, 5),
	BEDROCK: Vector2i(DIR_COL_DOWN, 6),
	WATER: Vector2i(DIR_COL_DOWN, 7),
	MARKER: Vector2i(DIR_COL_DOWN, 8),
	SNOW: Vector2i(DIR_COL_DOWN, 9),
	ICE: Vector2i(DIR_COL_DOWN, 10),
	LOG: Vector2i(DIR_COL_DOWN, 11),
	CACTUS: Vector2i(DIR_COL_DOWN, 12),
	LEAF: Vector2i(DIR_COL_DOWN, 13)
}

const NORTH_TILE_COORDS: Dictionary = {
	AIR: Vector2i(-1, -1),
	DIRT: Vector2i(DIR_COL_NORTH, 1),
	STONE: Vector2i(DIR_COL_NORTH, 2),
	SAND: Vector2i(DIR_COL_NORTH, 3),
	GRASS: Vector2i(DIR_COL_NORTH, 4),
	GRAVEL: Vector2i(DIR_COL_NORTH, 5),
	BEDROCK: Vector2i(DIR_COL_NORTH, 6),
	WATER: Vector2i(DIR_COL_NORTH, 7),
	MARKER: Vector2i(DIR_COL_NORTH, 8),
	SNOW: Vector2i(DIR_COL_NORTH, 9),
	ICE: Vector2i(DIR_COL_NORTH, 10),
	LOG: Vector2i(DIR_COL_NORTH, 11),
	CACTUS: Vector2i(DIR_COL_NORTH, 12),
	LEAF: Vector2i(DIR_COL_NORTH, 13)
}

const SOUTH_TILE_COORDS: Dictionary = {
	AIR: Vector2i(-1, -1),
	DIRT: Vector2i(DIR_COL_SOUTH, 1),
	STONE: Vector2i(DIR_COL_SOUTH, 2),
	SAND: Vector2i(DIR_COL_SOUTH, 3),
	GRASS: Vector2i(DIR_COL_SOUTH, 4),
	GRAVEL: Vector2i(DIR_COL_SOUTH, 5),
	BEDROCK: Vector2i(DIR_COL_SOUTH, 6),
	WATER: Vector2i(DIR_COL_SOUTH, 7),
	MARKER: Vector2i(DIR_COL_SOUTH, 8),
	SNOW: Vector2i(DIR_COL_SOUTH, 9),
	ICE: Vector2i(DIR_COL_SOUTH, 10),
	LOG: Vector2i(DIR_COL_SOUTH, 11),
	CACTUS: Vector2i(DIR_COL_SOUTH, 12),
	LEAF: Vector2i(DIR_COL_SOUTH, 13)
}

const EAST_TILE_COORDS: Dictionary = {
	AIR: Vector2i(-1, -1),
	DIRT: Vector2i(DIR_COL_EAST, 1),
	STONE: Vector2i(DIR_COL_EAST, 2),
	SAND: Vector2i(DIR_COL_EAST, 3),
	GRASS: Vector2i(DIR_COL_EAST, 4),
	GRAVEL: Vector2i(DIR_COL_EAST, 5),
	BEDROCK: Vector2i(DIR_COL_EAST, 6),
	WATER: Vector2i(DIR_COL_EAST, 7),
	MARKER: Vector2i(DIR_COL_EAST, 8),
	SNOW: Vector2i(DIR_COL_EAST, 9),
	ICE: Vector2i(DIR_COL_EAST, 10),
	LOG: Vector2i(DIR_COL_EAST, 11),
	CACTUS: Vector2i(DIR_COL_EAST, 12),
	LEAF: Vector2i(DIR_COL_EAST, 13)
}

const WEST_TILE_COORDS: Dictionary = {
	AIR: Vector2i(-1, -1),
	DIRT: Vector2i(DIR_COL_WEST, 1),
	STONE: Vector2i(DIR_COL_WEST, 2),
	SAND: Vector2i(DIR_COL_WEST, 3),
	GRASS: Vector2i(DIR_COL_WEST, 4),
	GRAVEL: Vector2i(DIR_COL_WEST, 5),
	BEDROCK: Vector2i(DIR_COL_WEST, 6),
	WATER: Vector2i(DIR_COL_WEST, 7),
	MARKER: Vector2i(DIR_COL_WEST, 8),
	SNOW: Vector2i(DIR_COL_WEST, 9),
	ICE: Vector2i(DIR_COL_WEST, 10),
	LOG: Vector2i(DIR_COL_WEST, 11),
	CACTUS: Vector2i(DIR_COL_WEST, 12),
	LEAF: Vector2i(DIR_COL_WEST, 13)
}

## 根据方块ID和面法线获取对应的瓦片坐标
static func _get_tile_coords(block_id: int, face_normal: Vector3) -> Vector2i:
	# 根据法线方向选择字典
	var dict: Dictionary
	if face_normal.y > 0.5:          # 顶部（Y+）
		dict = UP_TILE_COORDS
	elif face_normal.y < -0.5:       # 底部（Y-）
		dict = DOWN_TILE_COORDS
	elif face_normal.z < -0.5:       # 北（Z-，后）
		dict = NORTH_TILE_COORDS
	elif face_normal.z > 0.5:        # 南（Z+，前）
		dict = SOUTH_TILE_COORDS
	elif face_normal.x > 0.5:        # 东（X+，右）
		dict = EAST_TILE_COORDS
	elif face_normal.x < -0.5:       # 西（X-，左）
		dict = WEST_TILE_COORDS
	else:
		# 未知方向，回退到上方向
		dict = UP_TILE_COORDS
	
	if dict.has(block_id):
		return dict[block_id]
	# 如果所选字典中没有该方块，回退到空气纹理
	return Vector2i(-1, -1)

## 获取方块在纹理图集中的UV矩形（min_uv, max_uv）
## face_normal 用于区分顶面、底面和侧面
static func get_uv_rect(block_id: int, face_normal: Vector3 = Vector3.ZERO) -> Array[Vector2]:
	var tile: Vector2i = _get_tile_coords(block_id, face_normal)
	if tile.x < 0 or tile.y < 0:
		return [Vector2(0, 0), Vector2(1, 1)]
	var tile_width: float = 1.0 / TEXTURE_ATLAS_COLS
	var tile_height: float = 1.0 / TEXTURE_ATLAS_ROWS
	var min_uv = Vector2(tile.x * tile_width, tile.y * tile_height)
	var max_uv = Vector2((tile.x + 1) * tile_width, (tile.y + 1) * tile_height)
	return [min_uv, max_uv]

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
