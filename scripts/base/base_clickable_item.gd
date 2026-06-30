class_name BaseClickableItem
extends Area2D

signal item_clicked(item: BaseClickableItem)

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

func _ready() -> void:
	input_event.connect(_on_input_event)

func _on_input_event(_viewport: Node, event: InputEvent, _shape_idx: int) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		item_clicked.emit(self)
