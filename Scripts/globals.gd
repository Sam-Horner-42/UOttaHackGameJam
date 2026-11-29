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
## Emitted when the player sends [param gift] along and Scrooge earns its value.
signal gift_sent(gift: GiftData)
## Emitted when [member profits] drops to 0 or below.
signal bankrupt
## Emitted when the day's time runs out. [param daily_profit] is how much
## profits went up (or down, if negative) since the day started.
signal day_ended(day_number: int, daily_profit: float)
## Emitted when a new day starts, after the shop.
signal day_started(day_number: int)
## Emitted when the player's items change (bought, used, or worn off).
signal items_changed
## Emitted when the player sets off a bomb. Main kills every Santa.
signal bomb_used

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
## How long one day lasts, in seconds. The shop opens at the end of each day.
const DAY_LENGTH := 20.0
## What the Gun costs in the shop, taken from Scrooge's profits.
const GUN_PRICE := 50.0
## What one Bomb costs in the shop, taken from Scrooge's profits.
const BOMB_PRICE := 30.0
## How many hits each click on Santa counts as while the Gun is active.
const GUN_DAMAGE := 2
## Money Scrooge gets when the player kills a golden Santa.
const GOLD_SANTA_REWARD := 50.0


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

## Which day it is, starting at 1.
var day: int = 1
## Seconds left in the current day.
var day_time_left: float = DAY_LENGTH
## [code]false[/code] between the end of a day and the start of the next.
var day_running: bool = true
## Profits when the current day started, for working out the daily profit.
var day_start_profits: float = STARTING_PROFITS
## Money Scrooge made today from sent gifts.
var day_earned: float = 0.0
## Money Scrooge lost today: the constant drain, burned gifts and Santa thefts.
## (Shop purchases don't count.)
var day_lost: float = 0.0
## Whether the Gun is active. Bought in the shop, it lasts for the next day.
var gun_active: bool = false
## How many bombs the player has. Bought in the shop, kept until used.
var bombs: int = 0

func _process(delta: float) -> void:
	if not playing:
		return
	if warmth > 0.0:
		warmth -= COLD_RATE * delta
	if profits > 0.0:
		profits -= PROFIT_DECAY_RATE * delta
		day_lost += PROFIT_DECAY_RATE * delta
	if day_running:
		day_time_left -= delta
		if day_time_left <= 0.0:
			_end_day()

## Ends the day: the Gun wears off and [signal day_ended] tells Main to open the shop.
func _end_day() -> void:
	day_running = false
	day_time_left = 0.0
	gun_active = false
	items_changed.emit()
	day_ended.emit(day, profits - day_start_profits)

## Starts the next day. Called when the player leaves the shop.
## Profits and warmth go back to their starting values, so a low fire or
## low profits at the end of one day can't kill the player as the next begins.
## (Profits left over after the shop are not carried over.)
func start_next_day() -> void:
	day += 1
	day_time_left = DAY_LENGTH
	profits = STARTING_PROFITS
	warmth = MAX_WARMTH
	day_start_profits = profits
	day_earned = 0.0
	day_lost = 0.0
	day_running = true
	day_started.emit(day)

## Whether Scrooge can pay [param price] and still have some profit left.
func can_afford(price: float) -> bool:
	return profits - price > 0.0

## Buys the Gun for the next day. Returns [code]false[/code] if it's already
## bought or Scrooge can't afford it.
func buy_gun() -> bool:
	if gun_active or not can_afford(GUN_PRICE):
		return false
	profits -= GUN_PRICE
	gun_active = true
	items_changed.emit()
	return true

## Buys one Bomb. Returns [code]false[/code] if Scrooge can't afford it.
func buy_bomb() -> bool:
	if not can_afford(BOMB_PRICE):
		return false
	profits -= BOMB_PRICE
	bombs += 1
	items_changed.emit()
	return true

## Sets off a bomb if the player has one. Returns [code]false[/code] if not.
func use_bomb() -> bool:
	if bombs <= 0 or not playing:
		return false
	bombs -= 1
	items_changed.emit()
	bomb_used.emit()
	return true

## How many hits one click on Santa counts as right now.
func get_click_damage() -> int:
	return GUN_DAMAGE if gun_active else 1

## Sends [param gift] along: Scrooge earns its value, the player loses warmth.
func send_gift(gift: GiftData) -> void:
	profits += gift.value
	day_earned += gift.value
	warmth -= SEND_WARMTH_COST
	gift_sent.emit(gift)

## Burns [param gift]: Scrooge loses its value, the player gains its warmth.
func burn_gift(gift: GiftData) -> void:
	profits -= gift.value
	day_lost += gift.value
	warmth += gift.warmth
	gift_burned.emit(gift)

## Santa got away with [param gift]: Scrooge loses its value and the
## player loses its warmth.
func santa_steal(gift: GiftData) -> void:
	profits -= gift.value
	day_lost += gift.value
	warmth -= gift.warmth

## A golden Santa was killed: Scrooge gets [constant GOLD_SANTA_REWARD].
## Counts toward what was earned today.
func gold_santa_killed() -> void:
	profits += GOLD_SANTA_REWARD
	day_earned += GOLD_SANTA_REWARD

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
	day = 1
	day_time_left = DAY_LENGTH
	day_running = true
	day_start_profits = STARTING_PROFITS
	day_earned = 0.0
	day_lost = 0.0
	gun_active = false
	bombs = 0
	get_tree().paused = false  # in case the game ended while paused
