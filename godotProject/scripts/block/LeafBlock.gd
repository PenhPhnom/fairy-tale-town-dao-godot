## 树叶方块
class_name LeafBlock
extends Block

const BlockType = preload("res://scripts/block/BlockType.gd")

func _init():
	super._init(
		BlockType.LEAF,
		"Leaf",
		false,   # 无碰撞（可穿越）
		true,    # 可破坏
		false,   # 无重力
		Color(0.2, 0.8, 0.3)  # 绿色
	)