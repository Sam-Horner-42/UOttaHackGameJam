extends Node2D
## The post office. Runs the core loop: a gift arrives wrapped, the player
## unwraps it, then chooses to send, steal or burn it, and the next one arrives.

const GIFT_SCENE := preload("res://Scenes/gift.tscn")

@onready var ui: CanvasLayer = $UI
@onready var game_over: CanvasLayer = $GameOver

## Every gift type that can arrive, loaded from the Gifts folder.
var gift_types: Array[GiftData] = []
## The gift currently on the counter.
var current_gift: Gift
## Random number generator used for weighted gift picks.
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	gift_types = Globals.get_all_gifts()
	ui.send_pressed.connect(_on_send)
	ui.steal_pressed.connect(_on_steal)
	ui.burn_pressed.connect(_on_burn)
	Globals.froze.connect(_on_froze)
	Globals.bankrupt.connect(_on_bankrupt)
	next_gift()

## Puts a random new gift in the middle of the screen, still wrapped.
func next_gift() -> void:
	if gift_types.is_empty():
		push_error("No gifts found in %s" % Globals.GIFTS_FOLDER)
		return
	current_gift = GIFT_SCENE.instantiate()
	current_gift.gift = gift_types.pick_random()
	var screen := get_viewport().get_visible_rect().size
	current_gift.position = Vector2(screen.x / 2.25, screen.y / 1.7)
	current_gift.unwrapped.connect(_on_gift_unwrapped)
	add_child(current_gift)
	ui.set_buttons_enabled(false)  # can't act on a gift until it's opened

## Picks a random gift type. Gifts with a higher spawn_weight come up more often.
func _pick_gift_type() -> GiftData:
	var weights := PackedFloat32Array()
	for data in gift_types:
		weights.append(data.spawn_weight)
	return gift_types[rng.rand_weighted(weights)]

func _on_gift_unwrapped() -> void:
	if Globals.playing:
		ui.set_buttons_enabled(true)

func _on_send() -> void:
	Globals.send_gift(current_gift.gift)
	_finish_gift()

func _on_steal() -> void:
	Globals.steal_gift(current_gift.gift)
	_finish_gift()

func _on_burn() -> void:
	Globals.burn_gift(current_gift.gift)
	_finish_gift()

## Removes the current gift and brings in the next one.
func _finish_gift() -> void:
	current_gift.queue_free()
	current_gift = null
	next_gift()

func _on_froze() -> void:
	_end_game("You ran out of warmth!")

func _on_bankrupt() -> void:
	_end_game("Scrooge's profits hit $0!")

## Stops the game and shows the game over screen.
## Only runs once, even if warmth and profits both run out together.
func _end_game(reason: String) -> void:
	if not Globals.playing:
		return
	Globals.playing = false
	ui.set_buttons_enabled(false)
	game_over.show_game_over(reason)
