#!/usr/bin/env python3
"""
生成一个6x16瓦片的纹理图集，每个瓦片64x64像素。
每行对应一个方块，6列分别代表：上、下、前、后、左、右。
用于测试Godot项目中的六面独立纹理映射。
需要安装Pillow: pip install Pillow
"""

from PIL import Image, ImageDraw, ImageFont
import os

# 瓦片大小
TILE_SIZE = 64
ATLAS_COLS = 6   # 每行8个瓦片（2的次幂，前6个用于：上、下、前、后、左、右，后2个备用）
ATLAS_ROWS = 16  # 共16行（对应16种方块）
IMAGE_WIDTH = TILE_SIZE * ATLAS_COLS   # 512 (2的次幂)
IMAGE_HEIGHT = TILE_SIZE * ATLAS_ROWS  # 1024 (2的次幂)

# 方块列表（与BlockType中的ID顺序一致）
BLOCKS = [
    ("AIR", (0, 0, 0, 0)),          # 透明
    ("DIRT", (101, 67, 33)),       # 棕色
    ("STONE", (128, 128, 128)),    # 灰色
    ("SAND", (194, 178, 128)),     # 沙色
    ("GRASS", (0, 154, 23)),       # 绿色（草顶部）
    ("GRAVEL", (96, 96, 96)),      # 深灰色
    ("BEDROCK", (64, 64, 64)),     # 黑色
    ("WATER", (64, 164, 223, 128)),# 半透明蓝色
    ("MARKER", (255, 0, 0)),       # 红色
    ("SNOW", (255, 255, 255)),     # 白色
    ("ICE", (200, 230, 255, 200)), # 浅蓝半透明
    ("LOG", (102, 51, 0)),         # 树干侧面
    ("CACTUS", (0, 128, 0)),       # 深绿
    ("LEAF", (0, 200, 0)),         # 亮绿
    # 其余用随机颜色
]

# 方向标签（列顺序）
DIRECTIONS = ["UP", "DOWN", "NORTH", "SOUTH", "EAST", "WEST"]

# 创建新图像（RGBA模式，支持透明度）
img = Image.new('RGBA', (IMAGE_WIDTH, IMAGE_HEIGHT), (0, 0, 0, 0))
draw = ImageDraw.Draw(img)

# 尝试加载字体（如果可用），否则使用默认字体
try:
    font = ImageFont.truetype("arial.ttf", 10)
except:
    font = ImageFont.load_default()

# 遍历每个方块（每行一个方块）
for row in range(min(len(BLOCKS), ATLAS_ROWS)):
    block_name, base_color = BLOCKS[row]
    # 为每个方向生成略有差异的颜色
    if len(base_color) == 3:
        r, g, b = base_color
        a = 255
    else:
        r, g, b, a = base_color
    
    # 基础颜色变体
    variants = [
        (min(r + 40, 255), min(g + 40, 255), min(b + 40, 255), a),  # 上（更亮）
        (max(r - 40, 0), max(g - 40, 0), max(b - 40, 0), a),        # 下（更暗）
        (r, g, b, a),                                               # 前（原色）
        (min(r + 20, 255), min(g + 20, 255), min(b + 20, 255), a),  # 后（稍亮）
        (max(r - 20, 0), max(g - 20, 0), max(b - 20, 0), a),        # 左（稍暗）
        (r, g, min(b + 30, 255), a),                                # 右（偏蓝）
    ]
    
    # 绘制六个瓦片（前6列用于方向）
    for col in range(ATLAS_COLS):
        x0 = col * TILE_SIZE
        y0 = row * TILE_SIZE
        x1 = x0 + TILE_SIZE
        y1 = y0 + TILE_SIZE
        
        # 前六列用方向变体颜色，后两列留空或用默认颜色
        if col < len(variants):
            fill = variants[col]
            label = DIRECTIONS[col] if col < len(DIRECTIONS) else f"C{col}"
        else:
            fill = (r, g, b, a)  # 默认颜色
            label = f"C{col}"
        
        # 绘制矩形（无边框，避免黑边）
        draw.rectangle([x0, y0, x1 - 1, y1 - 1], fill=fill, outline=None)
        # 绘制方块名称和方向标签
        text = f"{block_name[:3]}{label}"
        text_width = len(text) * 6
        text_height = 10
        tx = x0 + (TILE_SIZE - text_width) // 2
        ty = y0 + (TILE_SIZE - text_height) // 2
        # 文本颜色根据亮度选择
        brightness = fill[0] * 0.299 + fill[1] * 0.587 + fill[2] * 0.114
        text_color = (0, 0, 0, 255) if brightness > 128 else (255, 255, 255, 255)
        # draw.text((tx, ty), text, fill=text_color, font=font)

# 保存图像
output_path = os.path.join(os.path.dirname(__file__), "assets", "block_atlas.png")
os.makedirs(os.path.dirname(output_path), exist_ok=True)
img.save(output_path, "PNG")
print(f"六面纹理图集已生成: {output_path}")
print(f"尺寸: {IMAGE_WIDTH}x{IMAGE_HEIGHT} (2的次幂)，瓦片大小: {TILE_SIZE}x{TILE_SIZE}")
print("每行代表一个方块，前六列分别为：上、下、前、后、左、右纹理（颜色有差异）。")
print("请将生成的图片导入Godot项目，并确保路径为 res://assets/block_atlas.png")