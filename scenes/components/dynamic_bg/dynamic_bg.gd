class_name DynamicBg
extends Sprite2D

@export var scroll_speed: Vector2 = Vector2(30.0, 15.0)

var _tex_size: Vector2


func _ready() -> void:
	_tex_size = texture.get_size()
	region_rect.size = get_viewport_rect().size
	get_viewport().size_changed.connect(_on_viewport_size_changed)


func _on_viewport_size_changed() -> void:
	region_rect.size = get_viewport_rect().size


func _process(delta: float) -> void:
	var pos: Vector2 = region_rect.position + scroll_speed * delta
	region_rect.position = Vector2(
		wrapf(pos.x, 0.0, _tex_size.x),
		wrapf(pos.y, 0.0, _tex_size.y),
	)
