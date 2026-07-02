class_name MainMenuUI
extends Control

@onready var memory_btn: Button = %MemoryBtn
@onready var link_btn: Button = %LinkBtn
@onready var settings_btn: Button = %SettingsBtn
@onready var credits_btn: Button = %CreditsBtn
@onready var exit_btn: Button = %ExitBtn

func _ready() -> void:
	memory_btn.pressed.connect(func() -> void:
		GameSettings.current_game_type = GameSettings.GameType.MEMORY
		SceneManager.go_to_game_config()
	)
	link_btn.pressed.connect(func() -> void:
		GameSettings.current_game_type = GameSettings.GameType.LINK
		SceneManager.go_to_game_config()
	)
	settings_btn.pressed.connect(_on_settings_pressed)
	credits_btn.pressed.connect(_on_credits_pressed)
	exit_btn.pressed.connect(func() -> void: get_tree().quit())

func _on_settings_pressed() -> void:
	var panel: SettingsPanel = get_node("/root/SettingsPanel")
	panel.open()

func _on_credits_pressed() -> void:
	var panel: CreditsPanel = preload("res://scenes/credits/credits_panel.tscn").instantiate()
	add_child(panel)
