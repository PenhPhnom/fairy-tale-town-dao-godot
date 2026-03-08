## 空气方块
class_name AirBlock
extends Block

func _init():
	super._init(
		BlockType.AIR,
		"Air",
		false,  # 无碰撞
		true,   # 可破坏
		false,  # 无重力
		Color(0, 0, 0, 0)  # 透明
	)

func is_exposed(x: int, y: int, z: int, chunk) -> bool:
	return false  # 空气不需要碰撞
