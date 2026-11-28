class_name ProfitGraph
extends Control
## Draws Scrooge's profits as a line graph that ends in an arrow,
## like a stock chart, over a grid with dollar values on the left.
## A dashed line marks 0, the cutoff for losing.
## Redraws whenever Globals.profits_changed fires.

@export_group("Line")
## How many past values are shown. Older values scroll off the left.
@export var max_points: int = 10
## Thickness of the profit line.
@export var line_width: float = 8.0
## Length of the arrowhead.
@export var arrow_size: float = 24.0
## Colour when the last change went up.
@export var up_color: Color = Color(0.2, 0.8, 0.3)
## Colour when the last change went down.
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

@export_group("Layout")
## Empty space around the edges so the arrowhead isn't cut off.
@export var padding: float = 16.0

## Past profit values, oldest first. Only actual changes are recorded.
var history: Array[int] = []

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE  # never block clicks on gifts
	# Start with two equal points so a flat arrow shows before anything happens.
	history = [Globals.profits, Globals.profits]
	Globals.profits_changed.connect(_on_profits_changed)

func _on_profits_changed(amount: int) -> void:
	if amount == history[-1]:
		return  # e.g. coal worth $0: nothing changed, so don't add a flat step
	history.append(amount)
	if history.size() > max_points:
		history.pop_front()
	queue_redraw()

func _draw() -> void:
	var value_range := _get_range()
	var area := _get_area()

	# Drawn back to front: background, grid, zero line, profit line, numbers.
	draw_rect(Rect2(Vector2.ZERO, size), background_color)
	_draw_grid(area, value_range, _get_grid_step(value_range))

	# Dashed line at 0: above it is safe, below it is losing.
	var zero_y := _value_to_y(0.0, value_range, area)
	draw_dashed_line(Vector2(area.position.x, zero_y), Vector2(area.end.x, zero_y),
			zero_line_color, 3.0, 10.0)

	var points := _get_points(value_range, area)
	var going_up := history[-1] >= history[-2]
	var color := up_color if going_up else down_color

	# Stop the line just inside the arrowhead so it ends cleanly in the point.
	var tip := points[-1]
	var dir := (tip - points[-2]).normalized()
	var pull_back := minf(arrow_size * 0.5, tip.distance_to(points[-2]))
	points[-1] = tip - dir * pull_back

	draw_polyline(points, color, line_width, true)
	_draw_arrowhead(tip, dir, color)

	if show_current_value:
		_draw_current_value(tip, going_up, color)

## The part of the control the graph is drawn in, inside the padding
## and to the right of the grid line values.
func _get_area() -> Rect2:
	var left := padding + (axis_width if show_axis_numbers else 0.0)
	return Rect2(left, padding, size.x - left - padding, size.y - padding * 2.0)

## Returns the lowest (x) and highest (y) values the graph shows.
## Always covers $0 to twice the starting profits, so profits start in the
## middle with the zero line at the bottom. Grows if profits go outside that.
func _get_range() -> Vector2:
	var step := maxf(grid_value_step, 1.0)
	var lowest := minf(float(history.min()), 0.0)
	var highest := maxf(float(history.max()), Globals.STARTING_PROFITS * 2.0)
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
	var text := "$%d" % history[-1]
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

## Converts the profit history into positions spread across the full
## width of [param area], oldest on the left and newest on the right.
func _get_points(value_range: Vector2, area: Rect2) -> PackedVector2Array:
	var step := area.size.x / (history.size() - 1)
	var points := PackedVector2Array()
	for i in history.size():
		points.append(Vector2(area.position.x + i * step, _value_to_y(history[i], value_range, area)))
	return points

## Draws a triangle with its point at [param tip], facing [param dir].
func _draw_arrowhead(tip: Vector2, dir: Vector2, color: Color) -> void:
	var back := tip - dir * arrow_size
	var side := Vector2(-dir.y, dir.x) * arrow_size * 0.6
	draw_colored_polygon(PackedVector2Array([tip, back + side, back - side]), color)