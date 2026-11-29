class_name ProfitGraph
extends Control
## Draws Scrooge's profits as a scrolling line graph that ends in an arrow,
## like a stock chart, over a grid with dollar values on the left.
## A dashed line marks 0, the cutoff for losing.
##
## Profits drain every frame, so instead of recording each change the graph
## records a point every [member sample_interval] seconds and shows the last
## [member time_window] seconds, with now at the right edge. A sent gift
## shows as a jump up, followed by the slide back down.

@export_group("Time")
## How many seconds of history the graph shows. Older values scroll off the left.
@export var time_window: float = 15.0
## How often a point is recorded, in seconds. Smaller = smoother line.
@export var sample_interval: float = 0.2
## The arrow is green if profits are higher than they were this many
## seconds ago, and red if they're lower.
@export var trend_time: float = 1.0

@export_group("Line")
## Thickness of the profit line.
@export var line_width: float = 8.0
## Length of the arrowhead.
@export var arrow_size: float = 24.0
## Colour while profits are rising.
@export var up_color: Color = Color(0.2, 0.8, 0.3)
## Colour while profits are falling.
@export var down_color: Color = Color(0.9, 0.2, 0.2)
## Colour of the dashed line at 0.
@export var zero_line_color: Color = Color(1, 1, 1, 0.8)

@export_group("Grid")
## Dollar difference between horizontal grid lines, e.g. a line every $50.
## Doubles automatically if there would be more than [member max_grid_rows].
@export var grid_value_step: float = 50.0
## The most horizontal grid rows shown before the spacing doubles.
@export var max_grid_rows: int = 6
## Number of vertical grid columns.
@export var grid_columns: int = 6
## Colour of the grid lines.
@export var grid_color: Color = Color(1, 1, 1, 0.25)
## Thickness of the grid lines.
@export var grid_line_width: float = 1.0
## Fill behind the grid. Set alpha to 0 to remove it.
@export var background_color: Color = Color(0, 0, 0, 0.45)

@export_group("Numbers")
## Show dollar values next to the horizontal grid lines.
@export var show_axis_numbers: bool = true
## Show the current profit next to the arrowhead.
@export var show_current_value: bool = true
## Text size of the grid line values.
@export var axis_font_size: int = 12
## Text size of the current profit.
@export var current_value_font_size: int = 16
## Colour of the grid line values.
@export var number_color: Color = Color(1, 1, 1, 0.9)
## Space kept on the left for the grid line values.
@export var axis_width: float = 40.0

@export_group("Title")
## Heading shown across the top of the graph. Leave empty for no title.
@export var title_text: String = "Scrooge's Profits"
## Font for the title. Leave empty for the default font.
@export var title_font: Font = preload("res://Fonts/rockwell-extra-bold-regular-4_ufonts.com.ttf")
## Text size of the title.
@export var title_font_size: int = 20
## Colour of the title.
@export var title_color: Color = Color.WHITE

@export_group("Layout")
## Empty space around the edges so the arrowhead isn't cut off.
@export var padding: float = 16.0

## Recorded profit values, oldest first, one every [member sample_interval].
var history: Array[float] = []
## Time since the newest recorded point. Used to scroll smoothly between points.
var sample_timer: float = 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE  # never block clicks on gifts
	_restart()
	Globals.day_started.connect(func(_day_number: int) -> void: _restart())

## Clears the history and fills the whole window with the current value,
## so a flat line shows. Used at the start of the game and of each day,
## since profits go back to their starting value every morning.
func _restart() -> void:
	history.clear()
	sample_timer = 0.0
	for i in _max_points():
		history.append(Globals.profits)
	queue_redraw()

func _process(delta: float) -> void:
	if not Globals.playing:
		return  # freeze the graph once the game ends
	sample_timer += delta
	while sample_timer >= sample_interval:
		sample_timer -= sample_interval
		history.append(Globals.profits)
	while history.size() > _max_points():
		history.pop_front()
	queue_redraw()

## How many recorded points fit in [member time_window], plus one that is
## partly scrolled off the left edge.
func _max_points() -> int:
	return maxi(2, ceili(time_window / maxf(sample_interval, 0.01)) + 2)

func _draw() -> void:
	var value_range := _get_range()
	var area := _get_area()

	# Drawn back to front: background, title, grid, zero line, profit line, numbers.
	draw_rect(Rect2(Vector2.ZERO, size), background_color)
	_draw_title()
	_draw_grid(area, value_range, _get_grid_step(value_range))

	# Dashed line at 0: above it is safe, below it is losing.
	var zero_y := _value_to_y(0.0, value_range, area)
	draw_dashed_line(Vector2(area.position.x, zero_y), Vector2(area.end.x, zero_y),
			zero_line_color, 3.0, 10.0)

	var points := _get_points(value_range, area)
	var going_up := _is_going_up()
	var color := up_color if going_up else down_color

	# Aim the arrow along the line over roughly its own length, so it points
	# the way the line is heading instead of jittering between tiny steps.
	var tip := points[-1]
	var back_index := points.size() - 2
	while back_index > 0 and tip.distance_to(points[back_index]) < arrow_size:
		back_index -= 1
	var dir := (tip - points[back_index]).normalized()
	if dir == Vector2.ZERO:
		dir = Vector2.RIGHT

	# Stop the line just inside the arrowhead so it ends cleanly in the point.
	points[-1] = tip - dir * arrow_size * 0.5

	draw_polyline(points, color, line_width, true)
	_draw_arrowhead(tip, dir, color)

	if show_current_value:
		_draw_current_value(tip, going_up, color)

## Whether profits are higher now than [member trend_time] seconds ago.
func _is_going_up() -> bool:
	var steps_back := clampi(roundi(trend_time / sample_interval), 1, history.size())
	return Globals.profits >= history[history.size() - steps_back]

## The part of the control the graph is drawn in: inside the padding,
## below the title, and to the right of the grid line values.
func _get_area() -> Rect2:
	var left := padding + (axis_width if show_axis_numbers else 0.0)
	var top := padding + _title_height()
	return Rect2(left, top, size.x - left - padding, size.y - top - padding)

func _get_title_font() -> Font:
	return title_font if title_font else get_theme_default_font()

## Height the title takes up at the top, or 0 if there's no title.
func _title_height() -> float:
	if title_text.is_empty():
		return 0.0
	return _get_title_font().get_height(title_font_size)

## Draws [member title_text] centred across the top, with a dark outline.
func _draw_title() -> void:
	if title_text.is_empty():
		return
	var font := _get_title_font()
	var pos := Vector2(0.0, padding * 0.5 + font.get_ascent(title_font_size))
	draw_string_outline(font, pos, title_text, HORIZONTAL_ALIGNMENT_CENTER, size.x,
			title_font_size, 6, Color.BLACK)
	draw_string(font, pos, title_text, HORIZONTAL_ALIGNMENT_CENTER, size.x,
			title_font_size, title_color)

## Returns the lowest (x) and highest (y) values the graph shows.
## Always covers $0 to twice the starting profits, so profits start in the
## middle with the zero line at the bottom. Grows if profits go outside that.
func _get_range() -> Vector2:
	var step := maxf(grid_value_step, 1.0)
	var lowest := minf(minf(float(history.min()), Globals.profits), 0.0)
	var highest := maxf(maxf(float(history.max()), Globals.profits), Globals.STARTING_PROFITS * 2.0)
	# Round outwards to whole grid steps so the top and bottom land on grid lines.
	lowest = floorf(lowest / step) * step
	highest = ceilf(highest / step) * step
	if highest == lowest:  # avoid dividing by zero
		highest += step
	return Vector2(lowest, highest)

## Spacing between horizontal grid lines. Starts at [member grid_value_step]
## and doubles until there are no more than [member max_grid_rows] rows.
func _get_grid_step(value_range: Vector2) -> float:
	var step := maxf(grid_value_step, 1.0)
	while (value_range.y - value_range.x) / step > max_grid_rows:
		step *= 2.0
	return step

## Draws vertical grid columns, horizontal lines every [param step] dollars,
## and the dollar value of each horizontal line on the left.
func _draw_grid(area: Rect2, value_range: Vector2, step: float) -> void:
	var lines := PackedVector2Array()
	for i in grid_columns + 1:
		var x := area.position.x + area.size.x * i / grid_columns
		lines.append(Vector2(x, area.position.y))
		lines.append(Vector2(x, area.end.y))

	var row_values: Array[float] = []
	var value := ceilf(value_range.x / step) * step
	while value <= value_range.y + 0.01:
		row_values.append(value)
		var y := _value_to_y(value, value_range, area)
		lines.append(Vector2(area.position.x, y))
		lines.append(Vector2(area.end.x, y))
		value += step

	draw_multiline(lines, grid_color, grid_line_width)

	if show_axis_numbers:
		var font := get_theme_default_font()
		for row_value in row_values:
			var y := _value_to_y(row_value, value_range, area)
			draw_string(font, Vector2(padding, y + axis_font_size * 0.35), "$%d" % int(row_value),
					HORIZONTAL_ALIGNMENT_RIGHT, axis_width - 6.0, axis_font_size, number_color)

## Draws the current profit next to the arrowhead: above it when rising and
## below it when falling, so it doesn't sit on top of the line.
func _draw_current_value(tip: Vector2, going_up: bool, color: Color) -> void:
	var font := get_theme_default_font()
	var text := "$%d" % int(Globals.profits)
	var text_size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, current_value_font_size)
	var gap := arrow_size * 0.6

	var pos := Vector2(tip.x - text_size.x / 2.0, 0.0)
	if going_up:
		pos.y = tip.y - gap
	else:
		pos.y = tip.y + gap + text_size.y * 0.75

	# Keep the text inside the graph.
	pos.x = clampf(pos.x, 0.0, size.x - text_size.x)
	pos.y = clampf(pos.y, text_size.y * 0.75, size.y - 2.0)

	draw_string_outline(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1,
			current_value_font_size, 4, Color.BLACK)
	draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1,
			current_value_font_size, color)

## Converts a profit [param value] to a height inside [param area].
func _value_to_y(value: float, value_range: Vector2, area: Rect2) -> float:
	var t := (value - value_range.x) / (value_range.y - value_range.x)  # 0 = bottom, 1 = top
	return area.end.y - t * area.size.y

## Converts the history into positions by age: now (the live profit value)
## at the right edge of [param area], older points further left. The oldest
## segment is cut off at the left edge so the line never pokes out.
func _get_points(value_range: Vector2, area: Rect2) -> PackedVector2Array:
	var px_per_second := area.size.x / time_window
	var points := PackedVector2Array()
	var newest := history.size() - 1
	for i in history.size():
		var age := (newest - i) * sample_interval + sample_timer
		points.append(Vector2(area.end.x - age * px_per_second, _value_to_y(history[i], value_range, area)))
	points.append(Vector2(area.end.x, _value_to_y(Globals.profits, value_range, area)))

	# Drop points fully off the left edge, then cut the first segment at the edge.
	while points.size() > 2 and points[1].x <= area.position.x:
		points.remove_at(0)
	if points[0].x < area.position.x:
		var t := (area.position.x - points[0].x) / (points[1].x - points[0].x)
		points[0] = points[0].lerp(points[1], t)
	return points

## Draws a triangle with its point at [param tip], facing [param dir].
func _draw_arrowhead(tip: Vector2, dir: Vector2, color: Color) -> void:
	var back := tip - dir * arrow_size
	var side := Vector2(-dir.y, dir.x) * arrow_size * 0.6
	draw_colored_polygon(PackedVector2Array([tip, back + side, back - side]), color)
