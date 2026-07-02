class_name CreditsPanel
extends Control

const FADE_DURATION: float = 0.2

@onready var mask: ColorRect = %MaskColorRect
@onready var close_btn: Button = %CloseBtn

var _tween: Tween


func _ready() -> void:
	modulate.a = 0.0
	var tween: Tween = create_tween()
	tween.tween_property(self, "modulate:a", 1.0, FADE_DURATION)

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
	close_btn.disabled = true
	mask.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_kill_tween()
	_tween = create_tween()
	_tween.tween_property(self, "modulate:a", 0.0, FADE_DURATION)
	_tween.tween_callback(queue_free)


func _kill_tween() -> void:
	if _tween and _tween.is_valid():
		_tween.kill()
		_tween = null
