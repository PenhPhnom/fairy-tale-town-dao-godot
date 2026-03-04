## 背包UI管理器
class_name InventoryUI
extends CanvasLayer

## 格子大小
const SLOT_SIZE: int = 52

## 引用
var inventory: Inventory
var main_container: Control
var player: PlayerController

## UI元素
var character_panel: Panel
var inventory_grid: HBoxContainer
var equipment_slots: Array[InventorySlotUI] = []
var inventory_slots: Array[InventorySlotUI] = []

## 3D模型预览
var model_viewport: SubViewport
var model_camera: Camera3D
var model_light: DirectionalLight3D
var model_root: Node3D
var model_mesh: MeshInstance3D
var model_rotation: float = 0.0

## 拖拽相关
var dragged_slot: Control = null
var dragged_texture: TextureRect = null

signal inventory_toggled(visible: bool)
signal pet_summon_clicked

func _ready():
	# 创建主容器
	main_container = Control.new()
	main_container.set_anchors_preset(Control.PRESET_FULL_RECT)
	main_container.visible = false
	add_child(main_container)

	# 创建半透明背景
	var bg = ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0, 0, 0, 0.6)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	main_container.add_child(bg)

	# 创建内容容器（居中显示）
	var content = MarginContainer.new()
	content.set_anchors_preset(Control.PRESET_FULL_RECT)
	content.add_theme_constant_override("margin_bottom", 90)
	content.add_theme_constant_override("margin_left", 50)
	content.add_theme_constant_override("margin_right", 50)
	content.add_theme_constant_override("margin_top", 30)
	main_container.add_child(content)

	# 居中容器
	var center_container = CenterContainer.new()
	center_container.set_anchors_preset(Control.PRESET_FULL_RECT)
	content.add_child(center_container)

	# 主水平布局
	var main_hbox = HBoxContainer.new()
	main_hbox.add_theme_constant_override("separation", 30)
	center_container.add_child(main_hbox)

	# === 左侧：角色形象面板 ===
	character_panel = _create_character_panel()
	main_hbox.add_child(character_panel)

	# === 右侧：背包格子 ===
	var right_panel = _create_inventory_panel()
	main_hbox.add_child(right_panel)

	# 创建拖拽图标（跟随鼠标）
	dragged_texture = TextureRect.new()
	dragged_texture.custom_minimum_size = Vector2(SLOT_SIZE, SLOT_SIZE)
	dragged_texture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	dragged_texture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	dragged_texture.visible = false
	main_container.add_child(dragged_texture)

	# 监听背包变化
	if inventory:
		inventory.inventory_changed.connect(_on_inventory_changed)

func _create_character_panel() -> Panel:
	var panel = Panel.new()
	panel.custom_minimum_size = Vector2(320, 450)

	# 面板背景样式
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.1, 0.1, 0.95)  # Dark background similar to Minecraft
	style.border_width_left = 2
	style.border_width_top = 2
	style.border_width_right = 2
	style.border_width_bottom = 2
	style.border_color = Color(0.7, 0.7, 0.7, 1)  # Light gray border
	style.corner_radius_top_left = 0
	style.corner_radius_top_right = 0
	style.corner_radius_bottom_left = 0
	style.corner_radius_bottom_right = 0
	panel.add_theme_stylebox_override("panel", style)

	var hbox = HBoxContainer.new()
	hbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	hbox.add_theme_constant_override("separation", 15)
	hbox.add_theme_constant_override("margin_left", 15)
	hbox.add_theme_constant_override("margin_top", 15)
	hbox.add_theme_constant_override("margin_right", 15)
	hbox.add_theme_constant_override("margin_bottom", 15)
	panel.add_child(hbox)

	# === 左侧：3D人物模型 + 盾牌 ===
	var left_section = VBoxContainer.new()
	left_section.add_theme_constant_override("separation", 10)
	left_section.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	hbox.add_child(left_section)

	# 标题
	var title = Label.new()
	title.text = "角色形象"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", Color(0.9, 0.9, 0.9))
	left_section.add_child(title)

	# 3D模型预览区域
	_setup_model_viewport()
	var model_container = SubViewportContainer.new()
	model_container.custom_minimum_size = Vector2(160, 280)
	model_container.stretch = true
	model_container.add_child(model_viewport)
	left_section.add_child(model_container)

	# 盾牌槽容器（固定大小，居中）
	var shield_container = VBoxContainer.new()
	shield_container.add_theme_constant_override("separation", 4)
	shield_container.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	left_section.add_child(shield_container)

	var shield_label = Label.new()
	shield_label.text = "盾牌"
	shield_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	shield_label.add_theme_font_size_override("font_size", 14)
	shield_label.add_theme_color_override("font_color", Color(0.7, 0.7, 0.7))
	shield_container.add_child(shield_label)

	var shield_slot = _create_slot()
	shield_slot.slot_clicked.connect(_on_slot_clicked)
	shield_slot.slot_dragged.connect(_on_slot_dragged)
	shield_slot.slot_dropped.connect(_on_slot_dropped)
	shield_container.add_child(shield_slot)
	equipment_slots.append(shield_slot)

	# === 右侧：盔甲槽（竖向排列）===
	var right_section = VBoxContainer.new()
	right_section.add_theme_constant_override("separation", 8)
	hbox.add_child(right_section)

	# 装备标题
	var equip_title = Label.new()
	equip_title.text = "装备"
	equip_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	equip_title.add_theme_font_size_override("font_size", 18)
	equip_title.add_theme_color_override("font_color", Color(0.9, 0.9, 0.9))
	right_section.add_child(equip_title)

	# 弹性空间
	right_section.add_child(Control.new())

	# 头盔
	var helmet_slot = _create_equipment_slot("头盔")
	helmet_slot.slot.slot_clicked.connect(_on_slot_clicked)
	helmet_slot.slot.slot_dragged.connect(_on_slot_dragged)
	helmet_slot.slot.slot_dropped.connect(_on_slot_dropped)
	right_section.add_child(helmet_slot.container)
	equipment_slots.append(helmet_slot.slot)

	# 胸甲
	var chest_slot = _create_equipment_slot("胸甲")
	chest_slot.slot.slot_clicked.connect(_on_slot_clicked)
	chest_slot.slot.slot_dragged.connect(_on_slot_dragged)
	chest_slot.slot.slot_dropped.connect(_on_slot_dropped)
	right_section.add_child(chest_slot.container)
	equipment_slots.append(chest_slot.slot)

	# 裤甲
	var legs_slot = _create_equipment_slot("裤甲")
	legs_slot.slot.slot_clicked.connect(_on_slot_clicked)
	legs_slot.slot.slot_dragged.connect(_on_slot_dragged)
	legs_slot.slot.slot_dropped.connect(_on_slot_dropped)
	right_section.add_child(legs_slot.container)
	equipment_slots.append(legs_slot.slot)

	# 靴子
	var boots_slot = _create_equipment_slot("靴子")
	boots_slot.slot.slot_clicked.connect(_on_slot_clicked)
	boots_slot.slot.slot_dragged.connect(_on_slot_dragged)
	boots_slot.slot.slot_dropped.connect(_on_slot_dropped)
	right_section.add_child(boots_slot.container)
	equipment_slots.append(boots_slot.slot)

	# 背包
	var backpack_slot = _create_equipment_slot("异空间")
	backpack_slot.slot.slot_clicked.connect(_on_slot_clicked)
	backpack_slot.slot.slot_dragged.connect(_on_slot_dragged)
	backpack_slot.slot.slot_dropped.connect(_on_slot_dropped)
	right_section.add_child(backpack_slot.container)
	equipment_slots.append(backpack_slot.slot)

	# 鞘翅
	var elytra_slot = _create_equipment_slot("鞘翅")
	elytra_slot.slot.slot_clicked.connect(_on_slot_clicked)
	elytra_slot.slot.slot_dragged.connect(_on_slot_dragged)
	elytra_slot.slot.slot_dropped.connect(_on_slot_dropped)
	right_section.add_child(elytra_slot.container)
	equipment_slots.append(elytra_slot.slot)

	# 宠物召唤按钮
	var pet_button = _create_action_button("宠物召唤")
	pet_button.pressed.connect(_on_pet_summon_pressed)
	right_section.add_child(pet_button)

	return panel

func _setup_model_viewport():
	# 创建SubViewport用于渲染3D模型
	model_viewport = SubViewport.new()
	model_viewport.size = Vector2(160, 280)
	model_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	model_viewport.transparent_bg = true
	model_viewport.render_target_clear_mode = SubViewport.CLEAR_MODE_ALWAYS
	model_viewport.own_world_3d = true

	# 创建世界环境
	var world_env = WorldEnvironment.new()
	var env = Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.background_color = Color(0.2, 0.2, 0.25, 0.5)
	world_env.environment = env
	model_viewport.add_child(world_env)

	# 添加光源
	model_light = DirectionalLight3D.new()
	model_light.light_color = Color(1, 1, 1)
	model_light.light_energy = 1.2
	model_light.rotation_degrees = Vector3(-45, 45, 0)
	model_viewport.add_child(model_light)

	# 添加环境光
	var ambient = OmniLight3D.new()
	ambient.light_color = Color(0.6, 0.6, 0.6)
	ambient.light_energy = 0.8
	ambient.position = Vector3(0, 2, 3)
	model_viewport.add_child(ambient)

	# 创建玩家模型节点
	model_root = Node3D.new()
	model_viewport.add_child(model_root)

	# 创建玩家模型（红色圆柱体）
	model_mesh = MeshInstance3D.new()
	var cylinder = CylinderMesh.new()
	cylinder.top_radius = 0.4
	cylinder.bottom_radius = 0.4
	cylinder.height = 1.8
	model_mesh.mesh = cylinder

	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color(0.9, 0.1, 0.1)
	model_mesh.material_override = mat
	model_mesh.position = Vector3(0, 0, 0)
	model_root.add_child(model_mesh)

	# 创建相机
	model_camera = Camera3D.new()
	model_camera.position = Vector3(0, 0.5, 3)
	# 使用 look_at_from_position 代替 look_at，避免节点不在树中的问题
	model_camera.look_at_from_position(Vector3(0, 0.5, 3), Vector3(0, 0, 0), Vector3.UP)
	model_camera.fov = 35
	model_viewport.add_child(model_camera)

func _create_inventory_panel() -> Panel:
	var panel = Panel.new()
	panel.custom_minimum_size = Vector2(520, 450)

	# 面板背景样式
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.1, 0.1, 0.95)  # Dark background similar to Minecraft
	style.border_width_left = 2
	style.border_width_top = 2
	style.border_width_right = 2
	style.border_width_bottom = 2
	style.border_color = Color(0.7, 0.7, 0.7, 1)  # Light gray border
	style.corner_radius_top_left = 0
	style.corner_radius_top_right = 0
	style.corner_radius_bottom_left = 0
	style.corner_radius_bottom_right = 0
	panel.add_theme_stylebox_override("panel", style)

	var vbox = VBoxContainer.new()
	vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	vbox.add_theme_constant_override("separation", 12)
	vbox.add_theme_constant_override("margin_left", 15)
	vbox.add_theme_constant_override("margin_top", 15)
	vbox.add_theme_constant_override("margin_right", 15)
	vbox.add_theme_constant_override("margin_bottom", 15)
	panel.add_child(vbox)

	# 背包标题
	var inventory_title = Label.new()
	inventory_title.text = "背包"
	inventory_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	inventory_title.add_theme_font_size_override("font_size", 18)
	inventory_title.add_theme_color_override("font_color", Color(0.9, 0.9, 0.9))
	vbox.add_child(inventory_title)

	# 4*9 背包网格
	var grid = GridContainer.new()
	grid.columns = 9
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	vbox.add_child(grid)

	# 创建36个背包格子
	for i in range(36):
		var slot = _create_slot()
		slot.slot_clicked.connect(_on_slot_clicked)
		slot.slot_dragged.connect(_on_slot_dragged)
		slot.slot_dropped.connect(_on_slot_dropped)
		grid.add_child(slot)
		inventory_slots.append(slot)

	return panel

func _create_equipment_slot(equip_name: String) -> Dictionary:
	var container = HBoxContainer.new()
	container.add_theme_constant_override("separation", 8)

	# 标签
	var label = Label.new()
	label.text = equip_name
	label.custom_minimum_size = Vector2(50, 0)
	label.add_theme_font_size_override("font_size", 14)
	label.add_theme_color_override("font_color", Color(0.7, 0.7, 0.7))
	container.add_child(label)

	# 格子
	var slot = _create_slot()
	container.add_child(slot)

	return {"container": container, "slot": slot}

func _create_action_button(button_text: String) -> Button:
	var button = Button.new()
	button.text = button_text
	button.custom_minimum_size = Vector2(SLOT_SIZE, SLOT_SIZE)
	button.add_theme_font_size_override("font_size", 14)
	button.add_theme_color_override("font_color", Color(0.9, 0.9, 0.9))

	# 按钮背景样式
	var normal_style = StyleBoxFlat.new()
	normal_style.bg_color = Color(0.2, 0.25, 0.35, 0.9)
	normal_style.border_width_left = 2
	normal_style.border_width_top = 2
	normal_style.border_width_right = 2
	normal_style.border_width_bottom = 2
	normal_style.border_color = Color(0.4, 0.45, 0.55, 1)
	normal_style.corner_radius_top_left = 6
	normal_style.corner_radius_top_right = 6
	normal_style.corner_radius_bottom_left = 6
	normal_style.corner_radius_bottom_right = 6
	button.add_theme_stylebox_override("normal", normal_style)

	var hover_style = normal_style.duplicate()
	hover_style.bg_color = Color(0.25, 0.3, 0.4, 0.9)
	button.add_theme_stylebox_override("hover", hover_style)

	var pressed_style = normal_style.duplicate()
	pressed_style.bg_color = Color(0.15, 0.2, 0.3, 0.9)
	button.add_theme_stylebox_override("pressed", pressed_style)

	return button

func _on_pet_summon_pressed():
	pet_summon_clicked.emit()

func _create_slot() -> InventorySlotUI:
	var slot = InventorySlotUI.new()
	slot.custom_minimum_size = Vector2(SLOT_SIZE, SLOT_SIZE)
	return slot

func setup(p_inventory: Inventory):
	inventory = p_inventory
	inventory.inventory_changed.connect(_on_inventory_changed)

	# 设置背包格子的 inventory 引用
	for i in range(inventory_slots.size()):
		var is_linked = (i >= 27)
		inventory_slots[i].setup(inventory, i, false, false, -1, is_linked)

	# 设置装备槽的 inventory 引用
	# equipment_slots 顺序：盾牌(4), 头盔(0), 胸甲(1), 裤甲(2), 靴子(3), 背包(5), 鞘翅(6)
	var equipment_types = [4, 0, 1, 2, 3, 5, 6]
	for i in range(equipment_slots.size()):
		equipment_slots[i].setup(inventory, 0, false, true, equipment_types[i])

	_refresh_all_slots()

func set_player(p_player: PlayerController):
	player = p_player

func toggle():
	main_container.visible = not main_container.visible
	inventory_toggled.emit(main_container.visible)

func is_inventory_visible() -> bool:
	return main_container.visible

func _refresh_all_slots():
	for slot in inventory_slots:
		slot.update_display()
	for slot in equipment_slots:
		slot.update_display()

func _on_inventory_changed():
	_refresh_all_slots()

func _on_slot_clicked(inventory_type: bool, index: int, button: int):
	pass

var drag_source_inventory: bool = false
var drag_source_index: int = 0
var drag_source_is_linked: bool = false

func _on_slot_dragged(inventory_type: bool, index: int):
	drag_source_inventory = inventory_type
	drag_source_index = index
	drag_source_is_linked = not inventory_type and index >= 27

	var slot: ItemSlot
	if inventory_type:
		slot = inventory.get_hotbar_item(index)
	elif index >= 27:
		slot = inventory.get_inventory_linked_hotbar(index)
	else:
		slot = inventory.get_inventory_item(index)

	if slot and not slot.is_empty():
		var data = slot.get_item_data()
		if data.icon_path and ResourceLoader.exists(data.icon_path):
			dragged_texture.texture = load(data.icon_path)
		else:
			dragged_texture.modulate = data.color
		dragged_texture.visible = true

func _on_slot_dropped(inventory_type: bool, index: int):
	if inventory_type != drag_source_inventory or index != drag_source_index:
		var target_is_linked = not inventory_type and index >= 27

		if drag_source_is_linked and target_is_linked:
			var hotbar_from = drag_source_index - 26
			var hotbar_to = index - 26
			inventory.swap_slots(true, hotbar_from, true, hotbar_to)
		elif drag_source_is_linked:
			var hotbar_from = drag_source_index - 26
			inventory.move_item(true, hotbar_from, false, index)
		elif target_is_linked:
			var hotbar_to = index - 26
			inventory.move_item(false, drag_source_index, true, hotbar_to)
		else:
			inventory.move_item(drag_source_inventory, drag_source_index, inventory_type, index)

	dragged_texture.visible = false
	_refresh_all_slots()

func _process(delta):
	if dragged_texture.visible:
		dragged_texture.position = get_viewport().get_mouse_position() - Vector2(SLOT_SIZE / 2, SLOT_SIZE / 2)

	# 旋转3D模型
	if model_root and main_container.visible:
		model_rotation += delta * 30
		model_root.rotation_degrees.y = model_rotation
