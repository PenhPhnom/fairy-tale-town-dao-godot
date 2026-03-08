## 玩家控制器 - 圆柱体（Godot 4.6.1 终极最终版）
class_name PlayerController
extends CharacterBody3D

const TutorialUI = preload("res://scripts/ui/TutorialUI.gd")

## 疾跑移动速度（100%速度）
const BASE_SPEED: float = 8.0
## 正常移动速度（统一定义）
const NORMAL_SPEED: float = 5.0
var move_speed: float = NORMAL_SPEED
var jump_velocity: float = 6.0
var gravity: float = 20.0
var player_height: float = 1.8
var player_radius: float = 0.4
var camera_distance: float = 2.5
var camera_yaw: float = 0.0
var camera_pitch: float = -0.2

# 加速跑相关
var last_w_press_time: float = 0.0
var double_click_threshold: float = 0.3
var is_sprinting: bool = false
var w_release_timer: float = 0.0
const W_RELEASE_THRESHOLD: float = 0.5  # 允许的W键释放时间阈值

var camera: Camera3D
var player_mesh: MeshInstance3D
var shadow_mesh: MeshInstance3D
var game_manager: GameManager
var is_first_person: bool = true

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
var shake_amount: float = 0.1
var shake_speed: float = 10.0
var shake_time: float = 0.0

# 攻击动画默认位置
var left_hand_default_pos: Vector3 = Vector3(-0.35, -0.25, -0.4)
var left_hand_default_rot: Vector3 = Vector3(0.3, 0.2, 0)
var right_hand_default_pos: Vector3 = Vector3(0.35, -0.25, -0.4)
var right_hand_default_rot: Vector3 = Vector3(0.3, -0.2, 0)

var left_hand_attacking: bool = false
var right_hand_attacking: bool = false
var left_attack_time: float = 0.0
var right_attack_time: float = 0.0
var attack_duration: float = 0.3

## 破坏/放置范围
const REACH_DISTANCE: float = 5.0

func _ready():
	_setup_collision()
	_setup_mesh()
	_setup_camera()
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
	col.position = Vector3(0, player_height / 2, 0)
	add_child(col)
	
	collision_layer = 1
	collision_mask = 1

func _setup_mesh():
	# 主玩家mesh
	player_mesh = MeshInstance3D.new()
	var mesh = CylinderMesh.new()
	mesh.top_radius = player_radius
	mesh.bottom_radius = player_radius
	mesh.height = player_height
	player_mesh.mesh = mesh
	
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color(0.9, 0.1, 0.1)
	player_mesh.material_override = mat
	player_mesh.position = Vector3(0, player_height / 2, 0)
	add_child(player_mesh)
	
	# 影子专用mesh
	shadow_mesh = MeshInstance3D.new()
	var shadow_cylinder = CylinderMesh.new()
	shadow_cylinder.top_radius = player_radius
	shadow_cylinder.bottom_radius = player_radius
	shadow_cylinder.height = player_height
	shadow_mesh.mesh = shadow_cylinder
	shadow_mesh.position = Vector3(0, player_height / 2, 0)
	shadow_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	shadow_mesh.visible = false
	add_child(shadow_mesh)

func _setup_camera():
	camera = Camera3D.new()
	camera.current = true
	camera.near = 0.01
	camera.far = 500
	add_child(camera)
	
	_setup_crosshair()
	_setup_coordinate_display()
	_setup_hands()

func _setup_crosshair():
	var canvas = CanvasLayer.new()
	canvas.layer = 10
	add_child(canvas)
	
	crosshair = Control.new()
	crosshair.set_anchors_preset(Control.PRESET_FULL_RECT)
	canvas.add_child(crosshair)
	
	# 4.6.1 数值写法完全兼容（最稳定）
	var crosshair_label = Label.new()
	crosshair_label.text = "+"
	crosshair_label.horizontal_alignment = 1  # 1 = 水平居中
	crosshair_label.vertical_alignment = 1    # 1 = 垂直居中
	crosshair_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	crosshair_label.add_theme_font_size_override("font_size", 24)
	crosshair_label.add_theme_color_override("font_color", Color.WHITE)
	crosshair.add_child(crosshair_label)
	
	crosshair.visible = false

func _setup_coordinate_display():
	var canvas = CanvasLayer.new()
	canvas.layer = 11
	add_child(canvas)
	
	var container = Control.new()
	container.set_anchors_preset(Control.PRESET_TOP_LEFT)
	container.offset_top = 10
	container.offset_left = 10
	container.size = Vector2(200, 40)
	canvas.add_child(container)
	
	# 4.6.1 数值写法完全兼容
	coordinate_label = Label.new()
	coordinate_label.text = "坐标: (0, 0, 0)"
	coordinate_label.horizontal_alignment = 0  # 0 = 水平左对齐
	coordinate_label.vertical_alignment = 0    # 0 = 垂直顶部对齐
	coordinate_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	coordinate_label.add_theme_font_size_override("font_size", 18)
	coordinate_label.add_theme_color_override("font_color", Color.WHITE)
	container.add_child(coordinate_label)

func _setup_hands():
	# 左手（修复4.6.1中会报错的笔误）
	left_hand = MeshInstance3D.new()
	var left_box = BoxMesh.new()
	left_box.size = Vector3(0.15, 0.25, 0.5)
	left_hand.mesh = left_box
	var left_mat = StandardMaterial3D.new()
	left_mat.albedo_color = Color(0.95, 0.75, 0.65)
	left_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	left_hand.material_override = left_mat  # 修复笔误：left_mat而非mat
	left_hand.position = left_hand_default_pos
	left_hand.rotation = left_hand_default_rot
	left_hand.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	camera.add_child(left_hand)
	
	# 右手（修复4.6.1中会报错的笔误）
	right_hand = MeshInstance3D.new()
	var right_box = BoxMesh.new()
	right_box.size = Vector3(0.15, 0.25, 0.5)
	right_hand.mesh = right_box
	var right_mat = StandardMaterial3D.new()
	right_mat.albedo_color = Color(0.95, 0.75, 0.65)
	right_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	right_hand.material_override = right_mat  # 修复笔误：right_mat而非mat
	right_hand.position = right_hand_default_pos
	right_hand.rotation = right_hand_default_rot
	right_hand.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	camera.add_child(right_hand)
	
	left_hand.visible = false
	right_hand.visible = false

func _input(event):
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		camera_yaw -= event.relative.x * 0.003
		camera_pitch -= event.relative.y * 0.003
		camera_pitch = clamp(camera_pitch, -1.5, 1.5)
	
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_W:
			# 使用 Time.get_ticks_msec() 获取毫秒时间戳
			var current_time = Time.get_ticks_msec() / 1000.0
			var time_diff = current_time - last_w_press_time

			if time_diff < double_click_threshold and time_diff > 0.05:
				is_sprinting = true
				move_speed = BASE_SPEED
				w_release_timer = 0.0
				print("  -> Double click! Sprint ON, speed: ", move_speed)
			last_w_press_time = current_time
		
		if event.keycode == KEY_V:
			is_first_person = not is_first_person
			print("View mode changed to: ", "First" if is_first_person else "Third")
		if event.keycode == KEY_ESCAPE:
			if inventory_ui and inventory_ui.is_inventory_visible():
				inventory_ui.toggle()
			else:
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		if event.keycode == KEY_E:
			if inventory_ui:
				inventory_ui.toggle()
		if event.keycode == KEY_T:
			if tutorial_ui:
				tutorial_ui.toggle()
	
	if event is InputEventMouseButton and event.pressed:
		if inventory_ui and inventory_ui.is_inventory_visible():
			return

		if Input.mouse_mode == Input.MOUSE_MODE_VISIBLE:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		elif is_first_person:
			if event.button_index == MOUSE_BUTTON_LEFT:
				break_block()
			elif event.button_index == MOUSE_BUTTON_RIGHT:
				place_block()
	elif event is InputEventMouseButton and not event.pressed:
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
	
	if is_sprinting:
		var is_loading = game_manager and game_manager.is_async_loading
		shake_amount = 0.2
		if Input.is_key_pressed(KEY_W):
			w_release_timer = 0.0
			shake_amount = 0.1
		else:
			if not is_loading:
				w_release_timer += delta
				if w_release_timer >= W_RELEASE_THRESHOLD:
					is_sprinting = false
					move_speed = NORMAL_SPEED
					w_release_timer = 0.0
					print("W released, sprint OFF, speed: ", move_speed)
			# 如果正在加载，则忽略输入丢失，保持 w_release_timer 不变
	
	if not is_sprinting:
		move_speed = NORMAL_SPEED
		shake_amount = 0.1
	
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
	
	if is_on_floor() and velocity.length() > 0.1:
		shake_time += delta * shake_speed
	else:
		shake_time = 0.0

func _update_camera():
	rotation.y = camera_yaw
	
	var target_pos: Vector3
	var shake_offset = Vector3.ZERO
	if shake_time > 0.0:
		shake_offset = Vector3(
			sin(shake_time * 2.0) * shake_amount,
			sin(shake_time * 3.0) * shake_amount * 0.5,
			0.0
		)
	
	if is_first_person:
		target_pos = Vector3(0, player_height - 0.2, 0)
		camera.rotation = Vector3(camera_pitch, 0, 0)
		camera.global_position = global_position + target_pos + shake_offset
		
		player_mesh.visible = false
		shadow_mesh.visible = true
		crosshair.visible = true
		left_hand.visible = true
		right_hand.visible = true
	else:
		target_pos = Vector3(0, 1.6, camera_distance)
		target_pos = target_pos.rotated(Vector3.UP, camera_yaw)
		camera.global_position = global_position + target_pos
		camera.look_at(global_position + Vector3(0, 1.0, 0))
		
		player_mesh.visible = true
		shadow_mesh.visible = false
		crosshair.visible = false
		left_hand.visible = false
		right_hand.visible = false

func _setup_inventory():
	inventory = Inventory.new()

	hotbar_ui = HotbarUI.new()
	add_child(hotbar_ui)
	hotbar_ui.setup(inventory)

	inventory_ui = InventoryUI.new()
	add_child(inventory_ui)
	inventory_ui.setup(inventory)
	inventory_ui.set_player(self)

	inventory_ui.inventory_toggled.connect(_on_inventory_toggled)
	inventory_ui.pet_summon_clicked.connect(_on_pet_summon_clicked)
	
	tutorial_ui = TutorialUI.new()
	add_child(tutorial_ui)
	
	if not tutorial_ui.is_node_ready():
		await tutorial_ui.ready

	print("TutorialUI created, vbox: ", tutorial_ui.vbox)

func _on_inventory_toggled(visible: bool):
	if visible:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		crosshair.visible = false
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _on_pet_summon_clicked():
	print("宠物召唤!")

func _update_attack_animation(delta):
	if not is_first_person:
		return
	
	right_hand_attacking = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	left_hand_attacking = Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
	
	if left_hand_attacking:
		left_attack_time += delta
		var t = fmod(left_attack_time, attack_duration) / attack_duration
		var swing_progress = sin(t * PI)
		left_hand.position = left_hand_default_pos + Vector3(0.15, -0.1, -0.25) * swing_progress
		left_hand.rotation = left_hand_default_rot + Vector3(-0.8, -0.2, 0) * swing_progress
	else:
		left_hand.position = left_hand_default_pos
		left_hand.rotation = left_hand_default_rot
	
	if right_hand_attacking:
		right_attack_time += delta
		var t = fmod(right_attack_time, attack_duration) / attack_duration
		var swing_progress = sin(t * PI)
		right_hand.position = right_hand_default_pos + Vector3(-0.15, -0.1, -0.25) * swing_progress
		right_hand.rotation = right_hand_default_rot + Vector3(-0.8, 0.2, 0) * swing_progress
	else:
		right_hand.position = right_hand_default_pos
		right_hand.rotation = right_hand_default_rot

func get_look_at_block() -> Dictionary:
	if not game_manager:
		return {"has_block": false}

	var ray_origin = camera.global_position
	var ray_direction = -camera.global_transform.basis.z

	var step = 0.1
	var max_distance = REACH_DISTANCE
	var current_pos = ray_origin
	
	for i in range(int(max_distance / step)):
		current_pos += ray_direction * step
		
		var block_pos = Vector3i(
			int(floor(current_pos.x)),
			int(floor(current_pos.y)),
			int(floor(current_pos.z))
		)
		
		var result = game_manager.get_block_at_position(block_pos)
		var block_id = result.get("block_id", BlockType.AIR)
		
		if block_id != BlockType.AIR:
			var prev_pos = current_pos - ray_direction * step
			var prev_block = Vector3i(int(floor(prev_pos.x)), int(floor(prev_pos.y)), int(floor(prev_pos.z)))
			var normal = Vector3.ZERO
			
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

func break_block():
	var result = get_look_at_block()
	if result.has_block:
		game_manager.break_block(result.block_pos)

func place_block():
	var result = get_look_at_block()
	if result.has_block:
		var block_to_place = BlockType.STONE
		
		if inventory:
			var selected_slot = inventory.selected_hotbar_slot
			var hotbar_item = inventory.get_hotbar_item(selected_slot)
			if hotbar_item and hotbar_item.item_id > 0:
				block_to_place = hotbar_item.item_id
		
		var hit_normal = result.get("hit_normal", Vector3.UP)
		var place_pos = result.block_pos + Vector3i(
			int(round(hit_normal.x)),
			int(round(hit_normal.y)),
			int(round(hit_normal.z))
		)
		
		var dist_to_player = Vector3(place_pos).distance_to(global_position)
		if dist_to_player < 1.0:
			return
		
		var success = game_manager.place_block(place_pos, block_to_place)
		if success:
			pass

func _update_coordinate_display():
	if coordinate_label:
		var pos = global_position
		coordinate_label.text = "坐标: (%.1f, %.1f, %.1f)" % [pos.x, pos.y, pos.z]