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
	_connect_urls()


func _connect_urls() -> void:
	for label in find_children("*", "RichTextLabel", true, false):
		label.meta_clicked.connect(_on_url_clicked)


func _on_url_clicked(url: String) -> void:
	OS.shell_open(url)

func _on_close() -> void:
	queue_free()
