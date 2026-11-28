extends CanvasLayer
## Shows Scrooge's profits and holds the action buttons.
## The buttons don't do anything themselves. They emit signals that
## the main scene listens to. While they can be pressed, they pulse to
## show the player it's time to decide.

## Emitted when the Send button is pressed.
signal send_pressed
## Emitted when the Burn button is pressed.
signal burn_pressed

## How much bigger the buttons get at the top of a pulse (0.08 = 8%).
@export var button_pulse_amount: float = 0.08
## How many times per second the buttons pulse.
@export var button_pulse_speed: float = 1.5

@onready var profits_label: Label = $Stats/ProfitsLabel
@onready var send_button: Button = $MarginContainer/Buttons/SendButton
@onready var burn_button: Button = $MarginContainer/Buttons/BurnButton

## Whether the buttons can be pressed right now.
var buttons_enabled: bool = true
## Seconds the buttons have been pulsing, so each pulse starts from normal size.
var pulse_time: float = 0.0


func _ready() -> void:
	Globals.profits_changed.connect(_on_profits_changed)
	_on_profits_changed(Globals.profits)

	send_button.pressed.connect(send_pressed.emit)
	burn_button.pressed.connect(burn_pressed.emit)

func _process(delta: float) -> void:
	var pulsing := buttons_enabled and Globals.playing
	var button_scale := Vector2.ONE
	if pulsing:
		pulse_time += delta
		# Starts at 0 when pulsing begins, so the buttons don't jump.
		var wave := 0.5 - 0.5 * cos(pulse_time * button_pulse_speed * TAU)
		button_scale = Vector2.ONE * (1.0 + button_pulse_amount * wave)
	for button in [send_button, burn_button]:
		button.pivot_offset = button.size / 2.0  # grow from the middle
		button.scale = button_scale

## Turns the action buttons on or off. They pulse while on.
func set_buttons_enabled(enabled: bool) -> void:
	buttons_enabled = enabled
	pulse_time = 0.0
	send_button.disabled = not enabled
	burn_button.disabled = not enabled


func _on_profits_changed(amount: float) -> void:
	profits_label.text = "Scrooge's profits: $%d" % int(amount)
