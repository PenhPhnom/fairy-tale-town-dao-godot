## 快捷栏UI
class_name HotbarUI
extends CanvasLayer

## 格子大小
const SLOT_SIZE: int = 52
const HOTBAR_SLOTS: int = 9  # 实际可选的快捷栏数量（不包括第一个盾牌槽）

## 引用
var inventory: Inventory

## UI元素
var container: Control
var slots: Array[InventorySlotUI] = []

## 拖拽相关
var dragged_slot: Control = null
var dragged_texture: TextureRect = null
var is_dragging: bool = false

## 当前鼠标悬停的格子
var hovered_slot: int = -1

## 拖拽源信息
var drag_source_index: int = -1

func _ready():
	# 创建底部容器
	container = Control.new()
	container.set_anchors_preset(Control.PRESET_FULL_RECT)
	container.anchor_top = 1.0
	container.anchor_bottom = 1.0
	container.offset_top = -70
	container.offset_bottom = -10
	add_child(container)
	
	# 添加快捷栏背景（Minecraft风格）
	var bg = ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0, 0, 0, 0.5)  # 半透明黑色
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	container.add_child(bg)
	
	# 计算快捷栏总宽度：1格 + 间距(半个格子=24) + 9格 + 间距
	# 总宽度 = 48 + 24 + 9*48 + 8*4 = 48 + 24 + 432 + 32 = 536
	var slot_gap: int = 4  # 格子间距
	var main_gap: int = 24  # 第一个格子和后面9个格子的间距（半个格子）

	# 创建格子容器
	var slots_container = HBoxContainer.new()
	slots_container.alignment = BoxContainer.ALIGNMENT_CENTER
	slots_container.add_theme_constant_override("separation", slot_gap)
	slots_container.set_anchors_preset(Control.PRESET_CENTER)
	slots_container.offset_top = -19  # 垂直居中 (60/2 - 48/2 = 6, 从-70开始)
	slots_container.offset_bottom = 29
	container.add_child(slots_container)

	# 创建第一个格子
	var first_slot = _create_slot()
	first_slot.slot_clicked.connect(_on_slot_clicked)
	first_slot.slot_dragged.connect(_on_slot_dragged)
	first_slot.slot_dropped.connect(_on_slot_dropped)
	first_slot.mouse_entered.connect(_on_slot_mouse_entered.bind(0))
	first_slot.mouse_exited.connect(_on_slot_mouse_exited)
	slots_container.add_child(first_slot)
	slots.append(first_slot)

	# 添加间距（半个格子）
	var spacer = Control.new()
	spacer.custom_minimum_size = Vector2(main_gap, SLOT_SIZE)
	slots_container.add_child(spacer)

	# 创建其余9个格子
	for i in range(1, 10):
		var slot = _create_slot()
		slot.slot_clicked.connect(_on_slot_clicked)
		slot.slot_dragged.connect(_on_slot_dragged)
		slot.slot_dropped.connect(_on_slot_dropped)
		slot.mouse_entered.connect(_on_slot_mouse_entered.bind(i))
		slot.mouse_exited.connect(_on_slot_mouse_exited)
		slots_container.add_child(slot)
		slots.append(slot)

	# 创建拖拽图标
	dragged_texture = TextureRect.new()
	dragged_texture.custom_minimum_size = Vector2(SLOT_SIZE, SLOT_SIZE)
	dragged_texture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	dragged_texture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	dragged_texture.visible = false
	dragged_texture.z_index = 1000
	container.add_child(dragged_texture)

	# 监听背包变化
	if inventory:
		inventory.inventory_changed.connect(_on_inventory_changed)

	# 初始刷新
	_refresh_slots()

func _create_slot() -> InventorySlotUI:
	var slot = InventorySlotUI.new()
	slot.custom_minimum_size = Vector2(SLOT_SIZE, SLOT_SIZE)
	return slot

func setup(p_inventory: Inventory):
	inventory = p_inventory
	inventory.inventory_changed.connect(_on_inventory_changed)
	# 设置所有 slot 的 inventory 引用
	for i in range(10):
		slots[i].setup(inventory, i, true)
	_refresh_slots()

func _refresh_slots():
	if not inventory:
		return

	for i in range(10):
		slots[i].update_display()

	# 更新选中高亮
	_update_selection()

func _update_selection():
	if not inventory:
		return

	for i in range(10):
		# 第一个格子（索引0）永远不高亮
		if i == 0:
			slots[i].set_highlight(false)
		else:
			slots[i].set_highlight(i == inventory.selected_hotbar_slot)

func _on_inventory_changed():
	_refresh_slots()

func _on_slot_clicked(inventory_type: bool, index: int, button: int):
	# 第一个格子不参与选中
	if inventory_type and index > 0:
		inventory.select_hotbar_slot(index)

func _on_slot_mouse_entered(index: int):
	hovered_slot = index
	# 第一个格子不参与选中
	if index > 0:
		inventory.select_hotbar_slot(index)

func _on_slot_mouse_exited():
	hovered_slot = -1

var _drag_source_index: int = -1

func _on_slot_dragged(inventory_type: bool, index: int):
	_drag_source_index = index
	is_dragging = true

	var slot = inventory.get_hotbar_item(index)
	if slot and not slot.is_empty():
		var data = slot.get_item_data()
		if data.icon_path and ResourceLoader.exists(data.icon_path):
			dragged_texture.texture = load(data.icon_path)
		else:
			dragged_texture.modulate = data.color
		dragged_texture.visible = true

func _on_slot_dropped(inventory_type: bool, index: int):
	if is_dragging and _drag_source_index >= 0:
		if _drag_source_index != index:
			# 交换物品
			inventory.swap_slots(true, _drag_source_index, true, index)

	is_dragging = false
	_drag_source_index = -1
	dragged_texture.visible = false
	_refresh_slots()

func _process(_delta):
	if dragged_texture.visible:
		dragged_texture.position = get_viewport().get_mouse_position() - Vector2(24, 24)
