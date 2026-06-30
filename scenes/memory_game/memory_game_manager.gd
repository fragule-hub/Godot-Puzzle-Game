class_name MemoryGameManager
extends BaseGameManager

var first_card: MemoryCard = null
var pending_pairs: Array[Dictionary] = []  # [{card1: MemoryCard, card2: MemoryCard}] — 等待翻回的牌对
var matched_pairs: int = 0
var total_pairs: int = 0

# ⚠️ 检查某张牌是否正在待翻回状态
func _is_card_pending(card: MemoryCard) -> bool:
	for pair in pending_pairs:
		if pair["card1"] == card or pair["card2"] == card:
			return true
	return false

func start_game(new_difficulty: GameSettings.Difficulty) -> void:
	difficulty = new_difficulty
	var params: Dictionary = GameSettings.MEMORY_PARAMS[difficulty]
	grid_rows = params.rows
	grid_columns = params.cols
	total_pairs = params.pairs
	matched_pairs = 0
	first_card = null
	pending_pairs.clear()
	is_game_active = true
	clear_board()
	setup_board()
	%GameHUD.set_status("配对: 0/%d" % total_pairs)

func setup_board() -> void:
	card_size = GameSettings.get_card_size(difficulty)
	var pairs: Array[Dictionary] = AssetLoader.get_poker_pairs(total_pairs)
	if pairs.is_empty():
		return
	board_origin = _calc_board_origin(card_size, GameSettings.CARD_SPACING, grid_columns, grid_rows)
	for i in range(grid_rows * grid_columns):
		var card: MemoryCard = preload("res://scenes/memory_game/memory_card.tscn").instantiate()
		var entry: Dictionary = pairs[i]
		card.setup(entry.id, entry.path, card_size)
		card.grid_pos = Vector2i(i % grid_columns, int(i / float(grid_columns)))
		card.position = _grid_to_world(card.grid_pos, card_size, GameSettings.CARD_SPACING)
		card.item_clicked.connect(_on_item_clicked)
		game_board.add_child(card)
		items.append(card)

func _on_item_clicked(item: BaseClickableItem) -> void:
	var card: MemoryCard = item as MemoryCard
	if card == null:
		return
	# 已翻面、已匹配、正在待翻回 —— 不可点击
	if card.is_face_up or card.is_matched:
		return
	if _is_card_pending(card):
		return

	if first_card == null:
		# 第一张：翻面，等待配对
		card.flip_to_front()
		first_card = card
		selection_changed.emit(card)
	else:
		# 第二张：防止双击同一张
		if card == first_card:
			return
		card.flip_to_front()
		# ⚠️ 关键：立即释放 first_card，玩家可以马上开始选下一对
		var prev: MemoryCard = first_card
		first_card = null
		# 立即隐藏选择框，不等动画结束
		selection_changed.emit(null)
		# 等待第二张翻面完成后判断匹配
		card.flipped.connect(func() -> void:
			_check_match(prev, card)
		, CONNECT_ONE_SHOT)

func _check_match(card1: MemoryCard, card2: MemoryCard) -> void:
	if card1.item_id == card2.item_id:
		card1.set_matched()
		card2.set_matched()
		matched_pairs += 1
		%GameHUD.set_status("配对: %d/%d" % [matched_pairs, total_pairs])
		selection_changed.emit(null)
		if matched_pairs == total_pairs:
			game_won.emit()
	else:
		# 不匹配：加入待翻回列表，1 秒后翻回
		var pair: Dictionary = {card1=card1, card2=card2}
		pending_pairs.append(pair)
		get_tree().create_timer(1.0).timeout.connect(func() -> void:
			_on_flip_back_timeout(pair)
		, CONNECT_ONE_SHOT)

func _on_flip_back_timeout(pair: Dictionary) -> void:
	pending_pairs.erase(pair)
	var c1: MemoryCard = pair["card1"]
	var c2: MemoryCard = pair["card2"]
	if is_instance_valid(c1):
		c1.flip_to_back()
	if is_instance_valid(c2):
		c2.flip_to_back()

func _grid_to_world(grid_pos: Vector2i, cell_size: Vector2, spacing: float) -> Vector2:
	var step: Vector2 = cell_size + Vector2(spacing, spacing)
	return board_origin + Vector2(
		float(grid_pos.x) * step.x,
		float(grid_pos.y) * step.y
	)

func _ready() -> void:
	var border: SelectionBorder = %SelectionBorder
	selection_changed.connect(border.attach_to)

	var hud: GameHUD = %GameHUD
	hud.back_pressed.connect(func() -> void: get_tree().change_scene_to_file("res://scenes/main_menu/main_menu.tscn"))
	hud.restart_pressed.connect(func() -> void: start_game(difficulty))

	start_game(GameSettings.current_difficulty)
