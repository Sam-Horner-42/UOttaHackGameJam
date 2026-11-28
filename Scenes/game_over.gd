extends CanvasLayer
## The game over screen. Hidden until [method show_game_over] is called.
## Retry resets Globals and restarts the main scene.

@onready var reason_label: Label = $Dim/VBoxContainer/Reason
@onready var retry_button: Button = $Dim/VBoxContainer/RetryButton

func _ready() -> void:
	hide()
	retry_button.pressed.connect(_on_retry_pressed)

## Shows the screen, with [param reason] explaining how the game ended.
func show_game_over(reason: String) -> void:
	reason_label.text = reason
	show()

func _on_retry_pressed() -> void:
	Globals.reset()
	get_tree().reload_current_scene()