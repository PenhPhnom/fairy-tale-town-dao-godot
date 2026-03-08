## 冰方块
class_name IceBlock
extends Block

const BlockType = preload("res://scripts/block/BlockType.gd")

func _init():
	super._init(
		BlockType.ICE,
		"Ice",
		true,   # 有碰撞
		true,   # 可破坏
		false,  # 无重力
		Color(0.6, 0.8, 1.0)  # 浅蓝色
	)