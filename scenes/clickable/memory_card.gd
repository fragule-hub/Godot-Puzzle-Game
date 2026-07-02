class_name MemoryCard
extends BaseClickableItem

signal flipped

const FLIP_DURATION: float = 0.35

var is_face_up: bool = false
var is_matched: bool = false
var _flip_tween: Tween = null

# ⚠️ 所有节点访问使用 get_node("%Name")，因为 setup() 在 add_child() 之前调用

func _get_back_sprite() -> Sprite2D:
	return get_node("%BackSprite") as Sprite2D

func _get_display_sprite() -> Sprite2D:
	return get_node("%DisplaySprite") as Sprite2D

func setup(id: int, front_image_path: String, new_size: Vector2) -> void:
	super.setup(id, front_image_path, new_size)
	var display_spr: Sprite2D = _get_display_sprite()
	var back_spr: Sprite2D = _get_back_sprite()
	if back_spr == null:
		return
	var back_tex: Texture2D = load(AssetLoader.get_card_back_path()) as Texture2D
	back_spr.texture = back_tex
	_apply_scale()
	if display_spr != null:
		display_spr.visible = false
	back_spr.visible = true

func _apply_scale() -> void:
	super._apply_scale()
	var back_spr: Sprite2D = _get_back_sprite()
	if back_spr == null or back_spr.texture == null:
		return
	var back_tex_size: Vector2 = back_spr.texture.get_size()
	if back_tex_size.x <= 0.0 or back_tex_size.y <= 0.0:
		return
	back_spr.scale = item_size / back_tex_size

func _get_back_material() -> ShaderMaterial:
	var back_spr: Sprite2D = _get_back_sprite()
	if back_spr == null:
		return null
	return back_spr.material as ShaderMaterial

func _get_front_material() -> ShaderMaterial:
	var display_spr: Sprite2D = _get_display_sprite()
	if display_spr == null:
		return null
	return display_spr.material as ShaderMaterial

# ⚠️ 翻牌动画分两阶段，避免双 Sprite 重叠：
#   前半段（0 → 0.175s）：仅背面可见，两面同步旋转
#   中点：切换可见性（背面隐藏、正面显示）
#   后半段（0.175s → 0.35s）：仅正面可见，两面继续旋转到最终角度
func flip_to_front() -> void:
	if _flip_tween and _flip_tween.is_valid():
		_flip_tween.kill()
	disable_input()
	var display_spr: Sprite2D = _get_display_sprite()
	var back_spr: Sprite2D = _get_back_sprite()
	if display_spr == null or back_spr == null:
		return

	# 初始：仅背面可见
	display_spr.visible = false
	back_spr.visible = true

	# 前半段：0 → 0.175s，背面从正面转到侧面
	_flip_tween = create_tween()
	_flip_tween.set_parallel(true)
	_flip_tween.tween_method(_set_front_rot_y, -180.0, -90.0, FLIP_DURATION * 0.5)
	_flip_tween.tween_method(_set_back_rot_y, 0.0, 90.0, FLIP_DURATION * 0.5)

	# 中点：切换可见性（背面刚好呈侧面，切换无闪烁）
	_flip_tween.chain().tween_callback(func() -> void:
		display_spr.visible = true
		back_spr.visible = false
	)

	# 后半段：0.175s → 0.35s，正面从侧面转到正面
	_flip_tween.set_parallel(true)
	_flip_tween.tween_method(_set_front_rot_y, -90.0, 0.0, FLIP_DURATION * 0.5)
	_flip_tween.tween_method(_set_back_rot_y, 90.0, 180.0, FLIP_DURATION * 0.5)

	# 完成
	_flip_tween.chain().tween_callback(func() -> void:
		is_face_up = true
		if not is_matched:
			enable_input()
		_restore_hover_state()      # ★ 安全兜底
		flipped.emit()
	)

func flip_to_back() -> void:
	if _flip_tween and _flip_tween.is_valid():
		_flip_tween.kill()
	disable_input()
	var display_spr: Sprite2D = _get_display_sprite()
	var back_spr: Sprite2D = _get_back_sprite()
	if display_spr == null or back_spr == null:
		return

	# 初始：仅正面可见
	display_spr.visible = true
	back_spr.visible = false

	# 前半段：0 → 0.175s，正面从正面转到侧面
	_flip_tween = create_tween()
	_flip_tween.set_parallel(true)
	_flip_tween.tween_method(_set_front_rot_y, 0.0, -90.0, FLIP_DURATION * 0.5)
	_flip_tween.tween_method(_set_back_rot_y, 180.0, 90.0, FLIP_DURATION * 0.5)

	# 中点：切换可见性
	_flip_tween.chain().tween_callback(func() -> void:
		display_spr.visible = false
		back_spr.visible = true
	)

	# 后半段：0.175s → 0.35s，背面从侧面转到正面
	_flip_tween.set_parallel(true)
	_flip_tween.tween_method(_set_front_rot_y, -90.0, -180.0, FLIP_DURATION * 0.5)
	_flip_tween.tween_method(_set_back_rot_y, 90.0, 0.0, FLIP_DURATION * 0.5)

	# 完成
	_flip_tween.chain().tween_callback(func() -> void:
		is_face_up = false
		enable_input()
		_restore_hover_state()      # ★ 安全兜底
		flipped.emit()
	)

func set_matched() -> void:
	is_matched = true
	disable_input()
	_kill_scale_tween()
	var tween: Tween = create_tween()
	# 缩小 (0.08s)
	tween.tween_property(self, "scale", Vector2(0.85, 0.85), 0.08)
	# 放大 + 淡出并行 (0.35s)
	tween.chain().set_parallel(true)
	tween.tween_property(self, "scale", Vector2(1.15, 1.15), 0.35)
	tween.tween_property(self, "modulate:a", 0.0, 0.35).set_ease(Tween.EASE_OUT)
	tween.chain().tween_callback(queue_free)

func reset_card() -> void:
	is_face_up = false
	is_matched = false
	var display_spr: Sprite2D = _get_display_sprite()
	var back_spr: Sprite2D = _get_back_sprite()
	if display_spr != null:
		display_spr.visible = false
	if back_spr != null:
		back_spr.visible = true
	_set_front_rot_y(-180.0)
	_set_back_rot_y(0.0)
	_kill_scale_tween()
	scale = Vector2.ONE
	modulate.a = 1.0
	enable_input()

func _set_front_rot_y(deg: float) -> void:
	var mat: ShaderMaterial = _get_front_material()
	if mat != null:
		mat.set_shader_parameter("rot_y_deg", deg)

func _set_back_rot_y(deg: float) -> void:
	var mat: ShaderMaterial = _get_back_material()
	if mat != null:
		mat.set_shader_parameter("rot_y_deg", deg)
