## 操作教程弹窗
class_name TutorialUI
extends BaseWindow

## 标题文本
var title_label: Label
## 滚动容器
var scroll_container: ScrollContainer
## 内容容器
var vbox: VBoxContainer

func _create_content() -> void:
	# 创建主面板
	var panel = Panel.new()
	panel.custom_minimum_size = Vector2(400, 500)
	panel.size = Vector2(400, 500)
	panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.1, 0.1, 0.95)
	style.border_width_left = 2
	style.border_width_top = 2
	style.border_width_right = 2
	style.border_width_bottom = 2
	style.border_color = Color(0.7, 0.7, 0.7, 1)
	style.corner_radius_top_left = 8
	style.corner_radius_top_right = 8
	style.corner_radius_bottom_left = 8
	style.corner_radius_bottom_right = 8
	panel.add_theme_stylebox_override("panel", style)
	
	get_content_container().add_child(panel)
	
	# 主布局容器
	var main_vbox = VBoxContainer.new()
	main_vbox.custom_minimum_size = Vector2(400, 500)
	panel.add_child(main_vbox)
	
	# 标题区域
	var title_label = Label.new()
	title_label.text = "操作教程"
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.add_theme_font_size_override("font_size", 24)
	title_label.add_theme_color_override("font_color", Color(0.9, 0.9, 0.9))
	title_label.custom_minimum_size = Vector2(400, 50)
	main_vbox.add_child(title_label)
	
	# 分隔线
	var title_sep = HSeparator.new()
	main_vbox.add_child(title_sep)
	
	# 内容区域（滚动）
	scroll_container = ScrollContainer.new()
	scroll_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll_container.custom_minimum_size = Vector2(400, 400)
	scroll_container.mouse_filter = Control.MOUSE_FILTER_STOP  # 拦截鼠标事件
	main_vbox.add_child(scroll_container)
	
	vbox = VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll_container.add_child(vbox)
	
	# 添加操作说明
	_add_tutorial_items()

## 处理输入事件
func _input(event: InputEvent) -> void:
	# 只在窗口可见时拦截滚轮
	if not visible:
		return
		
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			scroll_container.scroll_vertical -= 40
			get_viewport().set_input_as_handled()
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			scroll_container.scroll_vertical += 40
			get_viewport().set_input_as_handled()

## 添加教程条目
func _add_tutorial_items() -> void:
	var lines = [
		"WASD - 移动",
		"鼠标 - 转向",
		"空格 - 跳跃",
		"V - 切换视角",
		"E - 打开背包",
		"滚轮 - 切换快捷栏",
		"左键 - 破坏方块",
		"右键 - 放置方块",
		"F1 - 热重载",
		"F2 - 性能设置",
		"ESC - 释放鼠标",
	]
	
	for i in range(lines.size()):
		var line = lines[i]
		
		# 为每个条目创建标签
		var desc = Label.new()
		desc.text = line
		desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		desc.add_theme_font_size_override("font_size", 18)
		desc.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0))
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.custom_minimum_size = Vector2(370, 30)
		vbox.add_child(desc)
		
		# 添加分隔线（最后一个不加）
		if i < lines.size() - 1:
			var separator = HSeparator.new()
			separator.add_theme_constant_override("separation", 8)
			vbox.add_child(separator)

## 打开窗口
func open_tutorial() -> void:
	open()

## 关闭窗口
func close_tutorial() -> void:
	close()