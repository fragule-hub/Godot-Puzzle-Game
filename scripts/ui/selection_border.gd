class_name SelectionBorder
extends Panel

var _tween: Tween = null

func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE

# 移动到目标 item 并显示（item 为 null 时隐藏）
# ⚠️ pivot_offset 必须设为 size/2，否则 scale 弹跳以左上角为轴
func attach_to(item: BaseClickableItem) -> void:
	if item == null:
		_hide_border()
		return

	size = item.item_size + Vector2(8.0, 8.0)
	pivot_offset = size / 2.0

	var target_pos: Vector2 = item.position - size / 2.0

	if _tween and _tween.is_valid():
		_tween.kill()

	_tween = create_tween()
	if not visible:
		visible = true
		position = target_pos
		scale = Vector2(0.6, 0.6)
		_tween.tween_property(self, "scale", Vector2(1.0, 1.0), 0.15) \
			.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	else:
		_tween.tween_property(self, "position", target_pos, 0.15) \
			.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)

func _hide_border() -> void:
	if _tween and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "scale", Vector2(0.6, 0.6), 0.1)
	_tween.tween_callback(func() -> void:
		visible = false
		scale = Vector2(1.0, 1.0)
	)
