class_name Santa
extends Area2D
## A thief Santa who runs along the table toward the gift.
##
## [method start] sets where he runs from and to. If he gets there he emits
## [signal reached_gift] (Main hands him the gift to carry) and keeps running
## the same way off the screen, then emits [signal escaped]. He can come from
## either end of the table: [member direction] says which way he's running.
## Clicking him [member hits_to_kill] times kills him, either on the way to
## the gift or while he's running off with it.
## He doesn't change any game values himself. Main decides what happens.

## Emitted once when Santa reaches the gift.
signal reached_gift
## Emitted once when Santa has been clicked enough times (or bombed).
signal killed
## Emitted once when Santa runs off the screen after taking the gift.
signal escaped
## Emitted every time a click lands on Santa, with where on screen it hit.
signal hit_landed(at: Vector2)

const GOLD_SHADER := preload("res://Shaders/gold.gdshader")

## Seconds it takes to run from the start to the gift.
@export var run_time: float = 2.5
## How much faster he runs once he has the gift (2.5 = two and a half times as fast).
@export var flee_speed_scale: float = 2.5
## Clicks needed to kill him.
@export var hits_to_kill: int = 4
## How far back each hit knocks him, in pixels.
@export var knockback: float = 25.0
## A rare golden Santa. Main shows a special effect when one is killed.
## Set it before adding him to the scene.
@export var is_gold: bool = false

enum State { RUNNING, FLEEING, DYING }

@onready var sprite: AnimatedSprite2D = $Sprite

var state: State = State.RUNNING
var speed: float = 0.0
var target_x: float = 0.0
var hits: int = 0
var flash_tween: Tween
## 1 when running right (came from the left), -1 when running left.
var direction: float = 1.0

## Places Santa at [param from_x] and makes him reach [param to_x]
## in [member run_time] seconds.
func start(from_x: float, to_x: float) -> void:
	position.x = from_x
	target_x = to_x
	direction = -1.0 if to_x < from_x else 1.0
	speed = absf(to_x - from_x) / run_time

func _ready() -> void:
	sprite.play("run")
	sprite.flip_h = direction < 0  # the art faces right, so mirror it when running left
	if is_gold:
		var mat := ShaderMaterial.new()
		mat.shader = GOLD_SHADER
		sprite.material = mat

func _process(delta: float) -> void:
	if not Globals.playing or state == State.DYING:
		sprite.pause()  # freeze in place when the game is over
		return
	sprite.play("run")
	position.x += speed * direction * delta

	# "Past the target" in whichever direction he's running.
	if state == State.RUNNING and (position.x - target_x) * direction >= 0.0:
		state = State.FLEEING
		speed *= flee_speed_scale  # makes a run for it with the gift
		reached_gift.emit()
	elif state == State.FLEEING and (position.x > get_viewport_rect().size.x + 200 or position.x < -200):
		escaped.emit()
		queue_free()  # off screen, done

## Takes a hit worth [param damage] hits (more with the Gun): flashes,
## gets knocked back, and dies once he's taken [member hits_to_kill].
## Works while he's running off with the gift too, so the player can get it back.
func hit(damage: int = 1) -> void:
	if state == State.DYING:
		return
	hits += damage
	position.x -= knockback * direction  # pushed back the way he came
	if flash_tween:
		flash_tween.kill()
	sprite.modulate = Color(4, 4, 4)  # values above 1 make him glow white
	flash_tween = create_tween()
	flash_tween.tween_property(sprite, "modulate", Color.WHITE, 0.15)

	if hits >= hits_to_kill:
		_die()

## Kills him straight away (e.g. a Bomb), even if he's running off with the gift.
func kill() -> void:
	if state != State.DYING:
		_die()

func _die() -> void:
	state = State.DYING
	killed.emit()
	if flash_tween:
		flash_tween.kill()
	sprite.pause()
	var tw := create_tween().set_parallel()
	tw.tween_property(self, "modulate:a", 0.0, 0.4)
	tw.tween_property(self, "rotation", deg_to_rad(-80) * direction, 0.4)  # topples over backwards
	tw.chain().tween_callback(queue_free)

func _input_event(_viewport: Viewport, event: InputEvent, _shape_idx: int) -> void:
	if event.is_action_pressed("leftMouseButton"):
		if state != State.DYING:  # he can be hit while running off with the gift too
			hit_landed.emit(event.position)
		hit(Globals.get_click_damage())
		get_viewport().set_input_as_handled()
