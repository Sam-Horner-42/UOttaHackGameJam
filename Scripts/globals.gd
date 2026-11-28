extends Node
## Global game state, loaded as an Autoload named [code]Game[/code].
##
## Holds values that need to be shared between scenes and that should
## persist when the scene changes, such as the player's coal count.
## Access it from any script with [code]Game.coal[/code].
##
## Example:
## [codeblock]
## Game.coal += 1
## Game.coal_changed.connect(_on_coal_changed)
## [/codeblock]

## Emitted whenever [member coal] is changed. [param amount] is the new value.
## Connect to this to update UI instead of checking the value every frame.
signal coal_changed(amount: int) # 
signal profit_changed(amount: int) # How much the profit changed by sending gift or burning
signal date_changed(amount: int) # The day has passed

## The amount of coal the player currently has.
## Setting this emits [signal coal_changed].
var coal: int = 0:
	set(value):
		coal = value
		coal_changed.emit(coal)

## The amount of money the player currently has.
var profit: int = 0