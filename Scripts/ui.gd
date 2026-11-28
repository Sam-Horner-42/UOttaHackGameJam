extends CanvasLayer
## Shows the player's money and warmth, and holds the action buttons.

@onready var money_label: Label = $Stats/MoneyLabel
@onready var warmth_label: Label = $Stats/WarmthLabel

func _ready() -> void:
	Globals.money_changed.connect(_on_money_changed)
	Globals.warmth_changed.connect(_on_warmth_changed)

	# Show the starting values right away, before anything changes.
	_on_money_changed(Globals.money)
	_on_warmth_changed(Globals.warmth)

	$MarginContainer/Buttons/SendButton.pressed.connect(_on_send_pressed)
	$MarginContainer/Buttons/StealButton.pressed.connect(_on_steal_pressed)
	$MarginContainer/Buttons/BurnButton.pressed.connect(_on_burn_pressed)

func _on_money_changed(amount: int) -> void:
	money_label.text = "Money: $%d" % amount

func _on_warmth_changed(amount: float) -> void:
	warmth_label.text = "Warmth: %d" % int(amount)

## Placeholder: send the current gift.
func _on_send_pressed() -> void:
	print("Send pressed")

## Placeholder: steal the current gift.
func _on_steal_pressed() -> void:
	print("Steal pressed")

## Placeholder: burn the current gift.
func _on_burn_pressed() -> void:
	print("Burn pressed")
