#!/usr/bin/env python3
"""
创建一个简单的测试PSD文件，包含几个图层。
"""

from psd_tools import PSDImage
from PIL import Image
import numpy as np

# 创建一个新的PSD图像
width, height = 800, 600
psd = PSDImage.new(mode='RGB', size=(width, height), depth=8)

# 创建第一个图层（红色矩形）
layer1_data = np.zeros((100, 200, 3), dtype=np.uint8)
layer1_data[:, :, 0] = 255  # 红色
layer1_img = Image.fromarray(layer1_data, 'RGB')
layer1 = psd.create_pixel_layer(layer1_img, name='m_img_background', left=50, top=50)
layer1.visible = True

# 创建第二个图层（绿色矩形）
layer2_data = np.zeros((80, 150, 3), dtype=np.uint8)
layer2_data[:, :, 1] = 200  # 绿色
layer2_img = Image.fromarray(layer2_data, 'RGB')
layer2 = psd.create_pixel_layer(layer2_img, name='m_btn_submit', left=200, top=300)
layer2.visible = True

# 创建第三个图层（隐藏）
layer3_data = np.zeros((60, 120, 3), dtype=np.uint8)
layer3_data[:, :, 2] = 150  # 蓝色
layer3_img = Image.fromarray(layer3_data, 'RGB')
layer3 = psd.create_pixel_layer(layer3_img, name='m_label_title', left=400, top=100)
layer3.visible = False

# 保存PSD文件
output_path = 'test_ui.psd'
psd.save(output_path)
print(f"测试PSD已创建: {output_path}")
print(f"尺寸: {width}x{height}")
print("图层:")
for layer in psd.descendants():
    if hasattr(layer, 'name'):
        print(f"  - {layer.name} ({layer.width}x{layer.height}) @ ({layer.left},{layer.top}) visible={layer.visible}")