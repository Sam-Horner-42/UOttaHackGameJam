@tool  # also runs in the editor, so you can see and place the fire
class_name FireMeter
extends TextureProgressBar
## An animated campfire that works as the warmth meter.
##
## The lit part of the fire shows how much warmth is left, filling from
## the bottom. The drained part above it stays faded. The fire flickers
## gently while idle and flares up once each time a gift is burned.
##
## A warm glow behind the fire grows and shrinks with warmth and flares
## when a gift is burned. The warmth number sits under the fire. When
## warmth drops below [member low_warmth], the fire and number pulse as a warning.
##
## Both the faded and the lit fire use the same [AtlasTexture]. Moving its
## [member AtlasTexture.region] to the next cell of the sprite sheet
## animates both at once.

## Size of the glow texture made in code, in pixels. [member glow_size] scales it.
const GLOW_TEXTURE_SIZE := 128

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

@export_group("Sound")
## Played each time a gift is burned. Leave empty for no sound.
@export var burn_sound: AudioStream = preload("res://Assets/Sounds/fire_sound.mp3")
## Volume of the burn sound in decibels. 0 = as recorded, negative = quieter.
@export_range(-40.0, 12.0, 0.5) var burn_volume_db: float = 0.0

@export_group("Glow")
## Colour of the warm glow behind the fire. Alpha sets how bright it is at full warmth.
@export var glow_color := Color(1.0, 0.55, 0.15, 0.7)
## Width of the glow at full warmth, in pixels.
@export var glow_size: float = 420.0
## How big and bright the glow still is when warmth is almost gone (0.25 = 25%).
@export_range(0.0, 1.0) var glow_min: float = 0.25
## Where the glow is centred, as a fraction of one frame. [code](0.5, 0.75)[/code]
## is the middle, low down where the logs are.
@export var glow_center := Vector2(0.5, 0.75)
## How much the glow flickers. 0 = steady.
@export_range(0.0, 0.5) var glow_flicker: float = 0.08
## How much bigger the glow gets for a moment when a gift is burned (0.6 = 60%).
@export var burn_glow_boost: float = 0.6

@export_group("Low Warmth Warning")
## Below this warmth, the fire and the number start pulsing as a warning.
## The pulse gets stronger as warmth falls toward 0.
@export var low_warmth: float = 25.0
## How many times per second the warning pulses.
@export var warning_speed: float = 2.5
## How dark the fire gets at the bottom of a warning pulse (1 = no change).
@export_range(0.0, 1.0) var warning_dim: float = 0.4
## Colour the warmth number turns when warmth is low.
@export var warning_color := Color(1.0, 0.25, 0.2)

@export_group("Number")
## Whether the warmth value is shown under the fire.
@export var show_number: bool = true
## Font for the number. Leave empty for the default font.
@export var number_font: Font
## Size of the number.
@export var number_font_size: int = 36
## Colour of the number when warmth is fine.
@export var number_color := Color.WHITE
## Colour of the number's outline.
@export var number_outline_color := Color(0, 0, 0, 0.8)
## Thickness of the number's outline. 0 = no outline.
@export var number_outline_size: int = 8
## Moves the number away from its spot centred just under the fire.
@export var number_offset := Vector2.ZERO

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
var glow_tween: Tween
## The glow behind the fire. Made in code and drawn behind it.
var glow: Sprite2D
## The warmth number under the fire. Made in code.
var number_label: Label
## Extra glow size from a recent burn. Tweens back to 0.
var glow_boost: float = 0.0
## Seconds since the game started, used for flicker and pulses.
var time: float = 0.0
## Plays [member burn_sound]. Made in code.
var burn_player: AudioStreamPlayer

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
	_make_glow()
	_make_number()

	if Engine.is_editor_hint():
		value = max_value  # show a full fire while you place it
		_update_extras(0.0)
		return  # everything below is gameplay only

	base_scale = scale
	pivot_offset = Vector2(frame_size.x / 2, frame_size.y)  # pop from the bottom middle

	burn_player = AudioStreamPlayer.new()
	add_child(burn_player, false, INTERNAL_MODE_BACK)

	Globals.warmth_changed.connect(_on_warmth_changed)
	Globals.gift_burned.connect(_on_gift_burned)
	value = Globals.warmth
	_update_tint(Globals.warmth)
	_update_number_text(Globals.warmth)

func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		_update_extras(0.0)  # so Inspector changes to the glow and number show right away
		return  # don't animate inside the editor
	time += delta
	frame_progress += delta * (flare_fps if flaring else idle_fps)
	while frame_progress >= 1.0:
		frame_progress -= 1.0
		_advance_frame()
	_update_extras(_danger())

## Makes the glow: a soft round gradient, added on top of what's behind it
## so it lights up the background. It draws behind the fire itself.
func _make_glow() -> void:
	var gradient := Gradient.new()
	gradient.set_color(0, Color.WHITE)
	gradient.set_color(1, Color(1, 1, 1, 0))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.width = GLOW_TEXTURE_SIZE
	texture.height = GLOW_TEXTURE_SIZE

	var additive := CanvasItemMaterial.new()
	additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

	glow = Sprite2D.new()
	glow.texture = texture
	glow.material = additive
	glow.show_behind_parent = true
	# Internal children don't show in the Scene dock and aren't saved with the scene.
	add_child(glow, false, INTERNAL_MODE_FRONT)

## Makes the label that shows the warmth number under the fire.
func _make_number() -> void:
	number_label = Label.new()
	number_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	number_label.mouse_filter = MOUSE_FILTER_IGNORE
	number_label.text = str(int(Globals.MAX_WARMTH))
	add_child(number_label, false, INTERNAL_MODE_BACK)

## How deep into the warning zone warmth is: 0 at [member low_warmth] or
## above, up to 1 at 0 warmth.
func _danger() -> float:
	if low_warmth <= 0.0 or Globals.warmth >= low_warmth:
		return 0.0
	return 1.0 - Globals.warmth / low_warmth

## Updates the glow, the warning pulse and the number's look.
## [param danger] is from [method _danger].
func _update_extras(danger: float) -> void:
	if glow == null or number_label == null:
		return  # can happen for a moment after the script is edited in the editor
	# 0 at the bottom of a warning pulse, 1 at the top.
	var pulse := 0.5 + 0.5 * sin(time * warning_speed * TAU)
	var warning := danger * (1.0 - pulse)

	# Fire: darkens on each warning pulse. self_modulate leaves the glow and number alone.
	var dim := lerpf(1.0, warning_dim, warning)
	self_modulate = Color(dim, dim, dim)

	# Glow: follows the shown fire level, so it grows smoothly after a burn.
	var level := clampf(value / Globals.MAX_WARMTH, 0.0, 1.0)
	var strength := lerpf(glow_min, 1.0, level)
	var flicker := 1.0 + glow_flicker * (0.6 * sin(time * 11.0) + 0.4 * sin(time * 17.3))
	glow.position = frame_size * glow_center
	glow.scale = Vector2.ONE * (glow_size / GLOW_TEXTURE_SIZE) * strength * flicker * (1.0 + glow_boost)
	var glow_alpha := glow_color.a * strength * lerpf(1.0, 0.5, warning)
	glow.modulate = Color(glow_color, clampf(glow_alpha, 0.0, 1.0))

	# Number: sits centred just under the fire and turns to the warning colour when low.
	number_label.visible = show_number
	number_label.size = Vector2(frame_size.x, 0)  # height grows to fit the text
	number_label.position = Vector2(0, frame_size.y) + number_offset
	if number_font:
		number_label.add_theme_font_override("font", number_font)
	else:
		number_label.remove_theme_font_override("font")
	number_label.add_theme_font_size_override("font_size", number_font_size)
	number_label.add_theme_constant_override("outline_size", number_outline_size)
	number_label.add_theme_color_override("font_outline_color", number_outline_color)
	var color := number_color
	if danger > 0.0:
		color = warning_color.lerp(number_color, pulse * 0.5)
	number_label.add_theme_color_override("font_color", color)

func _update_number_text(amount: float) -> void:
	number_label.text = str(int(amount))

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
	_update_number_text(amount)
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
	if burn_sound:
		burn_player.stream = burn_sound
		burn_player.volume_db = burn_volume_db
		burn_player.play()  # restarts it if a burn comes while it's still playing

	flaring = true
	frame = flare_frames.x
	frame_progress = 0.0
	_show_frame(frame)

	if pop_tween:
		pop_tween.kill()
	pop_tween = create_tween()
	pop_tween.tween_property(self, "scale", base_scale * pop_scale, 0.08)
	pop_tween.tween_property(self, "scale", base_scale, 0.2)

	# Glow flares up, then settles back over a moment.
	if glow_tween:
		glow_tween.kill()
	glow_boost = burn_glow_boost
	glow_tween = create_tween()
	glow_tween.tween_property(self, "glow_boost", 0.0, 0.8) \
		.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
