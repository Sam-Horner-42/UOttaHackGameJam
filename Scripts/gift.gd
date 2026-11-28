extends StaticBody2D
## A gift that can be hovered and clicked.
##
## This scene is the same for every gift. Everything that makes one gift
## different from another (picture, value, warmth) comes from the
## [GiftData] in [member gift].

## The data for this gift. Set it in the Inspector, or from code
## before the node is added to the scene.
@export var gift: GiftData

## How much bigger the gift gets while hovered.
@export var hover_scale: float = 1.2

@onready var sprite: Sprite2D = $Sprite
@onready var collision: CollisionShape2D = $CollisionShape2D

var base_scale: Vector2
var tween: Tween

func _ready() -> void:
	base_scale = sprite.scale
	if gift == null or gift.texture == null:
		push_warning("%s has no GiftData or texture assigned." % name)
		return
	sprite.texture = gift.texture
	_fit_collision_to_sprite()

## Makes the hover/click area match the size of the gift's picture,
## so gifts of different sizes don't need their shapes set by hand.
func _fit_collision_to_sprite() -> void:
	var shape := RectangleShape2D.new()
	shape.size = gift.texture.get_size() * base_scale
	collision.shape = shape
	collision.position = sprite.position

## Smoothly scales the sprite to [param target].
func scale_to(target: Vector2) -> void:
	if tween:
		tween.kill()
	tween = create_tween()
	tween.tween_property(sprite, "scale", target, 0.1)

func _on_mouse_entered() -> void:
	scale_to(base_scale * hover_scale)

func _on_mouse_exited() -> void:
	scale_to(base_scale)

func _on_input_event(viewport: Node, event: InputEvent, shape_idx: int) -> void:
	if gift and event.is_action_pressed("leftMouseButton"):
		print("clicked ", gift.name)  # your click logic goes here