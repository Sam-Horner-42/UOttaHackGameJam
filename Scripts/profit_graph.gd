class_name ProfitGraph
extends Control
## Draws Scrooge's profits as a line graph that ends in an arrow,
## like a stock chart, over a grid. A dashed line marks 0, the cutoff
## for losing. Redraws whenever Globals.profits_changed fires.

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
## Number of vertical grid columns.
@export var grid_columns: int = 6
## Number of horizontal grid rows.
@export var grid_rows: int = 6
## Colour of the grid lines.
@export var grid_color: Color = Color(1, 1, 1, 0.25)
## Thickness of the grid lines.
@export var grid_line_width: float = 1.0
## Fill behind the grid. Set alpha to 0 to remove it.
@export var background_color: Color = Color(0, 0, 0, 0.45)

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
	var area := _get_area()
	var value_range := _get_range()

	# Drawn back to front: background, grid, zero line, then the profit line.
	draw_rect(Rect2(Vector2.ZERO, size), background_color)
	_draw_grid(area)

	# Dashed line at 0: above it is safe, below it is losing.
	var zero_y := _value_to_y(0.0, value_range, area)
	draw_dashed_line(Vector2(area.position.x, zero_y), Vector2(area.end.x, zero_y),
			zero_line_color, 3.0, 10.0)

	var points := _get_points(value_range, area)
	var color := up_color if history[-1] >= history[-2] else down_color

	# Stop the line just inside the arrowhead so it ends cleanly in the point.
	var tip := points[-1]
	var dir := (tip - points[-2]).normalized()
	var pull_back := minf(arrow_size * 0.5, tip.distance_to(points[-2]))
	points[-1] = tip - dir * pull_back

	draw_polyline(points, color, line_width, true)
	_draw_arrowhead(tip, dir, color)

## Draws evenly spaced grid lines across [param area].
func _draw_grid(area: Rect2) -> void:
	var lines := PackedVector2Array()
	for i in grid_columns + 1:
		var x := area.position.x + area.size.x * i / grid_columns
		lines.append(Vector2(x, area.position.y))
		lines.append(Vector2(x, area.end.y))
	for i in grid_rows + 1:
		var y := area.position.y + area.size.y * i / grid_rows
		lines.append(Vector2(area.position.x, y))
		lines.append(Vector2(area.end.x, y))
	draw_multiline(lines, grid_color, grid_line_width)

## The part of the control the graph is drawn in, inside the padding.
func _get_area() -> Rect2:
	return Rect2(Vector2(padding, padding), size - Vector2(padding, padding) * 2.0)

## Returns the lowest (x) and highest (y) values to fit in the graph.
## 0 is always included, so the zero line is always visible.
func _get_range() -> Vector2:
	var lowest := minf(float(history.min()), 0.0)
	var highest := maxf(float(history.max()), 0.0)
	if highest == lowest:  # avoid dividing by zero
		highest += 1.0
	return Vector2(lowest, highest)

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