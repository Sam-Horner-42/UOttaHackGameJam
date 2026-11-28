extends Node2D
## The post office. Runs the core loop: a gift arrives wrapped, the player
## unwraps it, then chooses to send, steal or burn it, and the next one arrives.

const GIFT_SCENE := preload("res://Scenes/gift.tscn")

@onready var ui: CanvasLayer = $UI

## Every gift type that can arrive, loaded from the Gifts folder.
var gift_types: Array[GiftData] = []
## The gift currently on the counter.
var current_gift: Gift

func _ready() -> void:
	gift_types = Globals.get_all_gifts()
	ui.send_pressed.connect(_on_send)
	ui.steal_pressed.connect(_on_steal)
	ui.burn_pressed.connect(_on_burn)
	Globals.froze.connect(_on_froze)
	next_gift()

## Puts a random new gift in the middle of the screen, still wrapped.
func next_gift() -> void:
	if gift_types.is_empty():
		push_error("No gifts found in %s" % Globals.GIFTS_FOLDER)
		return
	current_gift = GIFT_SCENE.instantiate()
	current_gift.gift = gift_types.pick_random()
	var screen := get_viewport().get_visible_rect().size
	current_gift.position = Vector2(screen.x / 2, screen.y / 1.5)
	current_gift.unwrapped.connect(_on_gift_unwrapped)
	add_child(current_gift)
	ui.set_buttons_enabled(false)  # can't act on a gift until it's opened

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
	Globals.playing = false
	ui.set_buttons_enabled(false)
	print("You froze!")  # placeholder for a game-over screen
