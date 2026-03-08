## 方块基类
class_name Block
extends RefCounted

## 方块属性
var id: int
var name: String
var has_collision: bool = true
var can_break: bool = true
var affected_by_gravity: bool = false
var color: Color = Color.WHITE

func _init(
	p_id: int,
	p_name: String,
	p_has_collision: bool = true,
	p_can_break: bool = true,
	p_gravity: bool = false,
	p_color: Color = Color.WHITE
):
	id = p_id
	name = p_name
	has_collision = p_has_collision
	can_break = p_can_break
	affected_by_gravity = p_gravity
	color = p_color

## 检查方块是否暴露（至少有一面接触空气）- 子类可重写
func is_exposed(x: int, y: int, z: int, chunk) -> bool:
	# 检查六个方向是否至少有一面是空气
	if not chunk.has_block(x + 1, y, z): return true
	if not chunk.has_block(x - 1, y, z): return true
	if not chunk.has_block(x, y + 1, z): return true
	if not chunk.has_block(x, y - 1, z): return true
	if not chunk.has_block(x, y, z + 1): return true
	if not chunk.has_block(x, y, z - 1): return true
	return false

## 检查方块是否受重力影响
func is_gravity_affected() -> bool:
	return affected_by_gravity
