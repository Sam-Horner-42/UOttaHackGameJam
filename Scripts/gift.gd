class_name Gift
extends StaticBody2D
## A gift on the counter. It starts wrapped, and clicking it unwraps it.
##
## This scene is the same for every gift. Everything that makes one gift
## different from another (picture, value, warmth) comes from the
## [GiftData] in [member gift].

## Emitted when the player clicks the gift and it opens.
signal unwrapped

## The data for this gift. Set it before the node is added to the scene.
@export var gift: GiftData
## The picture shown before the gift is opened. The same for every gift.
@export var wrapped_texture: Texture2D
## How much bigger the gift gets while hovered.
@export var hover_scale: float = 1.2

@onready var sprite: Sprite2D = $Sprite
@onready var collision: CollisionShape2D = $CollisionShape2D

## [code]true[/code] once the player has opened the gift.
var is_unwrapped: bool = false
var base_scale: Vector2
var tween: Tween

func _ready() -> void:
	base_scale = sprite.scale
	if gift == null:
		push_warning("%s has no GiftData assigned." % name)
		return
	# Until your partner's wrapped art is set, fall back to the gift's own picture.
	_show(wrapped_texture if wrapped_texture else gift.texture)

## Opens the gift, shows what's inside, and emits [signal unwrapped].
func unwrap() -> void:
	if is_unwrapped:
		return
	is_unwrapped = true
	_show(gift.texture)
	scale_to(base_scale)
	unwrapped.emit()

## Shows [param texture] on the sprite and resizes the click area to match.
func _show(texture: Texture2D) -> void:
	if texture == null:
		push_warning("%s is missing a texture." % name)
		return
	sprite.texture = texture
	var shape := RectangleShape2D.new()
	shape.size = texture.get_size() * base_scale
	collision.shape = shape
	collision.position = sprite.position

## Smoothly scales the sprite to [param target].
func scale_to(target: Vector2) -> void:
	if tween:
		tween.kill()
	tween = create_tween()
	tween.tween_property(sprite, "scale", target, 0.1)

func _on_mouse_entered() -> void:
	if not is_unwrapped:  # only looks clickable while it can still be opened
		scale_to(base_scale * hover_scale)

func _on_mouse_exited() -> void:
	scale_to(base_scale)

func _on_input_event(_viewport: Node, event: InputEvent, _shape_idx: int) -> void:
	if gift and event.is_action_pressed("leftMouseButton"):
		unwrap()