## 沙子方块 - 受重力影响
class_name SandBlock
extends Block

func _init():
	super._init(
		BlockType.SAND,
		"Sand",
		true,   # 有碰撞
		true,   # 可破坏
		true,   # 有重力
		Color(0.9, 0.85, 0.5)  # 黄色
	)
