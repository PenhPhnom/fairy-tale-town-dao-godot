## 背包数据管理器
class_name Inventory
extends RefCounted

## 背包格子数量
const INVENTORY_SIZE: int = 36  # 4 * 9
const HOTBAR_SLOTS: int = 10  # 1个盾牌 + 9个快捷栏
const MAIN_HOTBAR_SLOTS: int = 9  # 实际快捷栏数量

## 背包数据
var slots: Array[ItemSlot]
var hotbar: Array[ItemSlot]

## 当前选中的快捷栏索引（1-9，第一个格子索引0不参与选中）
var selected_hotbar_slot: int = 1

## 装备槽
var helmet: ItemSlot
var chestplate: ItemSlot
var leggings: ItemSlot
var boots: ItemSlot
var shield: ItemSlot
var backpack: ItemSlot  # 背包
var elytra: ItemSlot    # 鞘翅

signal inventory_changed

func _init():
	# 初始化背包格子
	slots = []
	for i in range(INVENTORY_SIZE):
		slots.append(ItemSlot.new())

	# 初始化快捷栏
	hotbar = []
	for i in range(HOTBAR_SLOTS):
		hotbar.append(ItemSlot.new())

	# 初始化装备槽
	helmet = ItemSlot.new()
	chestplate = ItemSlot.new()
	leggings = ItemSlot.new()
	boots = ItemSlot.new()
	shield = ItemSlot.new()
	backpack = ItemSlot.new()
	elytra = ItemSlot.new()

	# 添加一些测试物品
	_add_test_items()

func _add_test_items():
	# 快捷栏放一些方块
	hotbar[0].item_id = ItemType.DIRT
	hotbar[0].count = 64
	hotbar[1].item_id = ItemType.STONE
	hotbar[1].count = 32
	hotbar[2].item_id = ItemType.SAND
	hotbar[2].count = 16
	hotbar[3].item_id = ItemType.WOOD
	hotbar[3].count = 48

	# 背包放一些物品
	slots[0].item_id = ItemType.GRASS
	slots[0].count = 32
	slots[1].item_id = ItemType.LEAVES
	slots[1].count = 64
	slots[2].item_id = ItemType.STONE
	slots[2].count = 48

## 获取当前选中的物品
func get_selected_item() -> ItemSlot:
	return hotbar[selected_hotbar_slot]

## 切换快捷栏选中（索引0不参与选中）
func select_hotbar_slot(index: int):
	if index >= 1 and index < HOTBAR_SLOTS:
		selected_hotbar_slot = index
		inventory_changed.emit()

## 获取快捷栏物品
func get_hotbar_item(index: int) -> ItemSlot:
	if index >= 0 and index < HOTBAR_SLOTS:
		return hotbar[index]
	return ItemSlot.new()

## 设置快捷栏物品
func set_hotbar_item(index: int, slot: ItemSlot):
	if index >= 0 and index < HOTBAR_SLOTS:
		hotbar[index] = slot
		inventory_changed.emit()

## 获取背包物品
func get_inventory_item(index: int) -> ItemSlot:
	if index >= 0 and index < INVENTORY_SIZE:
		return slots[index]
	return ItemSlot.new()

## 获取背包中对应快捷栏的物品（背包最后9个格子对应快捷栏）
func get_inventory_linked_hotbar(index: int) -> ItemSlot:
	# 背包索引 27-35 对应快捷栏索引 1-9
	if index >= 27 and index < 36:
		return hotbar[index - 26]  # 27->1, 28->2, ..., 35->9
	return ItemSlot.new()

## 设置背包中对应快捷栏的物品
func set_inventory_linked_hotbar(index: int, slot: ItemSlot):
	if index >= 27 and index < 36:
		hotbar[index - 26] = slot
		inventory_changed.emit()

## 检查背包索引是否是快捷栏联动格子
func is_inventory_hotbar_linked(index: int) -> bool:
	return index >= 27 and index < 36

## 设置背包物品
func set_inventory_item(index: int, slot: ItemSlot):
	if index >= 0 and index < INVENTORY_SIZE:
		slots[index] = slot
		inventory_changed.emit()

## 尝试添加物品到背包或快捷栏
func add_item(item_id: int, count: int) -> int:
	# 先尝试堆叠到快捷栏
	for i in range(HOTBAR_SLOTS):
		if not hotbar[i].is_empty() and hotbar[i].can_stack_with(ItemSlot.new(item_id, count)):
			count = hotbar[i].add_item(item_id, count)
			if count <= 0:
				inventory_changed.emit()
				return 0

	# 尝试放到快捷栏空位
	for i in range(HOTBAR_SLOTS):
		if hotbar[i].is_empty():
			hotbar[i].item_id = item_id
			hotbar[i].count = min(count, ItemType.get_item_data(item_id).max_stack)
			count -= hotbar[i].count
			if count <= 0:
				inventory_changed.emit()
				return 0

	# 尝试堆叠到背包
	for i in range(INVENTORY_SIZE):
		if not slots[i].is_empty() and slots[i].can_stack_with(ItemSlot.new(item_id, count)):
			count = slots[i].add_item(item_id, count)
			if count <= 0:
				inventory_changed.emit()
				return 0

	# 尝试放到背包空位
	for i in range(INVENTORY_SIZE):
		if slots[i].is_empty():
			slots[i].item_id = item_id
			slots[i].count = min(count, ItemType.get_item_data(item_id).max_stack)
			count -= slots[i].count
			if count <= 0:
				inventory_changed.emit()
				return 0

	inventory_changed.emit()
	return count

## 交换两个格子的物品
func swap_slots(from_inventory: bool, from_index: int, to_inventory: bool, to_index: int):
	var from_slots = hotbar if from_inventory else slots
	var to_slots = hotbar if to_inventory else slots

	if from_index >= 0 and from_index < from_slots.size() and \
	   to_index >= 0 and to_index < to_slots.size():
		var temp = from_slots[from_index].duplicate()
		from_slots[from_index] = to_slots[to_index].duplicate()
		to_slots[to_index] = temp
		inventory_changed.emit()

## 移动物品到另一个格子
func move_item(from_inventory: bool, from_index: int, to_inventory: bool, to_index: int):
	var from_slots = hotbar if from_inventory else slots
	var to_slots = hotbar if to_inventory else slots

	if from_index >= 0 and from_index < from_slots.size() and \
	   to_index >= 0 and to_index < to_slots.size():
		var from_slot = from_slots[from_index]
		var to_slot = to_slots[to_index]

		if to_slot.is_empty():
			# 目标为空，直接移动
			to_slot.item_id = from_slot.item_id
			to_slot.count = from_slot.count
			from_slot.item_id = 0
			from_slot.count = 0
		elif from_slot.item_id == to_slot.item_id:
			# 相同物品，尝试堆叠
			var data = to_slot.get_item_data()
			var space = data.max_stack - to_slot.count
			if space > 0:
				var transfer = min(space, from_slot.count)
				to_slot.count += transfer
				from_slot.count -= transfer
				if from_slot.count <= 0:
					from_slot.item_id = 0
		else:
			# 不同物品，交换
			var temp = to_slot.duplicate()
			to_slot.item_id = from_slot.item_id
			to_slot.count = from_slot.count
			from_slot.item_id = temp.item_id
			from_slot.count = temp.count

		inventory_changed.emit()
