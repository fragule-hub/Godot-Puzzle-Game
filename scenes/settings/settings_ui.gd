class_name SettingsUI
extends Control

@onready var title_label: Label = %TitleLabel
@onready var low_btn: Button = %LowBtn
@onready var medium_btn: Button = %MediumBtn
@onready var high_btn: Button = %HighBtn
@onready var difficulty_display: DifficultyDisplay = %DifficultyDisplay
@onready var start_btn: Button = %StartBtn

func _ready() -> void:
    if GameSettings.current_game_type == GameSettings.GameType.MEMORY:
        title_label.text = "记忆翻牌 · 设置"
    else:
        title_label.text = "连连看 · 设置"
    _refresh_ui()
    low_btn.pressed.connect(func() -> void: _set_difficulty(GameSettings.Difficulty.LOW))
    medium_btn.pressed.connect(func() -> void: _set_difficulty(GameSettings.Difficulty.MEDIUM))
    high_btn.pressed.connect(func() -> void: _set_difficulty(GameSettings.Difficulty.HIGH))
    %BackBtn.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://scenes/main_menu/main_menu.tscn"))
    start_btn.pressed.connect(_on_start)

func _set_difficulty(d: GameSettings.Difficulty) -> void:
    GameSettings.current_difficulty = d
    _refresh_ui()

func _refresh_ui() -> void:
    var d: GameSettings.Difficulty = GameSettings.current_difficulty
    low_btn.button_pressed = (d == GameSettings.Difficulty.LOW)
    medium_btn.button_pressed = (d == GameSettings.Difficulty.MEDIUM)
    high_btn.button_pressed = (d == GameSettings.Difficulty.HIGH)
    difficulty_display.show_params(GameSettings.current_game_type, d)

func _on_start() -> void:
    match GameSettings.current_game_type:
        GameSettings.GameType.MEMORY:
            get_tree().change_scene_to_file("res://scenes/memory_game/memory_game.tscn")
        GameSettings.GameType.LINK:
            get_tree().change_scene_to_file("res://scenes/link_game/link_game.tscn")
