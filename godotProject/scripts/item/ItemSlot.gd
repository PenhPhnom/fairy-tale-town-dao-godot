## 物品槽数据
class_name ItemSlot
extends RefCounted

var item_id: int = 0  # 物品ID，0表示空
var count: int = 0   # 数量

func _init(p_item_id: int = 0, p_count: int = 0):
	item_id = p_item_id
	count = p_count

## 是否为空
func is_empty() -> bool:
	return item_id == 0 or count <= 0

## 获取物品数据
func get_item_data() -> ItemType.ItemData:
	return ItemType.get_item_data(item_id)

## 是否可以堆叠
func can_stack_with(other) -> bool:
	return item_id == other.item_id and count < get_item_data().max_stack

## 尝试添加物品
func add_item(p_item_id: int, p_count: int) -> int:
	if item_id == 0:
		item_id = p_item_id
		count = p_count
		return 0
	elif item_id == p_item_id:
		var data = get_item_data()
		var space = data.max_stack - count
		if space >= p_count:
			count += p_count
			return 0
		else:
			count = data.max_stack
			return p_count - space
	return p_count

## 尝试移除物品
func remove_item(p_count: int) -> int:
	if count >= p_count:
		count -= p_count
		if count <= 0:
			item_id = 0
			count = 0
		return 0
	else:
		var removed = count
		item_id = 0
		count = 0
		return p_count - removed

## 复制
func duplicate() -> ItemSlot:
	return ItemSlot.new(item_id, count)
