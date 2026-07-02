class_name LinkBlock
extends BaseClickableItem

const SELECT_SCALE: float = 1.25

var is_selected: bool = false
var is_removed: bool = false

func select() -> void:
	is_selected = true
	animate_scale(Vector2(SELECT_SCALE, SELECT_SCALE), 0.1, func() -> void:
		animate_scale(Vector2.ONE, 0.1, _restore_hover_state)
	)

func deselect() -> void:
	is_selected = false
	_restore_hover_state()

func remove_animation() -> void:
	disable_input()
	is_removed = true
	_kill_scale_tween()
	var tween: Tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(self, "modulate:a", 0.0, 0.2)
	tween.tween_property(self, "scale", Vector2.ZERO, 0.2)
	tween.chain().tween_callback(queue_free)

func reset_block() -> void:
	is_selected = false
	is_removed = false
	_kill_scale_tween()
	scale = Vector2(1.0, 1.0)
	modulate.a = 1.0
	enable_input()
