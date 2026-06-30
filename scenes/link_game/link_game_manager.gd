class_name LinkGameManager
extends BaseGameManager

var selected_block: LinkBlock = null
var grid: Array[Array] = []
# ⚠️ 命名统一为 grid_columns/grid_rows，与 BaseGameManager 字段一致
var remaining_blocks: int = 0

@warning_ignore("unused_signal")
signal blocks_removed(block1: LinkBlock, block2: LinkBlock)
signal no_valid_moves()

func start_game(new_difficulty: GameSettings.Difficulty) -> void:
	difficulty = new_difficulty
	var params: Dictionary = GameSettings.LINK_PARAMS[difficulty]
	var inner_rows: int = params.rows
	var inner_cols: int = params.cols
	grid_rows = inner_rows + 2
	grid_columns = inner_cols + 2
	# 初始化 grid 全 null（含外围空圈）
	grid = []
	for y in range(grid_rows):
		var row: Array = []
		row.resize(grid_columns)
		grid.append(row)
	is_game_active = true
	selected_block = null
	remaining_blocks = 0
	clear_board()
	setup_board()
	%GameHUD.set_status("剩余: %d" % remaining_blocks)

func setup_board() -> void:
	card_size = GameSettings.get_block_size(difficulty)
	var params: Dictionary = GameSettings.LINK_PARAMS[difficulty]
	var types: int = params.types
	var inner_count: int = (grid_rows - 2) * (grid_columns - 2)
	var per_type: int = int(inner_count / float(types))
	assert(inner_count % types == 0, "LinkGameManager: inner_count must be divisible by types")
	assert(per_type % 2 == 0, "LinkGameManager: per_type must be even for pairing")

	# AssetLoader 返回的 Dictionary 已把 (path, id) 绑定并整体 shuffle 过位置
	var blocks: Array[Dictionary] = AssetLoader.get_emoji_blocks(types, per_type)
	board_origin = _calc_board_origin(card_size, GameSettings.BLOCK_SPACING, grid_columns - 2, grid_rows - 2)
	var idx: int = 0
	for row in range(1, grid_rows - 1):
		for col in range(1, grid_columns - 1):
			var block: LinkBlock = preload("res://scenes/link_game/link_block.tscn").instantiate()
			var entry: Dictionary = blocks[idx]
			block.setup(entry.id, entry.path, card_size)
			block.grid_pos = Vector2i(col, row)
			block.position = _grid_to_world(Vector2i(col - 1, row - 1), card_size, GameSettings.BLOCK_SPACING)
			block.item_clicked.connect(_on_item_clicked)
			game_board.add_child(block)
			grid[row][col] = block
			items.append(block)
			remaining_blocks += 1
			idx += 1

func _on_item_clicked(item: BaseClickableItem) -> void:
	var block: LinkBlock = item as LinkBlock
	if block == null:
		return
	if selected_block == null:
		block.select()
		selected_block = block
		selection_changed.emit(block)
	else:
		if block == selected_block:
			selected_block.deselect()
			selected_block = null
			selection_changed.emit(null)
			return
		if block.item_id == selected_block.item_id:
			var path: Array = LinkPathFinder.find_path(grid, selected_block.grid_pos, block.grid_pos)
			if not path.is_empty():
				selected_block.remove_animation()
				block.remove_animation()
				%PathLine.draw_path(path, card_size, board_origin, GameSettings.BLOCK_SPACING)
				grid[selected_block.grid_pos.y][selected_block.grid_pos.x] = null
				grid[block.grid_pos.y][block.grid_pos.x] = null
				remaining_blocks -= 2
				%GameHUD.set_status("剩余: %d" % remaining_blocks)
				selection_changed.emit(null)
				if remaining_blocks == 0:
					game_won.emit()
				elif check_no_moves():
					no_valid_moves.emit()
				selected_block = null
			else:
				selected_block.deselect()
				block.select()
				selected_block = block
				selection_changed.emit(block)
		else:
			selected_block.deselect()
			block.select()
			selected_block = block
			selection_changed.emit(block)

func shuffle_board() -> void:
	# 重排剩余方块位置：收集所有在板上的方块，打乱它们的位置
	var blocks_on_board: Array[LinkBlock] = []
	for row in range(1, grid_rows - 1):
		for col in range(1, grid_columns - 1):
			var b: LinkBlock = grid[row][col]
			if b != null:
				blocks_on_board.append(b)
	var positions: Array[Vector2i] = []
	for b in blocks_on_board:
		positions.append(b.grid_pos)
	positions.shuffle()
	for i in range(blocks_on_board.size()):
		var b: LinkBlock = blocks_on_board[i]
		var old_pos: Vector2i = b.grid_pos
		var new_pos: Vector2i = positions[i]
		# 交换 grid 中的引用
		grid[old_pos.y][old_pos.x] = null
		grid[new_pos.y][new_pos.x] = b
		# 更新方块坐标
		b.grid_pos = new_pos
		b.position = _grid_to_world(Vector2i(new_pos.x - 1, new_pos.y - 1), card_size, GameSettings.BLOCK_SPACING)

func find_hint() -> Array:
	for row1 in range(1, grid_rows - 1):
		for col1 in range(1, grid_columns - 1):
			var b1: LinkBlock = grid[row1][col1]
			if b1 == null:
				continue
			for row2 in range(1, grid_rows - 1):
				for col2 in range(1, grid_columns - 1):
					if row1 == row2 and col1 == col2:
						continue
					var b2: LinkBlock = grid[row2][col2]
					if b2 == null:
						continue
					if b1.item_id != b2.item_id:
						continue
					var path: Array = LinkPathFinder.find_path(grid, Vector2i(col1, row1), Vector2i(col2, row2))
					if not path.is_empty():
						return [b1, b2]
	return []

func check_no_moves() -> bool:
	return find_hint().is_empty()

func _grid_to_world(grid_pos: Vector2i, cell_size: Vector2, spacing: float) -> Vector2:
	var step: Vector2 = cell_size + Vector2(spacing, spacing)
	return board_origin + Vector2(
		float(grid_pos.x) * step.x,
		float(grid_pos.y) * step.y
	)

func _on_hint_pressed() -> void:
	var pair: Array = find_hint()
	if pair.size() == 2:
		var b1: LinkBlock = pair[0]
		var b2: LinkBlock = pair[1]
		selection_changed.emit(b1)
		await get_tree().create_timer(0.6).timeout
		if is_instance_valid(b2):
			selection_changed.emit(b2)
			await get_tree().create_timer(0.6).timeout
		selection_changed.emit(null)

func _on_shuffle_pressed() -> void:
	shuffle_board()

func _on_no_valid_moves() -> void:
	shuffle_board()
	if check_no_moves():
		%GameHUD.set_status("已无解，请重启本局")

func _ready() -> void:
	var border: SelectionBorder = %SelectionBorder
	selection_changed.connect(border.attach_to)

	var hud: GameHUD = %GameHUD
	hud.back_pressed.connect(func() -> void: get_tree().change_scene_to_file("res://scenes/main_menu/main_menu.tscn"))
	hud.restart_pressed.connect(func() -> void: start_game(difficulty))
	hud.hint_pressed.connect(_on_hint_pressed)
	hud.shuffle_pressed.connect(_on_shuffle_pressed)
	hud.show_link_buttons(true, true)

	no_valid_moves.connect(_on_no_valid_moves)

	start_game(GameSettings.current_difficulty)
