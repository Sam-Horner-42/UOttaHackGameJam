extends CanvasLayer
## Shows the player's warmth and Scrooge's profits, and holds the action buttons.
## The buttons don't do anything themselves. They emit signals that
## the main scene listens to.

## Emitted when the Send button is pressed.
signal send_pressed
## Emitted when the Burn button is pressed.
signal burn_pressed

@onready var warmth_label: Label = $Stats/WarmthLabel
@onready var profits_label: Label = $Stats/ProfitsLabel
@onready var send_button: Button = $MarginContainer/Buttons/SendButton
@onready var burn_button: Button = $MarginContainer/Buttons/BurnButton


func _ready() -> void:
	Globals.warmth_changed.connect(_on_warmth_changed)
	Globals.profits_changed.connect(_on_profits_changed)
	_on_warmth_changed(Globals.warmth)
	_on_profits_changed(Globals.profits)

	send_button.pressed.connect(send_pressed.emit)
	burn_button.pressed.connect(burn_pressed.emit)

## Turns the action buttons on or off.
func set_buttons_enabled(enabled: bool) -> void:
	send_button.disabled = not enabled
	burn_button.disabled = not enabled


func _on_warmth_changed(amount: float) -> void:
	warmth_label.text = "Warmth: %d" % int(amount)

func _on_profits_changed(amount: int) -> void:
	profits_label.text = "Scrooge's profits: $%d" % amount
