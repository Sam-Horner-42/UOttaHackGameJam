class_name Santa
extends Area2D
## A thief Santa who runs along the table toward the gift.
##
## [method start] sets where he runs from and to. If he gets there he emits
## [signal reached_gift] and keeps running off the right side of the screen.
## Clicking him [member hits_to_kill] times kills him first.
## He doesn't change any game values himself. Main decides what happens.

## Emitted once when Santa reaches the gift.
signal reached_gift
## Emitted once when Santa has been clicked enough times.
signal killed
## Emitted every time a click lands on Santa, with where on screen it hit.
signal hit_landed(at: Vector2)

const GOLD_SHADER := preload("res://Shaders/gold.gdshader")

## Seconds it takes to run from the start to the gift.
@export var run_time: float = 4.0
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

## Places Santa at [param from_x] and makes him reach [param to_x]
## in [member run_time] seconds.
func start(from_x: float, to_x: float) -> void:
	position.x = from_x
	target_x = to_x
	speed = absf(to_x - from_x) / run_time

func _ready() -> void:
	sprite.play("run")
	if is_gold:
		var mat := ShaderMaterial.new()
		mat.shader = GOLD_SHADER
		sprite.material = mat

func _process(delta: float) -> void:
	if not Globals.playing or state == State.DYING:
		sprite.pause()  # freeze in place when the game is over
		return
	sprite.play("run")
	position.x += speed * delta

	if state == State.RUNNING and position.x >= target_x:
		state = State.FLEEING
		reached_gift.emit()
	elif state == State.FLEEING and position.x > get_viewport_rect().size.x + 200:
		queue_free()  # off screen, done

## Takes one hit: flashes, gets knocked back, and dies on the last hit.
func hit() -> void:
	if state != State.RUNNING:
		return  # can't hurt him once he has the gift or is already dying
	hits += 1
	position.x -= knockback
	if flash_tween:
		flash_tween.kill()
	sprite.modulate = Color(4, 4, 4)  # values above 1 make him glow white
	flash_tween = create_tween()
	flash_tween.tween_property(sprite, "modulate", Color.WHITE, 0.15)

	if hits >= hits_to_kill:
		_die()

func _die() -> void:
	state = State.DYING
	killed.emit()
	if flash_tween:
		flash_tween.kill()
	sprite.pause()
	var tw := create_tween().set_parallel()
	tw.tween_property(self, "modulate:a", 0.0, 0.4)
	tw.tween_property(self, "rotation", deg_to_rad(-80), 0.4)  # topples over
	tw.chain().tween_callback(queue_free)

func _input_event(_viewport: Viewport, event: InputEvent, _shape_idx: int) -> void:
	if event.is_action_pressed("leftMouseButton"):
		if state == State.RUNNING:
			hit_landed.emit(event.position)
		hit()
		get_viewport().set_input_as_handled()
