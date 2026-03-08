## 草方块
class_name GrassBlock
extends Block

func _init():
	super._init(
		BlockType.GRASS,
		"Grass",
		true,   # 有碰撞
		true,   # 可破坏
		false,  # 无重力
		Color(0.3, 0.7, 0.2)  # 绿色
	)
