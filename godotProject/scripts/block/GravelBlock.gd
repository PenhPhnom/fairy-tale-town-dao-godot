## 砂砾方块 - 受重力影响
class_name GravelBlock
extends Block

func _init():
	super._init(
		BlockType.GRAVEL,
		"Gravel",
		true,   # 有碰撞
		true,   # 可破坏
		true,   # 有重力
		Color(0.5, 0.5, 0.5)  # 灰色
	)
