@tool  # also runs in the editor, so you can see and place the fire
class_name FireMeter
extends TextureProgressBar
## An animated campfire that works as the warmth meter.
##
## The lit part of the fire shows how much warmth is left, filling from
## the bottom. The drained part above it stays faded. The fire flickers
## gently while idle and flares up once each time a gift is burned.
##
## Both the faded and the lit fire use the same [AtlasTexture]. Moving its
## [member AtlasTexture.region] to the next cell of the sprite sheet
## animates both at once.

## The campfire sprite sheet.
@export var sprite_sheet: Texture2D = preload("res://Assets/campfire_spritesheet.png")
## How many frames across the sheet.
@export var columns: int = 5
## How many frames down the sheet.
@export var rows: int = 4

@export_group("Animation")
## First and last frame of the calm flicker. It plays forward, then back.
@export var idle_frames := Vector2i(0, 4)
## First and last frame of the flare-up, played once per burn.
@export var flare_frames := Vector2i(5, 19)
## Frames per second while idle.
@export var idle_fps: float = 8.0
## Frames per second during the flare-up.
@export var flare_fps: float = 16.0
## How long the lit part takes to fill back up after a burn, in seconds.
@export var fill_time: float = 0.4

@export_group("Look")
## Color of the drained part: a dark, see-through "smoke" version of the fire.
@export var drained_tint := Color(0.2, 0.2, 0.25, 0.45)
## Tint of the lit part when warmth is almost gone.
@export var cold_tint := Color(0.5, 0.6, 1.0)
## How high the flame tip reaches in each frame (1.0 = very top). Full warmth
## fills exactly to here, so the line moves on the flame, not in the empty space above it.
@export_range(0.1, 1.0) var flame_top: float = 0.85
## How much bigger the fire pops when something is burned.
@export var pop_scale: float = 1.15

var atlas := AtlasTexture.new()
var frame_size: Vector2
var frame: int = 0
## +1 or -1: which way the idle flicker is playing.
var idle_direction: int = 1
## Time saved up toward the next frame, measured in frames.
var frame_progress: float = 0.0
var flaring: bool = false
var base_scale: Vector2
var fill_tween: Tween
var pop_tween: Tween

func _ready() -> void:
	frame_size = sprite_sheet.get_size() / Vector2(columns, rows)
	atlas.atlas = sprite_sheet
	texture_under = atlas      # the faded "drained" fire
	texture_progress = atlas   # the lit "warm" fire
	fill_mode = FILL_BOTTOM_TO_TOP
	min_value = 0.0
	# A bit above MAX_WARMTH, so 100 warmth reaches the flame tip, not the top of the frame.
	max_value = Globals.MAX_WARMTH / flame_top
	step = 0.0                 # smooth fill instead of whole-number jumps
	tint_under = drained_tint
	_show_frame(idle_frames.x)

	if Engine.is_editor_hint():
		value = max_value  # show a full fire while you place it
		return  # everything below is gameplay only

	base_scale = scale
	pivot_offset = Vector2(frame_size.x / 2, frame_size.y)  # pop from the bottom middle

	Globals.warmth_changed.connect(_on_warmth_changed)
	Globals.gift_burned.connect(_on_gift_burned)
	value = Globals.warmth
	_update_tint(Globals.warmth)

func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return  # don't animate inside the editor
	frame_progress += delta * (flare_fps if flaring else idle_fps)
	while frame_progress >= 1.0:
		frame_progress -= 1.0
		_advance_frame()

## Moves to the next frame of whichever animation is playing.
func _advance_frame() -> void:
	if flaring:
		if frame < flare_frames.y:
			frame += 1
		else:
			# Flare finished: the sheet loops seamlessly from its last frame back to 0.
			flaring = false
			frame = idle_frames.x
			idle_direction = 1
	else:
		# Ping-pong through the idle frames so the loop has no visible jump.
		if frame + idle_direction > idle_frames.y or frame + idle_direction < idle_frames.x:
			idle_direction = -idle_direction
		frame += idle_direction
	_show_frame(frame)

## Points the atlas at cell [param index] of the sprite sheet.
func _show_frame(index: int) -> void:
	var col := index % columns
	@warning_ignore("integer_division")  # we want whole rows on purpose
	var row := index / columns
	atlas.region = Rect2(Vector2(col, row) * frame_size, frame_size)
	queue_redraw()

func _on_warmth_changed(amount: float) -> void:
	_update_tint(amount)
	if amount > value + 0.5:
		# Warmth went up: fill the fire smoothly instead of snapping.
		if fill_tween:
			fill_tween.kill()
		fill_tween = create_tween()
		fill_tween.tween_property(self, "value", amount, fill_time) \
			.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	elif not (fill_tween and fill_tween.is_running()):
		# Normal draining: follow warmth directly.
		value = amount

## The fire is orange already, so the tint shades it from orange (warm)
## toward a cold grey-blue as warmth runs out.
func _update_tint(amount: float) -> void:
	var t := amount / Globals.MAX_WARMTH
	tint_progress = cold_tint.lerp(Color.WHITE, t)

func _on_gift_burned(_gift: GiftData) -> void:
	flaring = true
	frame = flare_frames.x
	frame_progress = 0.0
	_show_frame(frame)

	if pop_tween:
		pop_tween.kill()
	pop_tween = create_tween()
	pop_tween.tween_property(self, "scale", base_scale * pop_scale, 0.08)
	pop_tween.tween_property(self, "scale", base_scale, 0.2)
