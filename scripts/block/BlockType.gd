## 方块类型枚举
class_name BlockType
extends RefCounted

## 方块ID
const AIR: int = 0
const DIRT: int = 1
const STONE: int = 2
const SAND: int = 3

## 方块名称
const NAMES = {
	AIR: "Air",
	DIRT: "Dirt", 
	STONE: "Stone",
	SAND: "Sand"
}

## 方块属性数据
class BlockData:
	var id: int
	var name: String
	var has_collision: bool
	var can_break_without_tool: bool
	var break_time: float  # 秒
	var affected_by_gravity: bool
	var color: Color
	
	func _init(
		p_id: int,
		p_name: String,
		p_has_collision: bool = true,
		p_can_break: bool = true,
		p_break_time: float = 1.0,
		p_gravity: bool = false,
		p_color: Color = Color.WHITE
	):
		id = p_id
		name = p_name
		has_collision = p_has_collision
		can_break_without_tool = p_can_break
		break_time = p_break_time
		affected_by_gravity = p_gravity
		color = p_color

## 获取所有方块数据
static func get_all_block_data() -> Dictionary:
	return {
		AIR: BlockData.new(AIR, "Air", false, true, 0, false, Color(0, 0, 0, 0)),
		DIRT: BlockData.new(DIRT, "Dirt", true, true, 0.5, false, Color(0.55, 0.27, 0.07)),
		STONE: BlockData.new(STONE, "Stone", true, false, 10.0, false, Color(0.5, 0.5, 0.5)),
		SAND: BlockData.new(SAND, "Sand", true, true, 0.3, true, Color(0.76, 0.7, 0.5))
	}

## 根据ID获取方块数据
static func get_block_data(block_id: int) -> BlockData:
	var data = get_all_block_data()
	return data.get(block_id, data[AIR])
