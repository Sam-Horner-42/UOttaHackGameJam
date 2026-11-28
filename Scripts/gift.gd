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
## Regular wrapping papers. Each normal gift gets one of these at random.
@export var wrapped_textures: Array[Texture2D] = []
## Wrapping paper used only for gifts marked [member GiftData.is_rare].
@export var rare_wrapped_texture: Texture2D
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
	_show(_pick_wrapping())

## Rare gifts get the rare paper; everything else gets a random regular one.
func _pick_wrapping() -> Texture2D:
	if gift.is_rare and rare_wrapped_texture:
		return rare_wrapped_texture
	if not wrapped_textures.is_empty():
		return wrapped_textures.pick_random()
	return gift.texture  # no paper set up yet: show what's inside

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