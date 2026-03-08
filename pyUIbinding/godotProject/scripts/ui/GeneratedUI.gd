## 自动生成的UI代码
## 来源: PSD文件
## 设计分辨率: 1920x1080
## 注意: 此代码为自动生成，可能需要手动调整

class_name GeneratedUI
extends CanvasLayer

## UI元素
var m_img_background: TextureRect
var m_btn_submit: Button

func _ready():
    # 创建主容器
    var main_container = Control.new()
    main_container.set_anchors_preset(Control.PRESET_FULL_RECT)
    add_child(main_container)

    # m_img_background
    m_img_background = TextureRect.new()
    m_img_background.position = Vector2(120, 90)
    m_img_background.size = Vector2(480, 180)
    m_img_background.visible = true
    m_img_background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    m_img_background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    m_img_background.texture = preload("res://assets/m_img_background.png")
    main_container.add_child(m_img_background)

    # m_btn_submit
    m_btn_submit = Button.new()
    m_btn_submit.position = Vector2(480, 540)
    m_btn_submit.size = Vector2(360, 144)
    m_btn_submit.visible = true
    m_btn_submit.text = "submit"
    main_container.add_child(m_btn_submit)


## 辅助函数
func _layer_name_to_var(name: String) -> String:
    # 将图层名转换为有效的变量名（简单实现）
    return name.replace(" ", "_").replace("-", "_").to_lower()

# 代码结束