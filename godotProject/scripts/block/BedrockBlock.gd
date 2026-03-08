## 基岩方块 - 无法破坏，始终有碰撞
class_name BedrockBlock
extends Block

func _init():
	super._init(
		BlockType.BEDROCK,
		"Bedrock",
		true,   # 有碰撞
		false,  # 不可破坏
		false,  # 无重力
		Color(0.1, 0.1, 0.1)  # 黑色
	)

func is_exposed(x: int, y: int, z: int, chunk) -> bool:
	# 基岩始终有碰撞（无论是否顶层）
	return true
