## 石头方块
class_name StoneBlock
extends Block

func _init():
	super._init(
		BlockType.STONE,
		"Stone",
		true,   # 有碰撞
		true,   # 可破坏
		false,  # 无重力
		Color(0.9, 0.9, 0.9)  # 白色
	)
