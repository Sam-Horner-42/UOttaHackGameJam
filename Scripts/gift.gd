class_name Gift
extends StaticBody2D
## A gift on the counter. It starts wrapped, and clicking it unwraps it.
##
## This scene is the same for every gift. Everything that makes one gift
## different from another (picture, value, warmth) comes from the
## [GiftData] in [member gift].

## Emitted when the player clicks the gift and it opens.
signal unwrapped

## The data for this gift. Set it before the node is added to the scene.
@export var gift: GiftData
## Regular wrapping papers. Each normal gift gets one of these at random.
@export var wrapped_textures: Array[Texture2D] = []
## Wrapping paper used only for gifts marked [member GiftData.is_rare].
@export var rare_wrapped_texture: Texture2D
## How much bigger the gift gets while hovered.
@export var hover_scale: float = 1.2
## How much bigger the wrapped gift gets at the top of a pulse (0.08 = 8%).
## The pulse hints that the gift should be clicked. It stops once it's opened.
@export var pulse_amount: float = 0.08
## How many times per second the wrapped gift pulses.
@export var pulse_speed: float = 1.5

@export_group("Info Panel")
## Font for the worth and warmth text. Leave empty for the default font.
@export var info_font: Font
## Size of the worth and warmth text.
@export var info_font_size: int = 22
## Colour of the "Worth" line.
@export var worth_color := Color(0.45, 1.0, 0.45)
## Colour of the "Warmth" line.
@export var warmth_color := Color(1.0, 0.65, 0.25)
## Fill behind the text.
@export var info_background := Color(0, 0, 0, 0.7)
## Gap between the top of the gift and the bottom of the panel, in pixels.
@export var info_gap: float = 12.0

@onready var sprite: Sprite2D = $Sprite
@onready var collision: CollisionShape2D = $CollisionShape2D

## [code]true[/code] once the player has opened the gift.
var is_unwrapped: bool = false
var base_scale: Vector2
var tween: Tween
## Whether the mouse is over the gift. The pulse pauses while it is.
var hovered: bool = false
## Seconds the gift has been pulsing, so the pulse starts from normal size.
var pulse_time: float = 0.0
## The panel showing what the gift is worth and its warmth. Made on unwrap.
var info_panel: PanelContainer

func _ready() -> void:
	base_scale = sprite.scale
	if gift == null:
		push_warning("%s has no GiftData assigned." % name)
		return
	_show(_pick_wrapping())

func _process(delta: float) -> void:
	# Pulse while wrapped, unless hovered or a hover grow/shrink is playing.
	if is_unwrapped or hovered or not Globals.playing or (tween and tween.is_running()):
		pulse_time = 0.0
		return
	pulse_time += delta
	var wave := 0.5 - 0.5 * cos(pulse_time * pulse_speed * TAU)  # 0 to 1, starting at 0
	sprite.scale = base_scale * (1.0 + pulse_amount * wave)

## Rare gifts get the rare paper; everything else gets a random regular one.
func _pick_wrapping() -> Texture2D:
	if gift.is_rare and rare_wrapped_texture:
		return rare_wrapped_texture
	if not wrapped_textures.is_empty():
		return wrapped_textures.pick_random()
	return gift.texture  # no paper set up yet: show what's inside

## Opens the gift, shows what's inside, and emits [signal unwrapped].
func unwrap() -> void:
	if is_unwrapped:
		return
	is_unwrapped = true
	_show(gift.texture)
	scale_to(base_scale)
	_show_info()
	unwrapped.emit()

## Pops up a panel above the gift saying what it's worth and how much
## warmth it gives, so the player can decide whether to send or burn it.
func _show_info() -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = info_background
	style.set_corner_radius_all(10)
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 6
	style.content_margin_bottom = 6

	info_panel = PanelContainer.new()
	info_panel.add_theme_stylebox_override("panel", style)
	info_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE  # never block clicks or hover

	var lines := VBoxContainer.new()
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lines.add_theme_constant_override("separation", 0)
	lines.add_child(_make_info_line("Worth: $%d" % gift.value, worth_color))
	lines.add_child(_make_info_line("Warmth: +%d" % int(gift.warmth), warmth_color))
	info_panel.add_child(lines)

	add_child(info_panel)
	info_panel.resized.connect(_place_info)  # re-centre if the text changes size
	info_panel.reset_size()
	_place_info()

	# Pop in: grow from small and fade in.
	info_panel.scale = Vector2.ONE * 0.5
	info_panel.modulate.a = 0.0
	var pop := create_tween().set_parallel()
	pop.tween_property(info_panel, "scale", Vector2.ONE, 0.25) \
		.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	pop.tween_property(info_panel, "modulate:a", 1.0, 0.15)

## Makes one centred, outlined line of text for the info panel.
func _make_info_line(text: String, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if info_font:
		label.add_theme_font_override("font", info_font)
	label.add_theme_font_size_override("font_size", info_font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 4)
	return label

## Centres the info panel just above the top of the gift's picture.
func _place_info() -> void:
	var gift_top := sprite.position.y
	if sprite.texture:
		gift_top -= sprite.texture.get_size().y * base_scale.y / 2.0
	info_panel.position = Vector2(-info_panel.size.x / 2.0, gift_top - info_gap - info_panel.size.y)
	info_panel.pivot_offset = Vector2(info_panel.size.x / 2.0, info_panel.size.y)  # pop from the bottom middle

## Shows [param texture] on the sprite and resizes the click area to match.
func _show(texture: Texture2D) -> void:
	if texture == null:
		push_warning("%s is missing a texture." % name)
		return
	sprite.texture = texture
	var shape := RectangleShape2D.new()
	shape.size = texture.get_size() * base_scale
	collision.shape = shape
	collision.position = sprite.position

## Smoothly scales the sprite to [param target].
func scale_to(target: Vector2) -> void:
	if tween:
		tween.kill()
	tween = create_tween()
	tween.tween_property(sprite, "scale", target, 0.1)

func _on_mouse_entered() -> void:
	hovered = true
	if not is_unwrapped:  # only looks clickable while it can still be opened
		scale_to(base_scale * hover_scale)

func _on_mouse_exited() -> void:
	hovered = false
	scale_to(base_scale)

func _on_input_event(_viewport: Node, event: InputEvent, _shape_idx: int) -> void:
	if gift and event.is_action_pressed("leftMouseButton"):
		unwrap()