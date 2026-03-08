## 仙人掌方块
class_name CactusBlock
extends Block

const BlockType = preload("res://scripts/block/BlockType.gd")

func _init():
	super._init(
		BlockType.CACTUS,
		"Cactus",
		true,   # 有碰撞
		true,   # 可破坏
		false,  # 无重力
		Color(0.2, 0.6, 0.2)  # 绿色
	)