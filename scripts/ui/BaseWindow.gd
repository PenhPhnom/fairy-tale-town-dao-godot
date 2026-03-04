## 窗体基类 - 提供事件拦截蒙版，防止事件穿透
class_name BaseWindow
extends CanvasLayer

## 是否启用事件拦截（添加蒙版）
@export var block_input: bool = true
## 蒙版颜色（默认半透明黑色）
@export var mask_color: Color = Color(0, 0, 0, 0.6)

## 内部节点引用
var _mask: ColorRect
var _content_container: Control
var _content: Control = null

signal opened()
signal closed()

func _ready():
	# 创建主容器
	var main_container = Control.new()
	main_container.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(main_container)
	
	# 创建事件拦截蒙版（如果启用）
	if block_input:
		_mask = ColorRect.new()
		_mask.set_anchors_preset(Control.PRESET_FULL_RECT)
		_mask.color = mask_color
		_mask.mouse_filter = Control.MOUSE_FILTER_STOP
		main_container.add_child(_mask)
	
	# 创建内容容器（居中显示）
	_content_container = MarginContainer.new()
	_content_container.set_anchors_preset(Control.PRESET_FULL_RECT)
	main_container.add_child(_content_container)
	
	# 默认隐藏
	visible = false
	
	# 调用子类的内容初始化
	_create_content()

## 子类应重写此方法以创建自定义UI内容
func _create_content() -> void:
	pass

## 打开窗口（显示）
func open() -> void:
	visible = true
	opened.emit()

## 关闭窗口（隐藏）
func close() -> void:
	visible = false
	closed.emit()

## 切换显示状态
func toggle() -> void:
	visible = not visible
	if visible:
		opened.emit()
	else:
		closed.emit()

## 设置窗口内容（外部传入一个Control节点）
func set_content(content: Control) -> void:
	if _content:
		_content.queue_free()
	_content = content
	_content_container.add_child(content)

## 获取内容容器，用于手动添加子节点
func get_content_container() -> Control:
	return _content_container

## 动态启用/禁用事件拦截
func set_block_input(enabled: bool) -> void:
	if block_input == enabled:
		return
	block_input = enabled
	if _mask:
		_mask.mouse_filter = Control.MOUSE_FILTER_STOP if enabled else Control.MOUSE_FILTER_IGNORE
		_mask.visible = enabled