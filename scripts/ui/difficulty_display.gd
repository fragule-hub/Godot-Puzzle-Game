class_name DifficultyDisplay
extends Control

@onready var info_label: Label = %InfoLabel

func show_params(game_type: GameSettings.GameType, diff: GameSettings.Difficulty) -> void:
	match game_type:
		GameSettings.GameType.MEMORY:
			var p: Dictionary = GameSettings.MEMORY_PARAMS[diff]
			info_label.text = "网格 %d×%d | 共 %d 张 (%d 对)" \
				% [p.cols, p.rows, p.cols * p.rows, p.pairs]
		GameSettings.GameType.LINK:
			var p: Dictionary = GameSettings.LINK_PARAMS[diff]
			var blocks: int = p.rows * p.cols
			info_label.text = "内网格 %d×%d | 共 %d 方块 (%d 类型)" \
				% [p.cols, p.rows, blocks, p.types]
