class_name BaseClickableItem
extends Area2D

signal item_clicked(item: BaseClickableItem)

# ── 悬停增强 ──────────────────────────────────

const HOVER_SCALE: float = 1.1
const HOVER_DURATION: float = 0.1

var _is_hovered: bool = false
var _scale_tween: Tween

signal hovered(item: BaseClickableItem)
signal unhovered(item: BaseClickableItem)

# ── 原有成员 ──────────────────────────────────

var item_id: int = 0
var item_image_path: String = ""
var item_size: Vector2 = Vector2.ZERO
var grid_pos: Vector2i = Vector2i.ZERO

# ⚠️ 注意：setup() 在 add_child() 之前调用，此时 _ready 尚未执行，
# @onready 变量不可用。因此所有节点访问均使用 get_node("%NodeName") 方式。

func setup(id: int, image_path: String, new_size: Vector2) -> void:
	item_id = id
	item_image_path = image_path
	item_size = new_size
	var sprite: Sprite2D = get_node("%DisplaySprite") as Sprite2D
	if sprite != null:
		sprite.texture = load(image_path) as Texture2D
	_apply_scale()
	var shape_node: CollisionShape2D = get_node("%Shape2D") as CollisionShape2D
	if shape_node != null and shape_node.shape != null:
		shape_node.shape.size = new_size

func set_size(new_size: Vector2) -> void:
	item_size = new_size
	_apply_scale()
	var shape_node: CollisionShape2D = get_node("%Shape2D") as CollisionShape2D
	if shape_node != null and shape_node.shape != null:
		shape_node.shape.size = new_size

# ⚠️ 子类若新增显示节点（如 MemoryCard 的 back_sprite），重写此方法同步缩放
func _apply_scale() -> void:
	var sprite: Sprite2D = get_node("%DisplaySprite") as Sprite2D
	if sprite == null or sprite.texture == null:
		return
	var tex_size: Vector2 = sprite.texture.get_size()
	if tex_size.x <= 0.0 or tex_size.y <= 0.0:
		return
	sprite.scale = item_size / tex_size

# ⚠️ Area2D 的 input_event 信号受 input_pickable 控制，不受 monitoring 影响
func disable_input() -> void:
	input_pickable = false

func enable_input() -> void:
	input_pickable = true

# ── 统一的 scale 动画接口 ──────────────────────
# 基类与子类均通过此方法修改 scale，确保同一时间只有一条 tween 控制 scale
# on_complete 支持多步链式调用（如 LinkBlock 弹跳：放大 → 回弹 → 恢复）

func animate_scale(target: Vector2, duration: float, on_complete: Callable = Callable()) -> void:
	if _scale_tween and _scale_tween.is_valid():
		_scale_tween.kill()
	_scale_tween = create_tween()
	_scale_tween.tween_property(self, "scale", target, duration).set_ease(Tween.EASE_OUT)
	if on_complete.is_valid():
		_scale_tween.tween_callback(on_complete)

func _kill_scale_tween() -> void:
	if _scale_tween and _scale_tween.is_valid():
		_scale_tween.kill()

# ── 悬停恢复 ──────────────────────────────────
# 子类动画完成后调用——根据 _is_hovered 将 scale 恢复为悬停或正常状态

func _restore_hover_state() -> void:
	if not is_inside_tree():
		return
	if _is_hovered:
		animate_scale(Vector2(HOVER_SCALE, HOVER_SCALE), HOVER_DURATION)
	else:
		animate_scale(Vector2.ONE, HOVER_DURATION)

# ── 信号处理 ──────────────────────────────────

func _on_mouse_entered() -> void:
	_is_hovered = true
	animate_scale(Vector2(HOVER_SCALE, HOVER_SCALE), HOVER_DURATION)
	AudioManager.play_se(AudioManager.SE_HOVER)
	hovered.emit(self)

func _on_mouse_exited() -> void:
	_is_hovered = false
	animate_scale(Vector2.ONE, HOVER_DURATION)
	unhovered.emit(self)

func _on_input_event(_viewport: Node, event: InputEvent, _shape_idx: int) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		AudioManager.play_se(AudioManager.SE_CLICK)
		item_clicked.emit(self)

func _ready() -> void:
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)
	input_event.connect(_on_input_event)
