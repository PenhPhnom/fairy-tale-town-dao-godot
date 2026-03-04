## 玩家控制器 - 圆柱体
class_name PlayerController
extends CharacterBody3D

const TutorialUI = preload("res://scripts/ui/TutorialUI.gd")

var move_speed: float = 5.0
var jump_velocity: float = 6.0
var gravity: float = 20.0
var player_height: float = 1.8
var player_radius: float = 0.4
var camera_distance: float = 2.5
var camera_yaw: float = 0.0
var camera_pitch: float = -0.2

var camera: Camera3D
var player_mesh: MeshInstance3D
var shadow_mesh: MeshInstance3D  # 专门用于投射影子
var game_manager: GameManager
var is_first_person: bool = true  # 默认第一人称

# 背包系统
var inventory: Inventory
var hotbar_ui: HotbarUI
var inventory_ui: InventoryUI

# 第一人称UI
var crosshair: Control
var left_hand: MeshInstance3D
var right_hand: MeshInstance3D
var coordinate_label: Label
# 教程UI
var tutorial_ui: TutorialUI

# 镜头晃动效果
var shake_amount: float = 0.1  # 晃动幅度
var shake_speed: float = 10.0   # 晃动速度
var shake_time: float = 0.0

# 攻击动画默认位置
var left_hand_default_pos: Vector3 = Vector3(-0.35, -0.25, -0.4)
var left_hand_default_rot: Vector3 = Vector3(0.3, 0.2, 0)  # 手掌朝上
var right_hand_default_pos: Vector3 = Vector3(0.35, -0.25, -0.4)
var right_hand_default_rot: Vector3 = Vector3(0.3, -0.2, 0)  # 手掌朝上

var left_hand_attacking: bool = false
var right_hand_attacking: bool = false
var left_attack_time: float = 0.0
var right_attack_time: float = 0.0
var attack_duration: float = 0.3  # 攻击动画时长

## 破坏/放置范围
const REACH_DISTANCE: float = 5.0

func _ready():
	_setup_collision()
	_setup_mesh()
	_setup_camera()

	# 初始化背包系统
	_setup_inventory()

	game_manager = GameManager.instance
	if game_manager:
		game_manager.set_player(self)

	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _setup_collision():
	var col = CollisionShape3D.new()
	var shape = CapsuleShape3D.new()
	shape.radius = player_radius
	shape.height = player_height
	col.shape = shape
	col.position.y = player_height / 2
	add_child(col)
	
	# 设置碰撞层（第1层与世界碰撞）
	collision_layer = 1
	collision_mask = 1

func _setup_mesh():
	# 主玩家mesh（第三人称可见）
	player_mesh = MeshInstance3D.new()
	var mesh = CylinderMesh.new()
	mesh.top_radius = player_radius
	mesh.bottom_radius = player_radius
	mesh.height = player_height
	player_mesh.mesh = mesh
	
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color(0.9, 0.1, 0.1)
	player_mesh.material_override = mat
	player_mesh.position.y = player_height / 2
	add_child(player_mesh)
	
	# 影子专用mesh（第一人称时使用，只投射影子不可见）
	shadow_mesh = MeshInstance3D.new()
	var shadow_cylinder = CylinderMesh.new()
	shadow_cylinder.top_radius = player_radius
	shadow_cylinder.bottom_radius = player_radius
	shadow_cylinder.height = player_height
	shadow_mesh.mesh = shadow_cylinder
	shadow_mesh.position.y = player_height / 2
	shadow_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	shadow_mesh.visible = false
	add_child(shadow_mesh)

func _setup_camera():
	camera = Camera3D.new()
	camera.current = true
	camera.near = 0.01
	camera.far = 500
	add_child(camera)
	
	# 创建准星UI
	_setup_crosshair()
	# 创建坐标显示UI
	_setup_coordinate_display()
	# 创建手
	_setup_hands()

func _setup_crosshair():
	var canvas = CanvasLayer.new()
	canvas.layer = 10
	add_child(canvas)
	
	crosshair = Control.new()
	crosshair.set_anchors_preset(Control.PRESET_FULL_RECT)
	canvas.add_child(crosshair)
	
	# 使用简单的Label作为准星（更稳定）
	var crosshair_label = Label.new()
	crosshair_label.text = "+"
	crosshair_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	crosshair_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	crosshair_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	crosshair_label.add_theme_font_size_override("font_size", 24)
	crosshair_label.add_theme_color_override("font_color", Color.WHITE)
	crosshair.add_child(crosshair_label)
	
	crosshair.visible = false

func _setup_coordinate_display():
	var canvas = CanvasLayer.new()
	canvas.layer = 11  # 在准星之上
	add_child(canvas)
	
	var container = Control.new()
	container.set_anchors_preset(Control.PRESET_TOP_LEFT)
	container.set_offset(1, 10)  # 顶部
	container.set_offset(0, 10)  # 左侧
	container.size = Vector2(200, 40)
	canvas.add_child(container)
	
	coordinate_label = Label.new()
	coordinate_label.text = "坐标: (0, 0, 0)"
	coordinate_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	coordinate_label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	coordinate_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	coordinate_label.add_theme_font_size_override("font_size", 18)
	coordinate_label.add_theme_color_override("font_color", Color.WHITE)
	container.add_child(coordinate_label)
	


func _setup_hands():
	# 左手
	left_hand = MeshInstance3D.new()
	var left_box = BoxMesh.new()
	left_box.size = Vector3(0.15, 0.25, 0.5)
	left_hand.mesh = left_box
	var left_mat = StandardMaterial3D.new()
	left_mat.albedo_color = Color(0.95, 0.75, 0.65)
	left_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED  # 无光照模式，完全不受阴影影响
	left_hand.material_override = left_mat
	left_hand.position = Vector3(-0.35, -0.25, -0.4)
	left_hand.rotation = Vector3(0.3, 0.2, 0)  # 手掌朝上
	left_hand.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	camera.add_child(left_hand)
	
	# 右手
	right_hand = MeshInstance3D.new()
	var right_box = BoxMesh.new()
	right_box.size = Vector3(0.15, 0.25, 0.5)
	right_hand.mesh = right_box
	var right_mat = StandardMaterial3D.new()
	right_mat.albedo_color = Color(0.95, 0.75, 0.65)
	right_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED  # 无光照模式，完全不受阴影影响
	right_hand.material_override = right_mat
	right_hand.position = Vector3(0.35, -0.25, -0.4)
	right_hand.rotation = Vector3(0.3, -0.2, 0)  # 手掌朝上
	right_hand.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	camera.add_child(right_hand)
	
	left_hand.visible = false
	right_hand.visible = false

func _input(event):
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		camera_yaw -= event.relative.x * 0.003
		camera_pitch -= event.relative.y * 0.003
		camera_pitch = clamp(camera_pitch, -1.5, 1.5)
	
	if event is InputEventKey and event.pressed:
		if event.keycode == KEY_V:
			is_first_person = not is_first_person
			print("View mode changed to: ", "First" if is_first_person else "Third")
		if event.keycode == KEY_ESCAPE:
			# 如果背包打开，先关闭背包
			if inventory_ui and inventory_ui.is_inventory_visible():
				inventory_ui.toggle()
			else:
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		# E键打开/关闭背包
		if event.keycode == KEY_E:
			if inventory_ui:
				inventory_ui.toggle()
		# T键打开/关闭操作教程
		if event.keycode == KEY_T:
			if tutorial_ui:
				tutorial_ui.toggle()
	
	if event is InputEventMouseButton and event.pressed:
		# 如果背包打开，禁用鼠标点击
		if inventory_ui and inventory_ui.is_inventory_visible():
			return

		if Input.mouse_mode == Input.MOUSE_MODE_VISIBLE:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		elif is_first_person:
			# 第一人称模式下攻击/破坏方块
			if event.button_index == MOUSE_BUTTON_LEFT:
				break_block()  # 左键破坏方块
			elif event.button_index == MOUSE_BUTTON_RIGHT:
				place_block()  # 右键放置方块
	elif event is InputEventMouseButton and not event.pressed:
		# 滚轮切换快捷栏（只在1-9之间切换）- 使用 not event.pressed 确保滚轮事件被正确处理
		if inventory:
			if event.button_index == MOUSE_BUTTON_WHEEL_UP:
				var current = inventory.selected_hotbar_slot
				if current <= 1:
					inventory.select_hotbar_slot(9)
				else:
					inventory.select_hotbar_slot(current - 1)
			elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				var current = inventory.selected_hotbar_slot
				if current >= 9:
					inventory.select_hotbar_slot(1)
				else:
					inventory.select_hotbar_slot(current + 1)

func _physics_process(delta):
	_update_camera()
	_update_attack_animation(delta)
	_update_coordinate_display()
	
	var input_dir = Vector3.ZERO
	if Input.is_key_pressed(KEY_W): input_dir.z -= 1
	if Input.is_key_pressed(KEY_S): input_dir.z += 1
	if Input.is_key_pressed(KEY_A): input_dir.x -= 1
	if Input.is_key_pressed(KEY_D): input_dir.x += 1
	
	if input_dir.length() > 0:
		input_dir = input_dir.rotated(Vector3.UP, camera_yaw)
		input_dir = input_dir.normalized() * move_speed
	
	velocity.x = input_dir.x
	velocity.z = input_dir.z
	
	if is_on_floor():
		if Input.is_key_pressed(KEY_SPACE):
			velocity.y = jump_velocity
	else:
		velocity.y -= gravity * delta
	
	move_and_slide()
	
	# 镜头晃动效果
	if is_on_floor() and velocity.length() > 0.1:
		shake_time += delta * shake_speed
	else:
		shake_time = 0.0

func _update_camera():
	rotation.y = camera_yaw
	
	var target_pos: Vector3
	
	# 镜头晃动偏移
	var shake_offset = Vector3.ZERO
	if shake_time > 0.0:
		shake_offset = Vector3(
			sin(shake_time * 2.0) * shake_amount,
			sin(shake_time * 3.0) * shake_amount * 0.5,
			0.0
		)
	
	if is_first_person:
		# 第一人称
		target_pos = Vector3(0, player_height - 0.2, 0)
		camera.rotation = Vector3(camera_pitch, 0, 0)
		camera.global_position = global_position + target_pos + shake_offset
		
		# 隐藏玩家mesh，显示影子专用mesh
		if player_mesh:
			player_mesh.visible = false
		if shadow_mesh:
			shadow_mesh.visible = true
		
		# 显示准星和手
		if crosshair:
			crosshair.visible = true
		if left_hand:
			left_hand.visible = true
		if right_hand:
			right_hand.visible = true
	else:
		# 第三人称
		target_pos = Vector3(0, 1.6, camera_distance)
		target_pos = target_pos.rotated(Vector3.UP, camera_yaw)
		camera.global_position = global_position + target_pos
		camera.look_at(global_position + Vector3(0, 1.0, 0))
		
		# 显示玩家mesh，隐藏影子专用mesh
		if player_mesh:
			player_mesh.visible = true
		if shadow_mesh:
			shadow_mesh.visible = false
		
		# 隐藏准星和手
		if crosshair:
			crosshair.visible = false
		if left_hand:
			left_hand.visible = false
		if right_hand:
			right_hand.visible = false

func _setup_inventory():
	# 创建背包数据
	inventory = Inventory.new()

	# 创建快捷栏UI
	hotbar_ui = HotbarUI.new()
	add_child(hotbar_ui)
	hotbar_ui.setup(inventory)

	# 创建背包UI
	inventory_ui = InventoryUI.new()
	add_child(inventory_ui)
	inventory_ui.setup(inventory)
	inventory_ui.set_player(self)

	# 监听背包UI显示状态
	inventory_ui.inventory_toggled.connect(_on_inventory_toggled)

	# 监听宠物召唤按钮
	inventory_ui.pet_summon_clicked.connect(_on_pet_summon_clicked)
	
	# 创建操作教程UI
	tutorial_ui = TutorialUI.new()
	add_child(tutorial_ui)
	
	# 强制调用 ready（确保初始化完成）
	if not tutorial_ui.is_node_ready():
		await tutorial_ui.ready
	
	print("TutorialUI created, vbox: ", tutorial_ui.vbox)

func _on_inventory_toggled(visible: bool):
	if visible:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		# 隐藏准星
		if crosshair:
			crosshair.visible = false
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _on_pet_summon_clicked():
	# TODO: 实现宠物召唤逻辑
	print("宠物召唤!")


func _update_attack_animation(delta):
	if not is_first_person:
		return
	
	# 检测鼠标按键状态
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		right_hand_attacking = true
	else:
		right_hand_attacking = false
	
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		left_hand_attacking = true
	else:
		left_hand_attacking = false
	
	# 更新左手攻击动画
	if left_hand_attacking:
		left_attack_time += delta
		var t = fmod(left_attack_time, attack_duration) / attack_duration
		
		# 攻击动画：向前下方挥动（循环）
		var swing_progress = sin(t * PI)  # 0 -> 1 -> 0
		var attack_pos = left_hand_default_pos + Vector3(0.15, -0.1, -0.25) * swing_progress
		var attack_rot = left_hand_default_rot + Vector3(-0.8, -0.2, 0) * swing_progress
		left_hand.position = attack_pos
		left_hand.rotation = attack_rot
	else:
		# 恢复默认位置
		left_hand.position = left_hand_default_pos
		left_hand.rotation = left_hand_default_rot
	
	# 更新右手攻击动画
	if right_hand_attacking:
		right_attack_time += delta
		var t = fmod(right_attack_time, attack_duration) / attack_duration
		
		# 攻击动画：向前下方挥动（循环）
		var swing_progress = sin(t * PI)  # 0 -> 1 -> 0
		var attack_pos = right_hand_default_pos + Vector3(-0.15, -0.1, -0.25) * swing_progress
		var attack_rot = right_hand_default_rot + Vector3(-0.8, 0.2, 0) * swing_progress
		right_hand.position = attack_pos
		right_hand.rotation = attack_rot
	else:
		# 恢复默认位置
		right_hand.position = right_hand_default_pos
		right_hand.rotation = right_hand_default_rot

## 获取玩家前方看准的方块位置
## 获取准星指向的方块（手动检测，不依赖碰撞体）
func get_look_at_block() -> Dictionary:
	if not game_manager:
		return {"has_block": false}

	# 使用手动射线步进检测方块
	var ray_origin = camera.global_position
	var ray_direction = -camera.global_transform.basis.z

	var step = 0.1  # 每步0.1米，更精确
	var max_distance = REACH_DISTANCE
	var current_pos = ray_origin
	
	# 从近到远检测
	for i in range(int(max_distance / step)):
		current_pos += ray_direction * step
		
		# 转换为方块坐标
		var block_pos = Vector3i(
			int(floor(current_pos.x)),
			int(floor(current_pos.y)),
			int(floor(current_pos.z))
		)
		
		# 检查该位置是否有方块
		var result = game_manager.get_block_at_position(block_pos)
		var block_id = result.get("block_id", BlockType.AIR)
		
		if block_id != BlockType.AIR:
			# 计算法线（基于前一个位置）
			var prev_pos = current_pos - ray_direction * step
			var normal = Vector3.ZERO
			
			# 判断撞击的是哪个面
			var prev_block = Vector3i(int(floor(prev_pos.x)), int(floor(prev_pos.y)), int(floor(prev_pos.z)))
			if prev_block.x != block_pos.x:
				normal.x = sign(prev_block.x - block_pos.x)
			elif prev_block.y != block_pos.y:
				normal.y = sign(prev_block.y - block_pos.y)
			elif prev_block.z != block_pos.z:
				normal.z = sign(prev_block.z - block_pos.z)
			
			return {
				"has_block": true,
				"block_pos": block_pos,
				"block_id": block_id,
				"hit_normal": normal
			}

	return {"has_block": false}

## 破坏方块（左键）
func break_block():
	var result = get_look_at_block()
	if result.has_block:
		game_manager.break_block(result.block_pos)

## 放置方块（右键）
func place_block():
	var result = get_look_at_block()
	if result.has_block:
		# 获取当前选中的方块类型
		var block_to_place = BlockType.STONE  # 默认放置石头
		
		# 如果有库存系统，可以从快捷栏获取方块类型
		if inventory:
			var selected_slot = inventory.selected_hotbar_slot
			var hotbar_item = inventory.get_hotbar_item(selected_slot)
			if hotbar_item and hotbar_item.item_id > 0:
				block_to_place = hotbar_item.item_id
		
		# 使用法线计算放置位置（在被点击方块的旁边）
		var hit_normal = result.get("hit_normal", Vector3.UP)
		var place_pos = result.block_pos + Vector3i(
			int(round(hit_normal.x)),
			int(round(hit_normal.y)),
			int(round(hit_normal.z))
		)
		
		# 确保放置位置不在玩家体内
		var player_pos = global_position
		var dist_to_player = Vector3(place_pos).distance_to(player_pos)
		if dist_to_player < 1.0:
			return  # 太近了，不能放置
		
		var success = game_manager.place_block(place_pos, block_to_place)
		if success:
			pass  # 放置成功

## 更新坐标显示
func _update_coordinate_display():
	if coordinate_label:
		var pos = global_position
		coordinate_label.text = "坐标: (%.1f, %.1f, %.1f)" % [pos.x, pos.y, pos.z]
