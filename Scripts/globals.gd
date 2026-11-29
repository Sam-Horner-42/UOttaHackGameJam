extends Node
## Global game state, loaded as an Autoload named [code]Globals[/code].
##
## Holds values shared between scenes (Scrooge's profits and the
## player's warmth), what each action does to them, and helpers for
## looking up gifts.

## Emitted when [member profits] changes.
signal profits_changed(amount: float)
## Emitted when [member warmth] changes.
signal warmth_changed(amount: float)
## Emitted once when [member warmth] reaches 0.
signal froze
## Emitted when the player throws [param gift] into the fire.
signal gift_burned(gift: GiftData)
## Emitted when [member profits] drops to 0 or below.
signal bankrupt

## What Scrooge's profits start at.
const STARTING_PROFITS := 100.0
## How much profit Scrooge loses per second while the player hasn't decided.
## Keeps the player moving: sending gifts is the only way to push it back up.
const PROFIT_DECAY_RATE := 6.0
## How much warmth is lost per second.
const COLD_RATE := 2.0
## The highest warmth can go.
const MAX_WARMTH := 100.0
## Warmth lost by sending a gift.
const SEND_WARMTH_COST := 10.0
## The folder where gift data files (.tres) are saved.
const GIFTS_FOLDER := "res://Gifts/"


## Scrooge's profits. The game ends if they reach 0.
var profits: float = STARTING_PROFITS:
	set(value):
		profits = value
		profits_changed.emit(profits)
		if profits <= 0:
			bankrupt.emit()

## How warm the player is. At 0 they freeze.
var warmth: float = MAX_WARMTH:
	set(value):
		warmth = clampf(value, 0.0, MAX_WARMTH)
		warmth_changed.emit(warmth)
		# Checking playing makes sure froze only fires once: the game over
		# handler sets playing to false. (Setting it here would make that
		# handler think the game had already ended and skip the game over screen.)
		if warmth == 0.0 and playing:
			froze.emit()

## Set to [code]false[/code] in menus or after the game ends, so warmth and
## profits stop draining.
var playing: bool = true

func _process(delta: float) -> void:
	if not playing:
		return
	if warmth > 0.0:
		warmth -= COLD_RATE * delta
	if profits > 0.0:
		profits -= PROFIT_DECAY_RATE * delta

## Sends [param gift] along: Scrooge earns its value, the player loses warmth.
func send_gift(gift: GiftData) -> void:
	profits += gift.value
	warmth -= SEND_WARMTH_COST

## Burns [param gift]: Scrooge loses its value, the player gains its warmth.
func burn_gift(gift: GiftData) -> void:
	profits -= gift.value
	warmth += gift.warmth
	gift_burned.emit(gift)

## Santa got away with [param gift]: Scrooge loses its value and the
## player loses its warmth.
func santa_steal(gift: GiftData) -> void:
	profits -= gift.value
	warmth -= gift.warmth

## Returns the [GiftData] saved as [code]res://Gifts/<gift_name>.tres[/code],
## or [code]null[/code] if there is no gift with that name.
func get_gift(gift_name: String) -> GiftData:
	var path := GIFTS_FOLDER + gift_name + ".tres"
	if not ResourceLoader.exists(path):
		push_warning("No gift named '%s' at %s" % [gift_name, path])
		return null
	return load(path)

## Returns every [GiftData] saved in [constant GIFTS_FOLDER].
## Adding a new gift only requires saving a new .tres file there.
func get_all_gifts() -> Array[GiftData]:
	var gifts: Array[GiftData] = []
	for file in ResourceLoader.list_directory(GIFTS_FOLDER):
		if file.ends_with(".tres"):
			var data = load(GIFTS_FOLDER + file)
			if data is GiftData:
				gifts.append(data)
	return gifts

## Puts every value back to how it was at the start of a game.
## Called before restarting.
func reset() -> void:
	profits = STARTING_PROFITS
	warmth = MAX_WARMTH
	playing = true
