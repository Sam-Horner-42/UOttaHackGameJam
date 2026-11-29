extends CanvasLayer
## The end-of-day shop. Shows what Scrooge earned and lost today and lets
## the player buy items to fight Santa with on the next day. Items are paid
## for out of Scrooge's profits, so buying brings bankruptcy closer.
##
## Main opens it with [method open] and pauses the game. It keeps working
## while paused because its Process Mode is set to Always.

@onready var title: Label = %Title
@onready var earned_label: Label = %Earned
@onready var lost_label: Label = %Lost
@onready var profits_label: Label = %Profits
@onready var gun_info: Label = %GunInfo
@onready var gun_buy: Button = %GunBuy
@onready var bomb_info: Label = %BombInfo
@onready var bomb_buy: Button = %BombBuy
@onready var next_day_button: Button = %NextDayButton

func _ready() -> void:
	hide()
	gun_buy.pressed.connect(_on_gun_buy_pressed)
	bomb_buy.pressed.connect(_on_bomb_buy_pressed)
	next_day_button.pressed.connect(_on_next_day_pressed)
	Globals.profits_changed.connect(_on_profits_changed)
	Globals.items_changed.connect(_refresh)

## Shows the shop for the end of [param day_number], with what Scrooge
## earned from sent gifts and lost to the drain, burns and Santa today.
func open(day_number: int, _daily_profit: float) -> void:
	title.text = "End of Day %d" % day_number
	earned_label.text = "Earned today: +$%d" % int(Globals.day_earned)
	lost_label.text = "Lost today: -$%d  (running costs, burned gifts, Santa)" % int(Globals.day_lost)
	next_day_button.text = "Start Day %d" % (day_number + 1)
	_refresh()
	show()

## Updates the prices, what the player owns, and which buttons can be pressed.
func _refresh() -> void:
	profits_label.text = "Scrooge's profits: $%d (items are paid from this)" % int(Globals.profits)

	gun_info.text = "Each click on Santa counts as %d hits for the whole next day." % Globals.GUN_DAMAGE
	if Globals.gun_active:
		gun_buy.text = "Ready for tomorrow"
		gun_buy.disabled = true
	else:
		gun_buy.text = "Buy $%d" % int(Globals.GUN_PRICE)
		gun_buy.disabled = not Globals.can_afford(Globals.GUN_PRICE)

	bomb_info.text = "Blows up every Santa on screen. One use.\nYou have: %d" % Globals.bombs
	bomb_buy.text = "Buy $%d" % int(Globals.BOMB_PRICE)
	bomb_buy.disabled = not Globals.can_afford(Globals.BOMB_PRICE)

func _on_profits_changed(_amount: float) -> void:
	if visible:
		_refresh()

func _on_gun_buy_pressed() -> void:
	Globals.buy_gun()

func _on_bomb_buy_pressed() -> void:
	Globals.buy_bomb()

func _on_next_day_pressed() -> void:
	hide()
	Globals.start_next_day()
