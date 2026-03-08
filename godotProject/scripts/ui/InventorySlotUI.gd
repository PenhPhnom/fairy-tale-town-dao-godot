## 物品格子UI组件
class_name InventorySlotUI
extends Control

## 格子大小
const SLOT_SIZE: int = 52

## 格子索引
var slot_index: int = 0
var is_hotbar: bool = false
var is_equipment: bool = false
var is_linked_hotbar: bool = false  # 是否是背包中对应快捷栏的格子
var equipment_slot: int = -1  # 装备槽类型

## 引用
var inventory: Inventory
var item_icon: TextureRect
var count_label: Label
var highlight: ColorRect
var color_rect: ColorRect  # 用于显示物品颜色的色块

## 拖拽状态
var is_dragging: bool = false
var dragged_item: ItemSlot = null

signal slot_clicked(inventory_type: bool, index: int, button: int)
signal slot_dragged(inventory_type: bool, index: int)
signal slot_dropped(inventory_type: bool, index: int)

func _ready():
	# 设置固定大小
	custom_minimum_size = Vector2(SLOT_SIZE, SLOT_SIZE)
	size = Vector2(SLOT_SIZE, SLOT_SIZE)

	# 创建背景
	var bg = Panel.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.add_theme_stylebox_override("panel", _create_slot_style(Color(0.18, 0.18, 0.18, 0.9), Color(0.3, 0.3, 0.3, 0.9)))
	add_child(bg)

	# 创建高亮层
	highlight = ColorRect.new()
	highlight.set_anchors_preset(Control.PRESET_FULL_RECT)
	highlight.color = Color(1, 1, 1, 0.3)
	highlight.visible = false
	add_child(highlight)

	# 创建物品图标容器（固定大小，居中显示）
	var icon_container = MarginContainer.new()
	icon_container.set_anchors_preset(Control.PRESET_FULL_RECT)
	icon_container.add_theme_constant_override("margin_left", 4)
	icon_container.add_theme_constant_override("margin_top", 4)
	icon_container.add_theme_constant_override("margin_right", 4)
	icon_container.add_theme_constant_override("margin_bottom", 4)
	add_child(icon_container)

	# 创建颜色背景（用于显示物品颜色）
	color_rect = ColorRect.new()
	color_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	color_rect.color = Color.WHITE
	icon_container.add_child(color_rect)

	# 创建物品图标
	item_icon = TextureRect.new()
	item_icon.set_anchors_preset(Control.PRESET_FULL_RECT)
	item_icon.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	item_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_container.add_child(item_icon)

	# 创建数量标签
	count_label = Label.new()
	count_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	count_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	count_label.add_theme_font_size_override("font_size", 12)
	count_label.add_theme_color_override("font_color", Color.WHITE)
	count_label.add_theme_color_override("font_shadow_color", Color.BLACK)
	count_label.add_theme_constant_override("shadow_offset_x", 1)
	count_label.add_theme_constant_override("shadow_offset_y", 1)
	add_child(count_label)

	# 设置鼠标输入
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)

func _create_slot_style(normal_color: Color, hover_color: Color) -> StyleBoxFlat:
	var style = StyleBoxFlat.new()
	style.bg_color = normal_color
	style.border_width_left = 2
	style.border_width_top = 2
	style.border_width_right = 2
	style.border_width_bottom = 2
	style.border_color = Color(0.7, 0.7, 0.7, 1)  # Minecraft-style light gray border
	style.corner_radius_top_left = 0
	style.corner_radius_top_right = 0
	style.corner_radius_bottom_left = 0
	style.corner_radius_bottom_right = 0
	return style

func setup(p_inventory: Inventory, p_index: int, p_is_hotbar: bool = false, p_is_equipment: bool = false, p_equipment_slot: int = -1, p_is_linked_hotbar: bool = false):
	inventory = p_inventory
	slot_index = p_index
	is_hotbar = p_is_hotbar
	is_equipment = p_is_equipment
	is_linked_hotbar = p_is_linked_hotbar
	equipment_slot = p_equipment_slot
	update_display()

func update_display():
	if not inventory:
		return

	var slot: ItemSlot

	if is_equipment:
		match equipment_slot:
			0: slot = inventory.helmet
			1: slot = inventory.chestplate
			2: slot = inventory.leggings
			3: slot = inventory.boots
			4: slot = inventory.shield
			5: slot = inventory.backpack
			6: slot = inventory.elytra
	elif is_hotbar:
		slot = inventory.get_hotbar_item(slot_index)
	elif is_linked_hotbar:
		slot = inventory.get_inventory_linked_hotbar(slot_index)
	else:
		slot = inventory.get_inventory_item(slot_index)

	if slot and not slot.is_empty():
		var data = slot.get_item_data()
		# 不显示颜色方块
		color_rect.visible = false

		# 使用图标（如果有）
		if data.icon_path and ResourceLoader.exists(data.icon_path):
			item_icon.texture = load(data.icon_path)
			item_icon.visible = true
		else:
			# 没有图标时显示物品名称
			item_icon.texture = null
			item_icon.visible = false

		if slot.count > 1:
			count_label.text = str(slot.count)
		else:
			count_label.text = ""
	else:
		color_rect.visible = false
		item_icon.texture = null
		item_icon.visible = false
		count_label.text = ""

func set_highlight(enabled: bool):
	highlight.visible = enabled

func _on_mouse_entered():
	if inventory and not is_dragging:
		if is_hotbar:
			inventory.select_hotbar_slot(slot_index)

func _on_mouse_exited():
	pass

func _gui_input(event):
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				slot_clicked.emit(is_hotbar, slot_index, 0)
			else:
				if is_dragging:
					slot_dropped.emit(is_hotbar, slot_index)
					is_dragging = false
					dragged_item = null

func start_drag(slot: ItemSlot):
	is_dragging = true
	dragged_item = slot.duplicate()
	slot_dragged.emit(is_hotbar, slot_index)

func get_dragged_item() -> ItemSlot:
	return dragged_item
