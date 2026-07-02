class_name MainMenuUI
extends Control

@onready var memory_btn: Button = %MemoryBtn
@onready var link_btn: Button = %LinkBtn
@onready var exit_btn: Button = %ExitBtn

func _ready() -> void:
	memory_btn.pressed.connect(func() -> void:
		GameSettings.current_game_type = GameSettings.GameType.MEMORY
		get_tree().change_scene_to_file("res://scenes/game_config/game_config.tscn")
	)
	link_btn.pressed.connect(func() -> void:
		GameSettings.current_game_type = GameSettings.GameType.LINK
		get_tree().change_scene_to_file("res://scenes/game_config/game_config.tscn")
	)
	exit_btn.pressed.connect(func() -> void: get_tree().quit())
