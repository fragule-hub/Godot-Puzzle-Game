class_name TransitionOverlay
extends CanvasLayer

@onready var color_rect: ColorRect = %ColorRect


func fade_in(duration: float = 0.4) -> Tween:
	var tween: Tween = create_tween()
	tween.tween_property(color_rect, "modulate:a", 1.0, duration)
	return tween


func fade_out(duration: float = 0.4) -> Tween:
	var tween: Tween = create_tween()
	tween.tween_property(color_rect, "modulate:a", 0.0, duration)
	return tween


func _ready() -> void:
	color_rect.modulate = Color(0, 0, 0, 0)
