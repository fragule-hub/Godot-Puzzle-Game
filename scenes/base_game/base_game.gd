class_name BaseGame
extends Node2D

@warning_ignore("unused_signal")
signal game_won()
@warning_ignore("unused_signal")
signal move_made()
signal selection_changed(item: BaseClickableItem)

@onready var game_board: Node2D = %GameBoard
@onready var game_hud: GameHUD = %GameHUD
@onready var selection_border: SelectionBorder = %SelectionBorder

# ⚠️ 类型必须与 GameSettings.Difficulty 枚举一致，不能用字符串"中"
var difficulty: GameSettings.Difficulty = GameSettings.Difficulty.MEDIUM
var items: Array[BaseClickableItem] = []
var is_game_active: bool = false
var grid_columns: int = 0
var grid_rows: int = 0
var card_size: Vector2 = Vector2.ZERO
var board_origin: Vector2 = Vector2.ZERO

# 虚方法（子类重写）
func start_game(_new_difficulty: GameSettings.Difficulty) -> void:
	pass

func setup_board() -> void:
	pass

func restart_game() -> void:
	pass

func _on_item_clicked(_item: BaseClickableItem) -> void:
	pass

# 通用布局工具（计算网格原点，所有子类共用）
func _calc_board_origin(cell_size: Vector2, spacing: float, cols: int, rows: int) -> Vector2:
	var step: Vector2 = cell_size + Vector2(spacing, spacing)
	var total_w: float = float(cols) * step.x - spacing
	var total_h: float = float(rows) * step.y - spacing
	var view_size: Vector2 = get_viewport().get_visible_rect().size
	return Vector2(
		(view_size.x - total_w) / 2.0,
		GameSettings.HUD_HEIGHT + (view_size.y - GameSettings.HUD_HEIGHT - total_h) / 2.0
	) + cell_size / 2.0

# 通用清除
func clear_board() -> void:
	for item in items:
		if is_instance_valid(item):
			item.queue_free()
	items.clear()
	selection_changed.emit(null)
