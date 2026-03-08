# PSD 到 Godot UI 代码生成器

这是一个 Python 脚本，用于根据 Photoshop (PSD) 文件中的图层生成 Godot UI 代码（GDScript）。生成的代码类似于 `InventoryUI.gd` 的风格，自动创建 `TextureRect` 节点并设置位置、尺寸和纹理引用。

## 功能特性

- 解析 PSD 文件，提取图层信息（名称、位置、尺寸、可见性）
- 支持图层组（递归提取）
- 根据设计分辨率自动缩放坐标和尺寸
- 生成完整的 Godot GDScript 类
- 可自定义纹理资源路径
- 支持命令行参数，方便集成到工作流中
- 自动识别组件类型（基于图层名前缀 `m_组件缩写_命名`）
- 导出 PSD 图层为 PNG 图片
- 支持资源分类目录结构（例如 `ui/界面名称/切图`）

## 安装依赖

```bash
pip install psd-tools Pillow
```

## 使用方法

### 基本用法

```bash
python psd_to_godot.py your_ui.psd
```

这将使用默认设计分辨率（1920x1080）生成基于PSD文件名的UI类文件（例如 `MainMenuUI.gd`）。

### 带参数用法

```bash
python psd_to_godot.py your_ui.psd \
  -o UI/MyUI.gd \
  -w 1280 \
  -H 720 \
  --texture-path "res://assets/ui/" \
  --include-hidden
```

### 资源分类用法

将 PSD 图层导出到分类目录（例如 `ui/界面名称/`），便于 Godot 项目资源管理：

```bash
python psd_to_godot.py main_menu.psd \
  --export-dir "godotProject/assets" \
  --export-subdir "ui/main_menu" \
  --include-hidden
```

这会：
1. 将图片导出到 `godotProject/assets/ui/main_menu/`
2. 生成的代码中纹理路径为 `res://assets/ui/main_menu/图层名.png`

### 参数说明

- `psd_file`: PSD 文件路径（必需）
- `-o, --output`: 输出 GDScript 文件路径（默认：根据PSD文件名自动生成，例如 `godotProject/scripts/ui/MainMenuUI.gd`）
- `-w, --width`: 设计分辨率宽度（默认：1920）
- `-H, --height`: 设计分辨率高度（默认：1080）
- `--texture-path`: 纹理资源基础路径（默认：`res://assets/`）
- `--export-dir`: 导出图层图片的目录（相对或绝对路径），如果未指定则不导出
- `--export-subdir`: 导出图片的子目录（相对于导出目录），例如 `ui/main_menu`，用于资源分类
- `--include-hidden`: 包含隐藏图层（默认忽略）
- `--no-scale`: 不使用缩放，直接使用 PSD 像素坐标

## 生成代码示例

输入 PSD 包含以下图层：
- `background` (800x600)
- `button_normal` (200x80)
- `button_hover` (200x80)

生成的 GDScript 代码大致如下：

```gdscript
## 自动生成的UI代码
## 来源: PSD文件
## 设计分辨率: 1920x1080
## 注意: 此代码为自动生成，可能需要手动调整

class_name GeneratedUI
extends CanvasLayer

## UI元素
var background: TextureRect
var button_normal: TextureRect
var button_hover: TextureRect

func _ready():
    # 创建主容器
    var main_container = Control.new()
    main_container.set_anchors_preset(Control.PRESET_FULL_RECT)
    add_child(main_container)

    # background
    background = TextureRect.new()
    background.position = Vector2(100, 150)
    background.size = Vector2(800, 600)
    background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    background.texture = preload("res://assets/background.png")
    main_container.add_child(background)

    # button_normal
    button_normal = TextureRect.new()
    button_normal.position = Vector2(300, 400)
    button_normal.size = Vector2(200, 80)
    button_normal.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    button_normal.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    button_normal.texture = preload("res://assets/button_normal.png")
    main_container.add_child(button_normal)

    # button_hover
    button_hover = TextureRect.new()
    button_hover.position = Vector2(300, 500)
    button_hover.size = Vector2(200, 80)
    button_hover.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    button_hover.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    button_hover.texture = preload("res://assets/button_hover.png")
    main_container.add_child(button_hover)

## 辅助函数
func _layer_name_to_var(name: String) -> String:
    # 将图层名转换为有效的变量名（简单实现）
    return name.replace(" ", "_").replace("-", "_").to_lower()

# 代码结束
```

## 与现有项目集成

1. 将生成的 GDScript 文件放入 Godot 项目的 `scripts/ui/` 目录
2. 确保纹理资源已导出到 `res://assets/`（或自定义路径）
3. 在场景中实例化 `GeneratedUI` 节点：

```gdscript
var ui = GeneratedUI.new()
add_child(ui)
```

## 注意事项

- **纹理资源**: 脚本假设每个图层的纹理文件已导出为 PNG，并保存在 `--texture-path` 指定的目录中，文件名为 `图层名.png`。您需要手动或使用 Photoshop 的导出功能将图层导出为图片。
- **图层命名**: 图层名将转换为有效的 GDScript 变量名（空格和特殊字符替换为下划线）。
- **坐标系统**: PSD 使用左上角原点，Godot 的 `Control` 节点也使用左上角原点（相对于父节点），因此坐标直接对应。
- **缩放算法**: 默认根据设计分辨率等比缩放。如果希望保持原始像素大小，使用 `--no-scale` 参数。
- **高级布局**: 目前生成的是绝对定位的 `TextureRect`。如果需要更复杂的布局（如容器、边距），可以手动调整生成的代码，或扩展脚本以支持更多节点类型（`Panel`、`Label`、`Button` 等）。

## 扩展脚本

您可以根据需要修改 `psd_to_godot.py`：

- 支持更多节点类型（根据图层名前缀判断）
- 生成样式盒（StyleBox）定义
- 添加信号和交互逻辑
- 导出图层为图片文件

## 许可证

MIT