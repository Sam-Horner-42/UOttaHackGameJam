extends CanvasLayer
## Shows the player's money and warmth, and holds the action buttons.
## The buttons don't do anything themselves. They emit signals that
## the main scene listens to.

## Emitted when the Send button is pressed.
signal send_pressed
## Emitted when the Steal button is pressed.
signal steal_pressed
## Emitted when the Burn button is pressed.
signal burn_pressed

@onready var money_label: Label = $Stats/MoneyLabel
@onready var warmth_label: Label = $Stats/WarmthLabel
@onready var profits_label: Label = $Stats/ProfitsLabel
@onready var send_button: Button = $MarginContainer/Buttons/SendButton
@onready var steal_button: Button = $MarginContainer/Buttons/StealButton
@onready var burn_button: Button = $MarginContainer/Buttons/BurnButton


func _ready() -> void:
	Globals.money_changed.connect(_on_money_changed)
	Globals.warmth_changed.connect(_on_warmth_changed)
	Globals.profits_changed.connect(_on_profits_changed)
	_on_money_changed(Globals.money)
	_on_warmth_changed(Globals.warmth)
	_on_profits_changed(Globals.profits)

	send_button.pressed.connect(send_pressed.emit)
	steal_button.pressed.connect(steal_pressed.emit)
	burn_button.pressed.connect(burn_pressed.emit)

## Turns all three action buttons on or off.
func set_buttons_enabled(enabled: bool) -> void:
	send_button.disabled = not enabled
	steal_button.disabled = not enabled
	burn_button.disabled = not enabled


func _on_warmth_changed(amount: float) -> void:
	warmth_label.text = "Warmth: %d" % int(amount)

func _on_money_changed(amount: int) -> void:
	money_label.text = "Your money: $%d" % amount

func _on_profits_changed(amount: int) -> void:
	profits_label.text = "Scrooge's profits: $%d" % amount
