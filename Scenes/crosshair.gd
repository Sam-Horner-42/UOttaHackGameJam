class_name Crosshair
extends Node2D
## Replaces the mouse cursor with a crosshair while [member active] is true.
## Keep it inside a CanvasLayer with a high Layer so it draws above everything.
## It only shows where the player is aiming. Clicks still go to whatever
## is under the mouse.

## The crosshair image, centred on the mouse. If empty, a placeholder is drawn.
@export var texture: Texture2D:
	set(value):
		texture = value
		queue_redraw()
## Size of the placeholder crosshair.
@export var placeholder_size: float = 32.0
## Colour of the placeholder crosshair.
@export var placeholder_color: Color = Color(1, 0.2, 0.2)
## Whether the crosshair is shown. While it is, the normal cursor is hidden.
@export var active: bool = true:
	set(value):
		active = value
		visible = value
		Input.mouse_mode = Input.MOUSE_MODE_HIDDEN if value else Input.MOUSE_MODE_VISIBLE

func _ready() -> void:
	position = get_viewport().get_mouse_position()
	active = active  # apply the cursor setting once the game starts

func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		position = event.position

func _exit_tree() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE  # never leave the cursor hidden

func _draw() -> void:
	if texture:
		draw_texture(texture, -texture.get_size() / 2.0)  # centred on the mouse
		return
	# Placeholder: a circle with four lines pointing at the centre.
	var r := placeholder_size / 2.0
	var w := 2.0
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 32, placeholder_color, w)
	draw_line(Vector2(-r * 1.5, 0), Vector2(-r * 0.4, 0), placeholder_color, w)
	draw_line(Vector2(r * 0.4, 0), Vector2(r * 1.5, 0), placeholder_color, w)
	draw_line(Vector2(0, -r * 1.5), Vector2(0, -r * 0.4), placeholder_color, w)
	draw_line(Vector2(0, r * 0.4), Vector2(0, r * 1.5), placeholder_color, w)