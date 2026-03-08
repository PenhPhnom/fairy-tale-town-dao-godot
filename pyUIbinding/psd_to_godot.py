#!/usr/bin/env python3
"""
PSD to Godot UI 代码生成工具
根据PSD图层生成Godot UI代码，类似InventoryUI.gd
"""

import argparse
import sys
import os
import posixpath
import re
from typing import List, Dict, Any, Optional

try:
    from psd_tools import PSDImage
except ImportError:
    print("错误: 未找到 psd-tools 模块。请使用 pip install psd-tools 安装。")
    sys.exit(1)


class PSDLayer:
    """表示一个PSD图层的信息"""
    # 组件类型映射缩写 -> Godot节点类型
    COMPONENT_MAP = {
        'btn': 'Button',
        'img': 'TextureRect',
        'panel': 'Panel',
        'label': 'Label',
        'scrollview': 'ScrollContainer',
        'list': 'ItemList',
        'input': 'LineEdit',
        'checkbox': 'CheckBox',
        'progress': 'ProgressBar',
        'slider': 'HSlider',
        'textedit': 'TextEdit',
        'vbox': 'VBoxContainer',
        'hbox': 'HBoxContainer',
        'grid': 'GridContainer',
        'scrollcontainer': 'ScrollContainer',
        'itemlist': 'ItemList',
        'lineedit': 'LineEdit',
        'checkbox': 'CheckBox',
        'progressbar': 'ProgressBar',
        'hslider': 'HSlider',
        'vslider': 'VSlider',
        'textedit': 'TextEdit',
    }
    
    @classmethod
    def parse_component_type(cls, layer_name: str) -> str:
        """从图层名解析组件类型，格式为 m_组件缩写_其他"""
        if not layer_name.startswith('m_'):
            return 'TextureRect'  # 默认
        parts = layer_name.split('_')
        if len(parts) >= 2:
            abbrev = parts[1]  # 组件缩写
            return cls.COMPONENT_MAP.get(abbrev, 'TextureRect')
        return 'TextureRect'
    
    def __init__(self, name: str, x: int, y: int, width: int, height: int, visible: bool, layer_type: str = 'pixel'):
        self.name = name
        self.x = x
        self.y = y
        self.width = width
        self.height = height
        self.visible = visible
        self.layer_type = layer_type  # 'pixel', 'text', 'group', etc.
        self.component_type = self.parse_component_type(name)  # Godot节点类型
    
    def __repr__(self):
        return f"PSDLayer(name='{self.name}', x={self.x}, y={self.y}, size=({self.width},{self.height}), visible={self.visible}, component_type={self.component_type})"


class PSDProcessor:
    """处理PSD文件，提取图层信息"""
    
    def __init__(self, psd_path: str):
        self.psd_path = psd_path
        self.psd = None
        self.layers: List[PSDLayer] = []
    
    def load(self):
        """加载PSD文件"""
        try:
            self.psd = PSDImage.open(self.psd_path)
        except Exception as e:
            raise RuntimeError(f"无法打开PSD文件 '{self.psd_path}': {e}")
    
    def extract_layers(self, include_hidden: bool = False):
        """提取所有图层信息"""
        if self.psd is None:
            self.load()
        
        self.layers.clear()
        for layer in self.psd.descendants():
            # 跳过图层组（只处理像素图层和文本图层）
            if hasattr(layer, 'is_group') and layer.is_group():
                continue
            visible = layer.visible
            if not visible and not include_hidden:
                continue
            
            # 位置和尺寸
            x = layer.left
            y = layer.top
            width = layer.width
            height = layer.height
            
            # 判断图层类型
            layer_type = 'pixel'
            if hasattr(layer, 'kind') and layer.kind == 'type':
                layer_type = 'text'
            
            self.layers.append(PSDLayer(
                name=layer.name,
                x=x,
                y=y,
                width=width,
                height=height,
                visible=visible,
                layer_type=layer_type
            ))
    
    def export_images(self, export_dir: str, include_hidden: bool = False):
        """将PSD图层导出为PNG图片"""
        if self.psd is None:
            self.load()
        
        import os
        from PIL import Image
        
        # 创建导出目录
        if export_dir and not os.path.exists(export_dir):
            os.makedirs(export_dir, exist_ok=True)
        
        exported = 0
        for layer in self.psd.descendants():
            # 跳过图层组
            if hasattr(layer, 'is_group') and layer.is_group():
                continue
            # 跳过隐藏图层（除非指定包含）
            if not layer.visible and not include_hidden:
                continue
            
            # 获取图层图像
            try:
                img = layer.topil()
                if img is None:
                    continue
            except Exception:
                continue
            
            # 生成文件名（使用图层名，确保安全）
            safe_name = ''.join(c if c.isalnum() else '_' for c in layer.name)
            if not safe_name:
                safe_name = f'layer_{exported}'
            filename = f'{safe_name}.png'
            filepath = os.path.join(export_dir, filename)
            
            # 保存图片
            img.save(filepath, 'PNG')
            exported += 1
            print(f'  导出: {layer.name} -> {filepath}')
        
        print(f'已导出 {exported} 张图片到 {export_dir}')

    def get_psd_size(self) -> tuple:
        """返回PSD的尺寸 (width, height)"""
        if self.psd is None:
            self.load()
        return (self.psd.width, self.psd.height)


class GodotUIGenerator:
    """生成Godot UI代码"""
    
    def __init__(self, design_resolution: tuple = (1920, 1080), texture_base_path: str = "res://assets/", class_name: str = "GeneratedUI"):
        self.design_width, self.design_height = design_resolution
        self.texture_base_path = texture_base_path
        self.class_name = class_name
        self.code_lines = []
    
    def scale_position(self, x: int, y: int, psd_width: int, psd_height: int) -> tuple:
        """将PSD坐标缩放到设计分辨率"""
        scale_x = self.design_width / psd_width
        scale_y = self.design_height / psd_height
        return (int(x * scale_x), int(y * scale_y))
    
    def scale_size(self, width: int, height: int, psd_width: int, psd_height: int) -> tuple:
        """将PSD尺寸缩放到设计分辨率"""
        scale_x = self.design_width / psd_width
        scale_y = self.design_height / psd_height
        return (int(width * scale_x), int(height * scale_y))
    
    def generate_code(self, layers: List[PSDLayer], psd_size: tuple) -> str:
        """生成完整的GDScript代码"""
        psd_width, psd_height = psd_size
        
        self.code_lines = []
        self._add_header()
        self._add_class_definition()
        self._add_variables(layers)
        self._add_ready_function(layers, psd_size)
        self._add_helper_functions()
        self._add_footer()
        
        return '\n'.join(self.code_lines)
    
    def _add_header(self):
        """添加文件头部注释"""
        self.code_lines.extend([
            '## 自动生成的UI代码',
            '## 来源: PSD文件',
            '## 设计分辨率: {}x{}'.format(self.design_width, self.design_height),
            '## 注意: 此代码为自动生成，可能需要手动调整',
            ''
        ])
    
    def _add_class_definition(self):
        """添加类定义"""
        self.code_lines.extend([
            f'class_name {self.class_name}',
            'extends CanvasLayer',
            ''
        ])
    
    def _add_variables(self, layers: List[PSDLayer]):
        """添加变量声明"""
        self.code_lines.append('## UI元素')
        for layer in layers:
            # 将图层名转换为有效的变量名
            var_name = self._layer_name_to_var(layer.name)
            self.code_lines.append('var {}: {}'.format(var_name, layer.component_type))
        self.code_lines.append('')
    
    def _add_ready_function(self, layers: List[PSDLayer], psd_size: tuple):
        """添加_ready函数，创建UI元素"""
        psd_width, psd_height = psd_size
        
        self.code_lines.extend([
            'func _ready():',
            '    # 创建主容器',
            '    var main_container = Control.new()',
            '    main_container.set_anchors_preset(Control.PRESET_FULL_RECT)',
            '    add_child(main_container)',
            ''
        ])
        
        # 为每个图层创建对应的Godot节点
        for layer in layers:
            var_name = self._layer_name_to_var(layer.name)
            x, y = self.scale_position(layer.x, layer.y, psd_width, psd_height)
            width, height = self.scale_size(layer.width, layer.height, psd_width, psd_height)
            
            self.code_lines.append(f'    # {layer.name}')
            self.code_lines.append(f'    {var_name} = {layer.component_type}.new()')
            self.code_lines.append(f'    {var_name}.position = Vector2({x}, {y})')
            self.code_lines.append(f'    {var_name}.size = Vector2({width}, {height})')
            self.code_lines.append(f'    {var_name}.visible = {str(layer.visible).lower()}')
            
            # 根据组件类型设置特定属性
            if layer.component_type == 'TextureRect':
                texture_path = f'"{self.texture_base_path}{layer.name}.png"'
                self.code_lines.append(f'    {var_name}.expand_mode = TextureRect.EXPAND_IGNORE_SIZE')
                self.code_lines.append(f'    {var_name}.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED')
                self.code_lines.append(f'    {var_name}.texture = preload({texture_path})')
            elif layer.component_type == 'Button':
                # 从图层名提取按钮文本（去掉前缀）
                text = layer.name.split('_')[-1] if '_' in layer.name else layer.name
                self.code_lines.append(f'    {var_name}.text = "{text}"')
            elif layer.component_type == 'Label':
                text = layer.name.split('_')[-1] if '_' in layer.name else layer.name
                self.code_lines.append(f'    {var_name}.text = "{text}"')
            elif layer.component_type == 'LineEdit':
                self.code_lines.append(f'    {var_name}.placeholder_text = "输入..."')
            elif layer.component_type == 'ProgressBar':
                self.code_lines.append(f'    {var_name}.value = 50')
            elif layer.component_type == 'CheckBox':
                self.code_lines.append(f'    {var_name}.text = "选项"')
            elif layer.component_type == 'ItemList':
                self.code_lines.append(f'    {var_name}.add_item("项目1")')
                self.code_lines.append(f'    {var_name}.add_item("项目2")')
            
            self.code_lines.append(f'    main_container.add_child({var_name})')
            self.code_lines.append('')
    
    def _add_helper_functions(self):
        """添加辅助函数（占位符）"""
        self.code_lines.extend([
            '',
            '## 辅助函数',
            'func _layer_name_to_var(name: String) -> String:',
            '    # 将图层名转换为有效的变量名（简单实现）',
            '    return name.replace(" ", "_").replace("-", "_").to_lower()',
            ''
        ])
    
    def _add_footer(self):
        """添加文件尾部"""
        self.code_lines.append('# 代码结束')
    
    def _layer_name_to_var(self, name: str) -> str:
        """将图层名转换为有效的变量名"""
        # 替换空格和特殊字符为下划线，转换为小写
        var_name = ''.join(c if c.isalnum() else '_' for c in name)
        # 合并多个下划线
        while '__' in var_name:
            var_name = var_name.replace('__', '_')
        var_name = var_name.strip('_').lower()
        if not var_name:
            var_name = 'layer'
        return var_name


def psd_filename_to_class_name(filename: str) -> str:
    """
    将PSD文件名转换为合适的Godot类名。
    示例: "main_menu.psd" -> "MainMenuUI"
    """
    import re
    # 移除扩展名
    base = os.path.splitext(os.path.basename(filename))[0]
    # 使用正则表达式分割文件名中的单词（下划线、连字符、空格）
    words = re.split(r'[_\-\s]+', base)
    # 将每个单词首字母大写，其余小写
    words = [w.capitalize() for w in words if w]
    # 组合单词
    class_name = ''.join(words)
    # 确保以UI结尾（如果还没有）
    if not class_name.endswith('UI'):
        class_name += 'UI'
    return class_name


def main():
    parser = argparse.ArgumentParser(description='从PSD生成Godot UI代码')
    parser.add_argument('psd_file', help='PSD文件路径')
    parser.add_argument('-o', '--output', default='', help='输出GDScript文件路径（默认：根据PSD文件名自动生成）')
    parser.add_argument('-w', '--width', type=int, default=1920, help='设计分辨率宽度（默认：1920）')
    parser.add_argument('-H', '--height', type=int, default=1080, help='设计分辨率高度（默认：1080）')
    parser.add_argument('--texture-path', default='res://assets/', help='纹理资源基础路径（默认：res://assets/）')
    parser.add_argument('--export-dir', default='', help='导出图层图片的目录（相对或绝对路径），如果未指定则不导出')
    parser.add_argument('--export-subdir', default='', help='导出图片的子目录（相对于导出目录），例如 ui/main_menu，用于资源分类')
    parser.add_argument('--include-hidden', action='store_true', help='包含隐藏图层')
    parser.add_argument('--no-scale', action='store_true', help='不使用缩放，直接使用PSD像素坐标')
    
    args = parser.parse_args()
    
    # 检查PSD文件是否存在
    if not os.path.exists(args.psd_file):
        print(f"错误: PSD文件不存在 '{args.psd_file}'")
        sys.exit(1)
    
    # 根据PSD文件名生成类名和输出路径
    class_name = psd_filename_to_class_name(args.psd_file)
    if not args.output:
        # 默认输出路径：godotProject/scripts/ui/{类名}.gd
        args.output = os.path.join('godotProject', 'scripts', 'ui', f'{class_name}.gd')
    else:
        # 如果用户提供的输出路径是一个目录（以分隔符结尾或存在且为目录），则附加文件名
        if args.output.endswith(os.path.sep) or args.output.endswith('/') or args.output.endswith('\\'):
            # 移除结尾分隔符，以便 os.path.join 正常工作
            if args.output.endswith(os.path.sep):
                args.output = args.output.rstrip(os.path.sep)
            elif args.output.endswith('/') or args.output.endswith('\\'):
                args.output = args.output.rstrip('/\\')
        if os.path.isdir(args.output):
            args.output = os.path.join(args.output, f'{class_name}.gd')
        # 如果输出路径没有扩展名，也视为目录（简单启发式）
        elif not args.output.lower().endswith('.gd'):
            # 可能是目录，但不存在，我们仍将其视为目录并添加文件名
            args.output = os.path.join(args.output, f'{class_name}.gd')
    print(f'类名: {class_name}')
    print(f'输出文件: {args.output}')

    # 处理PSD
    print(f"正在处理PSD文件: {args.psd_file}")
    processor = PSDProcessor(args.psd_file)
    try:
        processor.load()
        processor.extract_layers(include_hidden=args.include_hidden)
    except Exception as e:
        print(f"处理PSD时出错: {e}")
        sys.exit(1)
    
    # 自动设置默认导出目录（如果未指定）
    if not args.export_dir:
        # 根据纹理路径推导本地目录
        if args.texture_path.startswith('res://'):
            # 将 res:// 路径映射到 godotProject/ 下的相对路径
            local_path = args.texture_path[6:]  # 移除 'res://'
            # 移除尾部斜杠
            local_path = local_path.rstrip('/')
            args.export_dir = os.path.join('godotProject', local_path)
        else:
            # 默认导出到 godotProject/assets/
            args.export_dir = os.path.join('godotProject', 'assets')
        # 确保目录存在
        os.makedirs(args.export_dir, exist_ok=True)
        print(f'自动设置导出目录: {args.export_dir}')
    
    # 导出图片（如果指定了导出目录）
    full_export_dir = args.export_dir
    if args.export_dir and args.export_subdir:
        # 构建包含子目录的完整导出路径
        full_export_dir = os.path.join(args.export_dir, args.export_subdir)
        # 确保目录存在
        os.makedirs(full_export_dir, exist_ok=True)
    
    if args.export_dir:
        print(f"导出图层图片到: {full_export_dir}")
        processor.export_images(full_export_dir, include_hidden=args.include_hidden)
    
    psd_size = processor.get_psd_size()
    print(f"PSD尺寸: {psd_size[0]}x{psd_size[1]}")
    print(f"找到 {len(processor.layers)} 个图层")
    
    # 计算纹理基础路径（包含子目录）
    texture_base_path = args.texture_path
    if args.export_subdir:
        # 将子目录附加到纹理基础路径后（使用正斜杠）
        if texture_base_path.endswith('/'):
            texture_base_path = posixpath.join(texture_base_path, args.export_subdir)
        else:
            texture_base_path = posixpath.join(texture_base_path, args.export_subdir)
        # 确保路径以斜杠结尾
        if not texture_base_path.endswith('/'):
            texture_base_path += '/'
    
    # 生成代码
    generator = GodotUIGenerator(
        design_resolution=(args.width, args.height),
        texture_base_path=texture_base_path,
        class_name=class_name
    )
    
    code = generator.generate_code(processor.layers, psd_size)
    
    # 写入文件
    output_path = args.output
    try:
        # 确保输出目录存在
        output_dir = os.path.dirname(output_path)
        if output_dir:
            os.makedirs(output_dir, exist_ok=True)
        with open(output_path, 'w', encoding='utf-8') as f:
            f.write(code)
        print(f"UI代码已生成: {output_path}")
    except Exception as e:
        print(f"写入文件时出错: {e}")
        sys.exit(1)
    
    print("完成！")


if __name__ == '__main__':
    main()