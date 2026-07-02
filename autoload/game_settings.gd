extends Node

enum GameType { MEMORY, LINK }
enum Difficulty { LOW, MEDIUM, HIGH }

var current_game_type: GameType = GameType.MEMORY
var current_difficulty: Difficulty = Difficulty.MEDIUM

# 记忆翻牌难度参数
const MEMORY_PARAMS: Dictionary = {
	Difficulty.LOW:    { "rows": 3, "cols": 4,  "pairs": 6  },
	Difficulty.MEDIUM: { "rows": 4, "cols": 5,  "pairs": 10 },
	Difficulty.HIGH:   { "rows": 6, "cols": 6,  "pairs": 18 }
}

# 连连看难度参数（内网格，不含外围空圈）
# ⚠️ inner_rows * inner_cols 必须能被 types 整除，且商必须为偶数（每种类型成对出现）
const LINK_PARAMS: Dictionary = {
	Difficulty.LOW:    { "rows": 6,  "cols": 6,  "types": 6  },
	Difficulty.MEDIUM: { "rows": 8,  "cols": 10, "types": 8  },
	Difficulty.HIGH:   { "rows": 10, "cols": 14, "types": 10 }
}

# 素材基准尺寸
const POKER_CARD_SIZE: Vector2 = Vector2(100.0, 144.0)
const EMOJI_SIZE: Vector2 = Vector2(256.0, 256.0)

# 屏幕适配常量（viewport 1920×1080）
const SCREEN_WIDTH: float = 1920.0
const SCREEN_HEIGHT: float = 1080.0
const HUD_HEIGHT: float = 100.0
const MARGIN: float = 60.0
const CARD_SPACING: float = 12.0
const BLOCK_SPACING: float = 6.0

# 记忆翻牌卡牌显示尺寸（自适应屏幕，保持 100:144 比例）
func get_card_size(difficulty: Difficulty) -> Vector2:
	var params: Dictionary = MEMORY_PARAMS[difficulty]
	var cols: int = params.cols
	var rows: int = params.rows
	var max_w: float = (SCREEN_WIDTH - 2.0 * MARGIN - float(cols - 1) * CARD_SPACING) / float(cols)
	var max_h: float = (SCREEN_HEIGHT - HUD_HEIGHT - 2.0 * MARGIN - float(rows - 1) * CARD_SPACING) / float(rows)
	var aspect: float = POKER_CARD_SIZE.y / POKER_CARD_SIZE.x   # 1.44
	var size_by_w: Vector2 = Vector2(max_w, max_w * aspect)
	var size_by_h: Vector2 = Vector2(max_h / aspect, max_h)
	return size_by_w if size_by_w.y <= max_h else size_by_h

# 连连看方块显示尺寸（正方形，含外围空圈 +2 行列）
func get_block_size(difficulty: Difficulty) -> Vector2:
	var params: Dictionary = LINK_PARAMS[difficulty]
	var total_cols: int = params.cols + 2
	var total_rows: int = params.rows + 2
	var max_w: float = (SCREEN_WIDTH - 2.0 * MARGIN - float(total_cols - 1) * BLOCK_SPACING) / float(total_cols)
	var max_h: float = (SCREEN_HEIGHT - HUD_HEIGHT - 2.0 * MARGIN - float(total_rows - 1) * BLOCK_SPACING) / float(total_rows)
	var size: float = min(max_w, max_h)
	return Vector2(size, size)
