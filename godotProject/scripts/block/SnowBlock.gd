## 雪方块
class_name SnowBlock
extends Block

const BlockType = preload("res://scripts/block/BlockType.gd")

func _init():
	super._init(
		BlockType.SNOW,
		"Snow",
		true,   # 有碰撞
		true,   # 可破坏
		false,  # 无重力
		Color(0.95, 0.95, 0.95)  # 白色
	)