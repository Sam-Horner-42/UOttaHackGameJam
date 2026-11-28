extends Node2D
## The post office. Spawns gifts for the player to handle.

const GIFT_SCENE := preload("res://Scenes/gift.tscn")

## Creates a gift from [param data] at [param pos] and adds it to the scene.
## Returns the new gift node.
func spawn_gift(data: GiftData, pos: Vector2) -> Node2D:
	var g = GIFT_SCENE.instantiate()
	g.gift = data
	g.position = pos
	add_child(g)
	return g

func _ready() -> void:
	spawn_gift(Globals.get_gift("coal"), Vector2(300, 300))
	spawn_gift(Globals.get_gift("toy_train"), Vector2(600, 300))
	spawn_gift(Globals.get_gift("fire_wood"), Vector2(900, 300))
