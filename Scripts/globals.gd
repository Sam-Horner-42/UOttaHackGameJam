extends Node
## Global game state, loaded as an Autoload named [code]Globals[/code].
##
## Holds values shared between scenes, such as money and warmth,
## and helpers for looking up gifts by name.
##
## Example:
## [codeblock]
## Globals.money += 10
## var coal := Globals.get_gift("coal")
## [/codeblock]

## Emitted when [member money] changes.
signal money_changed(amount: int)
## Emitted when [member warmth] changes.
signal warmth_changed(amount: float)
## Emitted once when [member warmth] reaches 0.
signal froze

## How much warmth is lost per second.
const COLD_RATE := 2.0
## The highest warmth can go.
const MAX_WARMTH := 100.0
## The folder where gift data files (.tres) are saved.
const GIFTS_FOLDER := "res://Gifts/"

## Scrooge's profits.
var money: int = 0:
	set(value):
		money = value
		money_changed.emit(money)

## How warm the player is. At 0 they freeze.
var warmth: float = MAX_WARMTH:
	set(value):
		warmth = clampf(value, 0.0, MAX_WARMTH)
		warmth_changed.emit(warmth)
		if warmth == 0.0:
			froze.emit()

## Set to [code]false[/code] in menus or after freezing so warmth stops draining.
var playing: bool = true

func _process(delta: float) -> void:
	if playing and warmth > 0.0:
		warmth -= COLD_RATE * delta

## Returns the [GiftData] saved as [code]res://Gifts/<gift_name>.tres[/code],
## or [code]null[/code] if there is no gift with that name.
func get_gift(gift_name: String) -> GiftData:
	var path := GIFTS_FOLDER + gift_name + ".tres"
	if not ResourceLoader.exists(path):
		push_warning("No gift named '%s' at %s" % [gift_name, path])
		return null
	return load(path)

## Sends [param gift] along and earns its value.
func send_gift(gift: GiftData) -> void:
	money += gift.value

## Burns [param gift] for warmth. Its value is lost.
func burn_gift(gift: GiftData) -> void:
	warmth += gift.warmth