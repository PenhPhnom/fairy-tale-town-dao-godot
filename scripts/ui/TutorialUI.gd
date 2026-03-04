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
	# 创建主面板（居中）
	var panel = Panel.new()
	panel.custom_minimum_size = Vector2(400, 500)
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
	
	# 标题栏
	var title_bar = HBoxContainer.new()
	title_bar.custom_minimum_size = Vector2(0, 40)
	title_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_child(title_bar)
	
	title_label = Label.new()
	title_label.text = "操作教程"
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_label.add_theme_font_size_override("font_size", 22)
	title_label.add_theme_color_override("font_color", Color(0.9, 0.9, 0.9))
	title_bar.add_child(title_label)
	
	# 关闭按钮
	var close_button = Button.new()
	close_button.text = "×"
	close_button.custom_minimum_size = Vector2(30, 30)
	close_button.pressed.connect(close)
	title_bar.add_child(close_button)
	
	# 内容区域（滚动）
	var content_margin = MarginContainer.new()
	content_margin.add_theme_constant_override("margin_left", 15)
	content_margin.add_theme_constant_override("margin_right", 15)
	content_margin.add_theme_constant_override("margin_top", 10)
	content_margin.add_theme_constant_override("margin_bottom", 15)
	content_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.add_child(content_margin)
	
	scroll_container = ScrollContainer.new()
	scroll_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content_margin.add_child(scroll_container)
	
	vbox = VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll_container.add_child(vbox)
	
	# 添加操作说明
	_add_tutorial_items()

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
	
	for line in lines:
		var item_container = VBoxContainer.new()
		item_container.add_theme_constant_override("separation", 2)
		item_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		
		var desc = Label.new()
		desc.text = line
		desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		desc.add_theme_font_size_override("font_size", 18)
		desc.add_theme_color_override("font_color", Color(0.9, 0.9, 0.9))
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		item_container.add_child(desc)
		
		var separator = HSeparator.new()
		separator.add_theme_constant_override("separation", 10)
		item_container.add_child(separator)
		
		vbox.add_child(item_container)

## 打开窗口（可外部调用）
func open_tutorial() -> void:
	open()

## 关闭窗口
func close_tutorial() -> void:
	close()