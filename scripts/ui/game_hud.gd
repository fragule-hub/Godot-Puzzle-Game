class_name GameHUD
extends PanelContainer

signal back_pressed
signal restart_pressed
signal hint_pressed
signal shuffle_pressed

@onready var back_btn: Button = %BackBtn
@onready var restart_btn: Button = %RestartBtn
@onready var hint_btn: Button = %HintBtn
@onready var shuffle_btn: Button = %ShuffleBtn
@onready var status_label: Label = %StatusLabel

func _ready() -> void:
	back_btn.pressed.connect(func() -> void: back_pressed.emit())
	restart_btn.pressed.connect(func() -> void: restart_pressed.emit())
	hint_btn.pressed.connect(func() -> void: hint_pressed.emit())
	shuffle_btn.pressed.connect(func() -> void: shuffle_pressed.emit())
	hint_btn.visible = false
	shuffle_btn.visible = false

func show_link_buttons(show_hint: bool, show_shuffle: bool) -> void:
	hint_btn.visible = show_hint
	shuffle_btn.visible = show_shuffle

func set_status(text: String) -> void:
	status_label.text = text
