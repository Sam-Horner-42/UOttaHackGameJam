extends Node
## Global game state, loaded as an Autoload named [code]Globals[/code].
##
## Holds values shared between scenes (the player's money, Scrooge's
## profits and the player's warmth), what each action does to them,
## and helpers for looking up gifts.

## Emitted when [member money] changes.
signal money_changed(amount: int)
## Emitted when [member profits] changes.
signal profits_changed(amount: int)
## Emitted when [member warmth] changes.
signal warmth_changed(amount: float)
## Emitted once when [member warmth] reaches 0.
signal froze
## Emitted when the player throws [param gift] into the fire.
signal gift_burned(gift: GiftData)
## Emitted when [member profits] drops to 0 or below.
signal bankrupt

## What Scrooge's profits start at.
const STARTING_PROFITS := 100
## How much warmth is lost per second.
const COLD_RATE := 2.0
## The highest warmth can go.
const MAX_WARMTH := 100.0
## Warmth lost by sending a gift.
const SEND_WARMTH_COST := 10.0
## Warmth lost by stealing a gift.
const STEAL_WARMTH_COST := 10.0
## The folder where gift data files (.tres) are saved.
const GIFTS_FOLDER := "res://Gifts/"

## The player's own money, earned by stealing gifts.
var money: int = 0:
	set(value):
		money = value
		money_changed.emit(money)


## Scrooge's profits. The game ends if they reach 0.
var profits: int = STARTING_PROFITS:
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
		# Checking playing makes sure froze only fires once.
		if warmth == 0.0 and playing:
			playing = false
			froze.emit()

## Set to [code]false[/code] in menus or after freezing so warmth stops draining.
var playing: bool = true

func _process(delta: float) -> void:
	if playing and warmth > 0.0:
		warmth -= COLD_RATE * delta

## Sends [param gift] along: Scrooge earns its value, the player loses warmth.
func send_gift(gift: GiftData) -> void:
	profits += gift.value
	warmth -= SEND_WARMTH_COST

## Steals [param gift]: the player gets its value, Scrooge loses it,
## and the player loses warmth.
func steal_gift(gift: GiftData) -> void:
	money += gift.value
	profits -= gift.value
	warmth -= STEAL_WARMTH_COST

## Burns [param gift]: Scrooge loses its value, the player gains its warmth.
func burn_gift(gift: GiftData) -> void:
	profits -= gift.value
	warmth += gift.warmth
	gift_burned.emit(gift)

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
	money = 0
	profits = STARTING_PROFITS
	warmth = MAX_WARMTH
	playing = true