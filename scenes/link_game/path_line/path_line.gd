class_name PathLine
extends Line2D

# board_origin 已是"第一格中心"，_grid_to_world 也是 origin + grid_pos * step
# 这里直接对齐，不要多加 cell_size/2，否则连线会偏移半格
func draw_path(path: Array[Vector2i], cell_size: Vector2, origin: Vector2, spacing: float) -> void:
	clear_points()
	var step: Vector2 = cell_size + Vector2(spacing, spacing)
	for p: Vector2i in path:
		add_point(origin + Vector2(
			float(p.x - 1) * step.x,
			float(p.y - 1) * step.y
		))
	visible = true
	default_color = Color.YELLOW
	width = 3.0
	var tween: Tween = create_tween()
	tween.tween_interval(0.15)
	tween.tween_property(self, "modulate:a", 0.0, 0.3)
	tween.tween_callback(func() -> void:
		visible = false
		modulate.a = 1.0
		clear_points()
	)
