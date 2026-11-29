extends CanvasLayer
## Shows the day and the time left in it, and holds the action buttons.
## The buttons don't do anything themselves. They emit signals that
## the main scene listens to. While they can be pressed, they pulse to
## show the player it's time to decide.
##
## In the top-right corner, an item bar shows the Gun while it's active and
## a Bomb button (with how many are left) while the player has any.
##
## Plays a cash register sound when a gift is sent and Scrooge makes money.

## Emitted when the Send button is pressed.
signal send_pressed
## Emitted when the Burn button is pressed.
signal burn_pressed

## How much bigger the buttons get at the top of a pulse (0.08 = 8%).
@export var button_pulse_amount: float = 0.08
## How many times per second the buttons pulse.
@export var button_pulse_speed: float = 1.5

@export_group("Item Bar")
## Picture shown in the item bar while the Gun is active.
@export var gun_icon_texture: Texture2D = preload("res://Assets/Gun.png")
## Picture on the Bomb button.
@export var bomb_icon_texture: Texture2D = preload("res://Assets/ChristmasBomb.png")
## Size of the item pictures, in pixels.
@export var item_icon_size: float = 72.0

@export_group("Sound")
## Played each time a gift is sent and Scrooge makes money. Leave empty for no sound.
@export var send_sound: AudioStream = preload("res://Assets/Sounds/caching.mp3")
## Volume of the send sound in decibels. 0 = as recorded, negative = quieter.
@export_range(-40.0, 12.0, 0.5) var send_volume_db: float = 0.0

@onready var day_timer: Label = $DayTimer
@onready var send_button: Button = $MarginContainer/Buttons/SendButton
@onready var burn_button: Button = $MarginContainer/Buttons/BurnButton

## Whether the buttons can be pressed right now.
var buttons_enabled: bool = true
## Seconds the buttons have been pulsing, so each pulse starts from normal size.
var pulse_time: float = 0.0
## Shown in the item bar while the Gun is active. Made in code.
var gun_icon: TextureRect
## Sets off a bomb. Shown while the player has any. Made in code.
var bomb_button: Button
## Plays [member send_sound]. Made in code.
var send_player: AudioStreamPlayer


func _ready() -> void:
	send_button.pressed.connect(send_pressed.emit)
	burn_button.pressed.connect(burn_pressed.emit)

	send_player = AudioStreamPlayer.new()
	add_child(send_player)
	Globals.gift_sent.connect(_on_gift_sent)

	_make_item_bar()
	Globals.items_changed.connect(_refresh_items)
	Globals.day_started.connect(func(_day_number: int) -> void: _refresh_items())  # Gun turns on
	_refresh_items()

## Builds the item bar in the top-right corner.
func _make_item_bar() -> void:
	var bar := HBoxContainer.new()
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_theme_constant_override("separation", 12)
	# Pinned to the top-right corner just under the day timer, growing to the left as items appear.
	bar.anchor_left = 1.0
	bar.anchor_right = 1.0
	bar.offset_left = -24.0
	bar.offset_right = -24.0
	bar.offset_top = day_timer.offset_bottom + 8.0
	bar.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	add_child(bar)

	gun_icon = TextureRect.new()
	gun_icon.texture = gun_icon_texture
	gun_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	gun_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	gun_icon.custom_minimum_size = Vector2.ONE * item_icon_size
	gun_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(gun_icon)

	bomb_button = Button.new()
	bomb_button.icon = bomb_icon_texture
	bomb_button.expand_icon = true
	bomb_button.custom_minimum_size = Vector2(item_icon_size * 1.6, item_icon_size)
	bomb_button.add_theme_font_size_override("font_size", 24)
	bomb_button.tooltip_text = "Blow up every Santa on screen"
	bomb_button.pressed.connect(Globals.use_bomb)
	bar.add_child(bomb_button)

## Shows the Gun while it's active today, and the Bomb button while there are bombs.
func _refresh_items() -> void:
	gun_icon.visible = Globals.gun_active and Globals.day_running
	bomb_button.visible = Globals.bombs > 0
	bomb_button.text = "x%d" % Globals.bombs

func _process(delta: float) -> void:
	var seconds := ceili(Globals.day_time_left)
	@warning_ignore("integer_division")
	day_timer.text = "Day %d   %d:%02d" % [Globals.day, seconds / 60, seconds % 60]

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

func _on_gift_sent(_gift: GiftData) -> void:
	if send_sound:
		send_player.stream = send_sound
		send_player.volume_db = send_volume_db
		send_player.play()  # restarts it if another gift is sent while it's playing

## Turns the action buttons on or off. They pulse while on.
func set_buttons_enabled(enabled: bool) -> void:
	buttons_enabled = enabled
	pulse_time = 0.0
	send_button.disabled = not enabled
	burn_button.disabled = not enabled
