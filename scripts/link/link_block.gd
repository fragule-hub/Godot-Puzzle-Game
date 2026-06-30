class_name LinkBlock
extends BaseClickableItem

var is_selected: bool = false
var is_removed: bool = false

func select() -> void:
	is_selected = true
	var tween: Tween = create_tween()
	tween.tween_property(self, "scale", Vector2(1.1, 1.1), 0.1)
	tween.tween_property(self, "scale", Vector2(1.0, 1.0), 0.1)

func deselect() -> void:
	is_selected = false
	var tween: Tween = create_tween()
	tween.tween_property(self, "scale", Vector2(1.0, 1.0), 0.1)

func remove_animation() -> void:
	disable_input()
	is_removed = true
	var tween: Tween = create_tween()
	tween.tween_property(self, "scale", Vector2(0.0, 0.0), 0.2)
	tween.parallel().tween_property(self, "modulate:a", 0.0, 0.2)
	tween.tween_callback(queue_free)

func reset_block() -> void:
	is_selected = false
	is_removed = false
	scale = Vector2(1.0, 1.0)
	modulate.a = 1.0
	enable_input()
