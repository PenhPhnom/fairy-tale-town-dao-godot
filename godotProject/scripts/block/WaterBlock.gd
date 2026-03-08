## 水方块
class_name WaterBlock
extends Block

func _init():
	super._init(
		BlockType.WATER,
		"Water",
		false,   # 无碰撞
		true,    # 可破坏（用于测试）
		false,   # 无重力
		Color(0.2, 0.5, 0.9, 0.7)  # 半透明蓝色
	)