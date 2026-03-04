## 标记方块（紫色）
class_name MarkerBlock
extends Block

func _init():
	super._init(
		BlockType.MARKER,
		"Marker",
		true,   # 有碰撞
		true,   # 可破坏
		false,  # 无重力
		Color(0.5, 0.0, 0.8)  # 紫色
	)