## 泥土方块
class_name DirtBlock
extends Block

func _init():
	super._init(
		BlockType.DIRT,
		"Dirt",
		true,   # 有碰撞
		true,   # 可破坏
		false,  # 无重力
		Color(0.6, 0.4, 0.2)  # 褐色
	)
