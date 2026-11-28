extends CanvasLayer
## Shows how cold the player is: a blue ring around the screen edges that
## grows thicker and stronger as warmth drops, and at very low warmth the
## whole screen gives a short shiver every few seconds.
##
## Both follow [member Globals.warmth], so burning a gift pushes the cold back.
## The ring's look (colour, thickness, corners) is set on the [code]Ring[/code]
## node's shader material.

@export_group("Ring")
## Warmth at which the ring starts to appear. Below this it grows until warmth hits 0.
@export var ring_start_warmth: float = 75.0
## How quickly the ring catches up when warmth changes. Higher = snappier.
@export var ring_speed: float = 3.0

@export_group("Shiver")
## Warmth at which the player starts to shiver. Shivers get stronger and
## come more often as warmth falls toward 0.
@export var shiver_start_warmth: float = 20.0
## Seconds between shivers when warmth is just below [member shiver_start_warmth].
@export var shiver_gap_warm: float = 3.0
## Seconds between shivers at 0 warmth.
@export var shiver_gap_cold: float = 1.0
## How long one shiver lasts, in seconds.
@export var shiver_duration: float = 0.5
## How far the screen moves side to side at the peak of a shiver at 0 warmth, in pixels.
@export var max_shiver: float = 4.0
## How weak the first shivers are compared to the ones at 0 warmth (0.4 = 40%).
@export_range(0.0, 1.0) var min_shiver: float = 0.4
## Up-and-down movement compared to side-to-side (0.3 = 30%).
@export_range(0.0, 1.0) var shiver_vertical: float = 0.3
## How many times per second the screen jerks back and forth during a shiver.
@export var shiver_rate: float = 25.0

@onready var ring: ColorRect = $Ring

var ring_material: ShaderMaterial
## How cold the ring currently looks, easing toward [member target_cold].
var shown_cold: float = 0.0
## How cold the ring should look for the current warmth, 0 to 1.
var target_cold: float = 0.0
## How cold it is for shivering, 0 (not shivering) to 1 (0 warmth).
var shiver_strength: float = 0.0
## Seconds until the next shiver starts.
var next_shiver_in: float = 0.5
## Seconds left in the current shiver. 0 when not shivering.
var shiver_left: float = 0.0
## Seconds until the screen jerks to the other side.
var jerk_timer: float = 0.0
## Which side the screen jerks to next: 1 = right, -1 = left.
var jerk_side: float = 1.0

func _ready() -> void:
	ring_material = ring.material
	Globals.warmth_changed.connect(_on_warmth_changed)
	_on_warmth_changed(Globals.warmth)
	shown_cold = target_cold  # start at the right level instead of easing in
	_apply_ring()

func _process(delta: float) -> void:
	shown_cold = lerpf(shown_cold, target_cold, 1.0 - exp(-ring_speed * delta))
	_apply_ring()
	_update_shiver(delta)

func _exit_tree() -> void:
	# The screen outlives this scene (e.g. on Retry), so never leave it shaken.
	get_viewport().global_canvas_transform = Transform2D.IDENTITY

func _on_warmth_changed(amount: float) -> void:
	target_cold = _coldness(amount, ring_start_warmth)
	shiver_strength = _coldness(amount, shiver_start_warmth)

## 0 when [param amount] is at or above [param start], rising to 1 at 0 warmth.
func _coldness(amount: float, start: float) -> float:
	if start <= 0.0:
		return 0.0
	return clampf(1.0 - amount / start, 0.0, 1.0)

func _apply_ring() -> void:
	ring_material.set_shader_parameter("amount", shown_cold)
	ring_material.set_shader_parameter("aspect", ring.size.x / maxf(ring.size.y, 1.0))

## Waits a few seconds, then shivers briefly, then waits again.
func _update_shiver(delta: float) -> void:
	if not Globals.playing or shiver_strength <= 0.0:
		# Warm enough (or game over): stop, and shiver soon after getting cold again.
		shiver_left = 0.0
		next_shiver_in = 0.5
		_set_shake(Vector2.ZERO)
		return

	if shiver_left <= 0.0:
		next_shiver_in -= delta
		if next_shiver_in <= 0.0:
			shiver_left = shiver_duration  # start a shiver
			jerk_timer = 0.0
		return

	shiver_left -= delta
	if shiver_left <= 0.0:
		# Shiver over: settle and wait for the next one. Colder = shorter wait.
		_set_shake(Vector2.ZERO)
		next_shiver_in = lerpf(shiver_gap_warm, shiver_gap_cold, shiver_strength) * randf_range(0.75, 1.25)
		return

	jerk_timer -= delta
	if jerk_timer <= 0.0:
		jerk_timer = 1.0 / shiver_rate
		jerk_side = -jerk_side
		# Builds up and dies down over the shiver instead of starting and stopping hard.
		var progress := 1.0 - shiver_left / shiver_duration
		var envelope := sin(progress * PI)
		var distance := max_shiver * lerpf(min_shiver, 1.0, shiver_strength) * envelope
		var direction := Vector2(jerk_side * randf_range(0.6, 1.0), randf_range(-1.0, 1.0) * shiver_vertical)
		_set_shake(direction * distance)

## Moves everything on screen by [param amount] pixels, through the viewport's
## global canvas transform, which every CanvasLayer is drawn through.
func _set_shake(amount: Vector2) -> void:
	get_viewport().global_canvas_transform = Transform2D(0.0, amount)
