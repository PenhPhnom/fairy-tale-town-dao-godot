## 设置面板UI
extends Control

var settings: RefCounted

# UI组件
var panel: Panel
var title_label: Label
var render_distance_label: Label
var render_distance_buttons: HBoxContainer
var chunk_count_label: Label
var chunks_per_frame_label: Label
var chunks_per_frame_buttons: HBoxContainer
var close_button: Button

# 回调
var on_settings_changed: Callable

func _ready():
	# 确保UI已初始化
	if panel == null:
		_setup_ui()

func _setup_ui():
	# 主面板 - 使用窗口大小居中
	panel = Panel.new()
	panel.custom_minimum_size = Vector2(450, 380)
	
	# 尝试获取视口大小，如果失败则使用默认值
	var screen_size = Vector2(1280, 720)  # 默认值
	if get_viewport():
		screen_size = get_viewport().get_visible_rect().size
	
	panel.position = (screen_size - panel.custom_minimum_size) / 2
	add_child(panel)
	
	# 标题
	title_label = Label.new()
	title_label.text = "性能设置"
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.add_theme_font_size_override("font_size", 20)
	title_label.position = Vector2(0, 15)
	title_label.size = Vector2(450, 30)
	panel.add_child(title_label)
	
	# 渲染距离标签
	render_distance_label = Label.new()
	render_distance_label.text = "渲染距离:"
	render_distance_label.position = Vector2(20, 55)
	render_distance_label.size = Vector2(150, 25)
	panel.add_child(render_distance_label)
	
	# 渲染距离按钮组
	render_distance_buttons = HBoxContainer.new()
	render_distance_buttons.position = Vector2(20, 85)
	render_distance_buttons.size = Vector2(410, 35)
	panel.add_child(render_distance_buttons)
	
	# 创建渲染距离按钮
	for i in range(2, 7):  # 2-6
		var btn = Button.new()
		btn.text = str(i)
		btn.custom_minimum_size = Vector2(50, 30)
		btn.tooltip_text = "渲染距离 " + str(i)
		btn.pressed.connect(_on_render_distance_button_pressed.bind(i))
		render_distance_buttons.add_child(btn)
	
	# 区块数量显示
	chunk_count_label = Label.new()
	chunk_count_label.text = "预计加载区块: --"
	chunk_count_label.position = Vector2(20, 125)
	chunk_count_label.size = Vector2(410, 25)
	panel.add_child(chunk_count_label)
	
	# 每帧加载数标签
	chunks_per_frame_label = Label.new()
	chunks_per_frame_label.text = "每帧加载区块数:"
	chunks_per_frame_label.position = Vector2(20, 160)
	chunks_per_frame_label.size = Vector2(150, 25)
	panel.add_child(chunks_per_frame_label)
	
	# 每帧加载数按钮组
	chunks_per_frame_buttons = HBoxContainer.new()
	chunks_per_frame_buttons.position = Vector2(20, 190)
	chunks_per_frame_buttons.size = Vector2(410, 35)
	panel.add_child(chunks_per_frame_buttons)
	
	# 创建每帧加载数按钮
	for i in range(1, 5):
		var btn = Button.new()
		btn.text = str(i)
		btn.custom_minimum_size = Vector2(50, 30)
		btn.tooltip_text = "每帧加载 " + str(i) + " 个区块"
		if i == 1:
			btn.tooltip_text += " (最流畅)"
		elif i == 4:
			btn.tooltip_text += " (最快加载，可能卡顿)"
		btn.pressed.connect(_on_chunks_per_frame_button_pressed.bind(i))
		chunks_per_frame_buttons.add_child(btn)
	
	# 性能提示
	var tip_label = Label.new()
	tip_label.text = "提示:\n- 渲染距离越大，视野越远但需要更多性能\n- 每帧加载数越高，地形生成越快但可能卡顿\n- 如果游戏卡顿，请降低这些设置"
	tip_label.position = Vector2(20, 235)
	tip_label.size = Vector2(410, 80)
	tip_label.add_theme_color_override("font_color", Color(0.7, 0.7, 0.7))
	panel.add_child(tip_label)
	
	# 关闭按钮
	close_button = Button.new()
	close_button.text = "关闭"
	close_button.position = Vector2(175, 320)
	close_button.size = Vector2(100, 35)
	close_button.pressed.connect(_on_close_pressed)
	panel.add_child(close_button)
	
	# 更新显示
	_update_display()

func setup(p_settings: RefCounted):
	settings = p_settings
	_update_display()

func _update_display():
	if not settings:
		return
	
	# 确保UI组件已创建
	if not panel:
		_setup_ui()
	
	if render_distance_label:
		render_distance_label.text = "渲染距离: " + settings.get_render_distance_name()
	if chunk_count_label:
		chunk_count_label.text = "预计加载区块: " + str(settings.get_estimated_chunk_count()) + " 个"
	if chunks_per_frame_label:
		chunks_per_frame_label.text = "每帧加载区块数: " + str(settings.max_chunks_per_frame)

func _on_render_distance_button_pressed(distance: int):
	if settings:
		settings.set_render_distance(distance)
		settings.save_settings()
		_update_display()
		
		# 通知设置已更改
		if on_settings_changed.is_valid():
			on_settings_changed.call()

func _on_chunks_per_frame_button_pressed(value: int):
	if settings:
		settings.max_chunks_per_frame = value
		settings.save_settings()
		_update_display()

func _on_close_pressed():
	visible = false

func toggle():
	visible = not visible
	if visible:
		# 确保面板位置正确（窗口大小可能已改变）
		if panel and get_viewport():
			var screen_size = get_viewport().get_visible_rect().size
			if screen_size.x > 0 and screen_size.y > 0:
				panel.position = (screen_size - panel.custom_minimum_size) / 2
		_update_display()
