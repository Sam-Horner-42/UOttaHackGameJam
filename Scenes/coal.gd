extends StaticBody2D

@onready var sprite: Sprite2D = $CoalSprite
var base_scale: Vector2
var tween: Tween

func _ready() -> void:
    base_scale = sprite.scale  # remember the normal size

func scale_to(target: Vector2) -> void:
    if tween:
        tween.kill()
    tween = create_tween()
    tween.tween_property(sprite, "scale", target, 0.1)

func _on_mouse_entered() -> void:
    scale_to(base_scale * 1.2)  # grow while hovered

func _on_mouse_exited() -> void:
    scale_to(base_scale)  # back to normal

func _on_input_event(viewport: Node, event: InputEvent, shape_idx: int) -> void:
    if event.is_action_pressed("leftMouseButton"):
        print("coal clicked")  # put your click logic here