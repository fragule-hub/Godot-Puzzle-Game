class_name CreditsPanel
extends Control

@onready var mask: ColorRect = %MaskColorRect
@onready var close_btn: Button = %CloseBtn

func _ready() -> void:
	close_btn.pressed.connect(_on_close)
	mask.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed:
			_on_close()
	)

func _on_close() -> void:
	queue_free()
