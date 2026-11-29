extends Node2D
## The post office. Runs the core loop: a gift arrives wrapped, the player
## unwraps it, then chooses to send or burn it, and the next one arrives.

const GIFT_SCENE := preload("res://Scenes/gift.tscn")
const SANTA_SCENE := preload("res://Scenes/santa.tscn")

## Shortest and longest wait before the next Santa shows up, in seconds.
const SANTA_DELAY_MIN := 5.0
const SANTA_DELAY_MAX := 9.0
## Where Santa starts running, as a fraction of the screen width (left edge of the table).
const SANTA_START_X := 0.17
## How far left of the gift's centre Santa stops to grab it, in pixels.
const SANTA_GRAB_OFFSET := 90.0
## Chance that a Santa is a golden one (0.15 = 15%).
const GOLD_SANTA_CHANCE := 0.15

## Green screen videos. One plays full screen when a golden Santa dies.
const GOLD_KILL_VIDEOS: Array[VideoStream] = [
	preload("res://Assets/Videos/mlg_overlay_1.ogv"),
	preload("res://Assets/Videos/mlg_overlay_2.ogv"),
]
## Green screen hitmarker, played where each click lands on a Santa.
const HITMARKER_VIDEO := preload("res://Assets/Videos/hitmarker.ogv")
## How big the hitmarker video is drawn. The video is 640x360 with the
## mark in the middle, so this is 3/4 size.
const HITMARKER_SIZE := Vector2(480, 270)

@onready var ui: CanvasLayer = $UI
@onready var game_over: CanvasLayer = $GameOver

## Every gift type that can arrive, loaded from the Gifts folder.
var gift_types: Array[GiftData] = []
## The gift currently on the counter.
var current_gift: Gift
## Random number generator used for weighted gift picks.
var rng := RandomNumberGenerator.new()
## Counts down to the next Santa.
var santa_timer := Timer.new()
## Layer for hitmarkers and the gold Santa videos: above everything,
## including the crosshair (layer 20), which would otherwise hide the hitmarker.
var effects_layer := CanvasLayer.new()

func _ready() -> void:
	gift_types = Globals.get_all_gifts()
	ui.send_pressed.connect(_on_send)
	ui.burn_pressed.connect(_on_burn)
	Globals.froze.connect(_on_froze)
	Globals.bankrupt.connect(_on_bankrupt)
	# When Santa stands in front of the gift, a click should only hit
	# the top one (Santa), not unwrap the gift behind him too.
	get_viewport().physics_object_picking_sort = true
	get_viewport().physics_object_picking_first_only = true
	next_gift()

	effects_layer.layer = 25
	add_child(effects_layer)

	santa_timer.one_shot = true
	santa_timer.timeout.connect(_spawn_santa)
	add_child(santa_timer)
	_queue_next_santa()

## Starts the countdown to the next Santa.
func _queue_next_santa() -> void:
	santa_timer.start(randf_range(SANTA_DELAY_MIN, SANTA_DELAY_MAX))

## Sends a Santa running along the table toward the gift.
func _spawn_santa() -> void:
	if not Globals.playing:
		return
	var santa: Santa = SANTA_SCENE.instantiate()
	var screen := get_viewport().get_visible_rect().size
	var gift_pos := _gift_position()
	santa.position.y = gift_pos.y
	santa.start(screen.x * SANTA_START_X, gift_pos.x - SANTA_GRAB_OFFSET)
	santa.is_gold = randf() < GOLD_SANTA_CHANCE
	santa.reached_gift.connect(_on_santa_reached_gift)
	santa.killed.connect(_queue_next_santa)
	santa.hit_landed.connect(_show_hitmarker)
	if santa.is_gold:
		santa.killed.connect(_play_gold_kill_video)
	add_child(santa)

## Plays the hitmarker video centred on [param at].
func _show_hitmarker(at: Vector2) -> void:
	var video := GreenScreenVideo.create(HITMARKER_VIDEO)
	video.size = HITMARKER_SIZE
	video.position = at - HITMARKER_SIZE / 2
	effects_layer.add_child(video)

## Covers the screen with one of the gold Santa videos.
func _play_gold_kill_video() -> void:
	var video := GreenScreenVideo.create(GOLD_KILL_VIDEOS.pick_random())
	video.size = get_viewport().get_visible_rect().size
	effects_layer.add_child(video)

## Santa got there first: he takes whatever gift is on the table.
func _on_santa_reached_gift() -> void:
	if current_gift:
		Globals.santa_steal(current_gift.gift)
		_finish_gift()
	_queue_next_santa()

## Where gifts sit on the table.
func _gift_position() -> Vector2:
	var screen := get_viewport().get_visible_rect().size
	return Vector2(screen.x / 2.25, screen.y / 1.7)

## Puts a random new gift in the middle of the screen, still wrapped.
func next_gift() -> void:
	if gift_types.is_empty():
		push_error("No gifts found in %s" % Globals.GIFTS_FOLDER)
		return
	current_gift = GIFT_SCENE.instantiate()
	current_gift.gift = gift_types.pick_random()
	current_gift.position = _gift_position()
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
