## 原木方块
class_name LogBlock
extends Block

const BlockType = preload("res://scripts/block/BlockType.gd")

func _init():
	super._init(
		BlockType.LOG,
		"Log",
		true,   # 有碰撞
		true,   # 可破坏
		false,  # 无重力
		Color(0.4, 0.3, 0.2)  # 棕色
	)