## 物品类型
class_name ItemType
extends RefCounted

## 物品ID
const AIR: int = 0
const DIRT: int = 1
const STONE: int = 2
const SAND: int = 3
const WOOD: int = 4
const LEAVES: int = 5
const GRASS: int = 6

## 物品名称
const NAMES = {
	AIR: "Air",
	DIRT: "Dirt",
	STONE: "Stone",
	SAND: "Sand",
	WOOD: "Wood",
	LEAVES: "Leaves",
	GRASS: "Grass"
}

## 物品类型枚举
enum ItemCategory {
	BLOCK,      # 方块物品
	TOOL,       # 工具
	ARMOR,      # 护甲
	CONSUMABLE, # 消耗品
	MISC        # 杂项
}

## 装备槽位
enum EquipmentSlot {
	HELMET,     # 头盔
	CHESTPLATE, # 胸甲
	LEGGINGS,   # 裤甲
	BOOTS,      # 靴子
	SHIELD      # 盾牌
}

## 物品属性数据
class ItemData:
	var id: int
	var name: String
	var category: ItemCategory
	var max_stack: int  # 最大堆叠数量
	var icon_path: String  # 图标路径
	var display_name: String  # 显示名称
	var color: Color  # 物品颜色（用于没有图标时显示）

	func _init(
		p_id: int,
		p_name: String,
		p_category: ItemCategory = ItemCategory.BLOCK,
		p_max_stack: int = 64,
		p_icon_path: String = "",
		p_display_name: String = "",
		p_color: Color = Color.WHITE
	):
		id = p_id
		name = p_name
		category = p_category
		max_stack = p_max_stack
		icon_path = p_icon_path
		display_name = p_display_name if p_display_name else p_name
		color = p_color

## 获取所有物品数据
static func get_all_item_data() -> Dictionary:
	return {
		AIR: ItemData.new(AIR, "Air", ItemCategory.MISC, 0, "", "空气", Color(0, 0, 0, 0)),
		DIRT: ItemData.new(DIRT, "Dirt", ItemCategory.BLOCK, 64, "", "泥土", Color(0.55, 0.35, 0.15)),
		STONE: ItemData.new(STONE, "Stone", ItemCategory.BLOCK, 64, "", "石头", Color(0.5, 0.5, 0.5)),
		SAND: ItemData.new(SAND, "Sand", ItemCategory.BLOCK, 64, "", "沙子", Color(0.9, 0.85, 0.6)),
		WOOD: ItemData.new(WOOD, "Wood", ItemCategory.BLOCK, 64, "", "木头", Color(0.6, 0.4, 0.2)),
		LEAVES: ItemData.new(LEAVES, "Leaves", ItemCategory.BLOCK, 64, "", "树叶", Color(0.2, 0.6, 0.2)),
		GRASS: ItemData.new(GRASS, "Grass", ItemCategory.BLOCK, 64, "", "草", Color(0.3, 0.7, 0.3))
	}

## 根据ID获取物品数据
static func get_item_data(item_id: int) -> ItemData:
	var data = get_all_item_data()
	return data.get(item_id, data[AIR])
