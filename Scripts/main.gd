extends Node2D
## The post office. Runs the core loop: a gift arrives wrapped, the player
## unwraps it, then chooses to send or burn it, and the next one arrives.
## At the end of each day it pauses the game and opens the shop.

const GIFT_SCENE := preload("res://Scenes/gift.tscn")
const SANTA_SCENE := preload("res://Scenes/santa.tscn")

## Shortest and longest wait before the next Santa shows up on day 1, in seconds.
const SANTA_DELAY_MIN := 2.5
const SANTA_DELAY_MAX := 4.5
## How much faster Santas come each day. 0.3 = each day the wait is divided
## by 30% more (day 2 waits ÷1.3, day 3 ÷1.6, day 4 ÷1.9...).
const SANTA_RAMP_PER_DAY := 0.3
## The wait between Santas never gets shorter than this, in seconds.
const SANTA_DELAY_FLOOR := 1.0
## Where Santa starts running, as a fraction of the screen width (left edge of the table).
const SANTA_START_X := 0.17
## Where Santa starts when he comes from the right edge of the table.
const SANTA_START_X_RIGHT := 0.69
## Chance that a Santa comes from the right end of the table instead of the left.
const SANTA_RIGHT_CHANCE := 0.5
## How far from the gift's centre Santa stops to grab it, in pixels.
const SANTA_GRAB_OFFSET := 90.0
## Where a stolen gift sits relative to the Santa carrying it, in pixels,
## for a Santa running right. It's mirrored for one running left.
const CARRY_OFFSET := Vector2(45, 0)
## How big a stolen gift looks while Santa carries it (0.45 = 45% size).
const CARRY_SCALE := 0.45
## The gift that always comes first on a fresh run, because it's an easy pick.
const FIRST_GIFT := "coal"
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
## Green screen explosion that fills the screen when a bomb goes off.
const BOMB_EXPLOSION_VIDEO := preload("res://Assets/Videos/bomb_explosion.ogv")

@onready var ui: CanvasLayer = $UI
@onready var game_over: CanvasLayer = $GameOver
@onready var shop: CanvasLayer = $Shop

## Every gift type that can arrive, loaded from the Gifts folder.
var gift_types: Array[GiftData] = []
## The gift currently on the counter.
var current_gift: Gift
## Random number generator used for weighted gift picks.
var rng := RandomNumberGenerator.new()
## Counts down to the next Santa.
var santa_timer := Timer.new()
## How many gifts have arrived this run. The first one is always [constant FIRST_GIFT].
var gifts_dealt: int = 0
## The Santa running off with [member current_gift], or [code]null[/code]
## if the gift is on the table.
var thief: Santa
## Layer for hitmarkers and the gold Santa videos: above everything,
## including the crosshair (layer 20), which would otherwise hide the hitmarker.
var effects_layer := CanvasLayer.new()

func _ready() -> void:
	gift_types = Globals.get_all_gifts()
	ui.send_pressed.connect(_on_send)
	ui.burn_pressed.connect(_on_burn)
	Globals.froze.connect(_on_froze)
	Globals.bankrupt.connect(_on_bankrupt)
	Globals.day_ended.connect(_on_day_ended)
	Globals.day_started.connect(_on_day_started)
	Globals.bomb_used.connect(_on_bomb_used)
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

## Starts the countdown to the next Santa. The later the day, the shorter the wait.
func _queue_next_santa() -> void:
	var speedup: float = 1.0 + SANTA_RAMP_PER_DAY * (Globals.day - 1)
	var delay: float = randf_range(SANTA_DELAY_MIN, SANTA_DELAY_MAX) / speedup
	santa_timer.start(maxf(delay, SANTA_DELAY_FLOOR))

## Sends a Santa running along the table toward the gift.
func _spawn_santa() -> void:
	if not Globals.playing:
		return
	var santa: Santa = SANTA_SCENE.instantiate()
	var screen := get_viewport().get_visible_rect().size
	var gift_pos := _gift_position()
	santa.position.y = gift_pos.y
	if randf() < SANTA_RIGHT_CHANCE:
		santa.start(screen.x * SANTA_START_X_RIGHT, gift_pos.x + SANTA_GRAB_OFFSET)
	else:
		santa.start(screen.x * SANTA_START_X, gift_pos.x - SANTA_GRAB_OFFSET)
	santa.is_gold = randf() < GOLD_SANTA_CHANCE
	santa.reached_gift.connect(_on_santa_reached_gift.bind(santa))
	santa.killed.connect(_on_santa_killed.bind(santa))
	santa.escaped.connect(_on_santa_escaped.bind(santa))
	santa.hit_landed.connect(_show_hitmarker)
	if santa.is_gold:
		santa.killed.connect(_play_gold_kill_video)
		santa.killed.connect(Globals.gold_santa_killed)  # worth money
	add_child(santa)

## Plays the hitmarker video centred on [param at].
func _show_hitmarker(at: Vector2) -> void:
	var video := GreenScreenVideo.create(HITMARKER_VIDEO)
	video.size = HITMARKER_SIZE
	video.position = at - HITMARKER_SIZE / 2
	effects_layer.add_child(video)

## Covers the screen with one of the gold Santa videos.
func _play_gold_kill_video() -> void:
	_play_full_screen_video(GOLD_KILL_VIDEOS.pick_random())

## Plays a green screen [param stream] over the whole screen.
func _play_full_screen_video(stream: VideoStream) -> void:
	var video := GreenScreenVideo.create(stream)
	video.size = get_viewport().get_visible_rect().size
	effects_layer.add_child(video)

## Santa got there first: he grabs the gift and runs off with it.
## The player can still kill him to get it back.
func _on_santa_reached_gift(santa: Santa) -> void:
	if current_gift == null or thief:
		return
	thief = santa
	ui.set_buttons_enabled(false)
	current_gift.input_pickable = false  # clicks should hit Santa, not open the gift
	current_gift.reparent(santa)
	current_gift.position = CARRY_OFFSET * Vector2(santa.direction, 1.0)  # in front of him
	current_gift.scale = Vector2.ONE * CARRY_SCALE

## Santa died. If he had the gift, it goes back on the table.
func _on_santa_killed(santa: Santa) -> void:
	if santa == thief:
		thief = null
		# Deferred: moving a physics body during a click callback isn't allowed.
		_return_gift.call_deferred()
	_queue_next_santa()

## Santa got away with the gift: Scrooge and the player lose it, and the
## next gift arrives.
func _on_santa_escaped(santa: Santa) -> void:
	if santa != thief:
		_queue_next_santa()
		return
	thief = null
	Globals.santa_steal(current_gift.gift)
	current_gift.queue_free()  # it's Santa's child, but free it now to be sure
	current_gift = null
	next_gift()
	_queue_next_santa()

## Puts the stolen gift back on the table, just as it was.
func _return_gift() -> void:
	if current_gift == null:
		return
	current_gift.reparent(self)
	current_gift.position = _gift_position()
	current_gift.scale = Vector2.ONE
	current_gift.rotation = 0.0
	current_gift.modulate.a = 1.0  # undo any fade from Santa's death
	current_gift.input_pickable = true
	current_gift.hovered = false  # the mouse may have left while it was carried
	if current_gift.is_unwrapped and Globals.playing:
		ui.set_buttons_enabled(true)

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
	# Coal first only on a fresh run, not at the start of every day
	# (the scene reloads each day, so gifts_dealt starts at 0 again).
	var fresh_run: bool = gifts_dealt == 0 and Globals.day == 1
	current_gift.gift = _first_gift() if fresh_run else _pick_gift_type()
	gifts_dealt += 1
	current_gift.position = _gift_position()
	current_gift.unwrapped.connect(_on_gift_unwrapped)
	add_child(current_gift)
	ui.set_buttons_enabled(false)  # can't act on a gift until it's opened

## The gift for the very start of a run: [constant FIRST_GIFT], or a random
## one if that gift file is missing.
func _first_gift() -> GiftData:
	var first := Globals.get_gift(FIRST_GIFT)
	return first if first else _pick_gift_type()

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

## The day is over: freeze everything and open the shop.
func _on_day_ended(day_number: int, daily_profit: float) -> void:
	get_tree().paused = true
	shop.open(day_number, daily_profit)

## The player left the shop: start the new day on a clean screen by
## reloading the whole scene, the same way Retry does. Every Santa, gift,
## video and effect is cleared. Globals is an Autoload, so it survives the
## reload: the day number and the items bought in the shop carry over, and
## [method Globals.start_next_day] has already reset profits and warmth.
func _on_day_started(_day_number: int) -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()

## A bomb went off: every Santa on screen dies, and a stolen gift comes back.
func _on_bomb_used() -> void:
	for child in get_children():
		if child is Santa:
			child.kill()
	_play_full_screen_video(BOMB_EXPLOSION_VIDEO)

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
