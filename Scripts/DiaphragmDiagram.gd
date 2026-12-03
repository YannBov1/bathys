class_name BathysDiaphragmDiagram
extends BathysEquipmentDiagram

const STROKE_MM := 24.0
var settings := [0.75, 0.375, 0.4]

func grip_count() -> int: return 3
func setting(index: int) -> float: return settings[index]

func set_setting(index: int, value: float) -> void:
	settings[index] = value
	queue_redraw()

func travel(index: int) -> PackedVector2Array:
	if index == 2:
		return PackedVector2Array([Vector2(size.x * 0.56, 211), Vector2(size.x - 30, 211)])
	var x: float = size.x * (0.24 if index == 0 else 0.71)
	return PackedVector2Array([Vector2(x, 86), Vector2(x, 43)])

func pressure(index: int) -> float: return lerpf(90, 130, settings[index])
func stiffness() -> float: return lerpf(1.2, 3.2, settings[2])

func pressure_force() -> float:
	# 1000 mm² diaphragm. A difference of 1 kPa produces 1 N.
	return pressure(0) - pressure(1)

func displacement() -> float:
	return clampf(pressure_force() / stiffness(), -STROKE_MM, STROKE_MM)

func draw_spring(x: float, end: float, y: float, height: float) -> void:
	var spring := PackedVector2Array([Vector2(x, y)])
	for i: int in range(1, 20):
		spring.append(Vector2(lerpf(x, end, i / 20.0), y + height * (-1 if i % 2 else 1)))
	spring.append(Vector2(end, y))
	draw_polyline(spring, AMBER, 2, true)

func draw_pressure_controls() -> void:
	for i: int in 2:
		var track: PackedVector2Array = travel(i)
		var at: Vector2 = handle(i)
		var tint: Color = AQUA if i == 0 else Color("91b9fa")
		centered(Vector2(at.x + 15, 22), "Left pressure" if i == 0 else "Right pressure", tint)
		draw_line(track[0], track[1], STEEL, 3, true)
		draw_line(track[0], at, tint, 3, true)
		words(at + Vector2(23, 4), number("%.0f kPa", pressure(i)), tint)
		draw_line(track[0], Vector2(at.x, 105), tint.darkened(0.52), 1, true)

func draw_forces() -> void:
	var graph: Rect2 = plot()
	var load: float = pressure_force()
	var range_n: float = 80.0
	var start: Vector2 = plot_point(graph, 0, 0.5 - stiffness() * STROKE_MM / (2 * range_n))
	var end: Vector2 = plot_point(graph, 1, 0.5 + stiffness() * STROKE_MM / (2 * range_n))
	var y: float = 0.5 + load / (2 * range_n)
	draw_line(start, end, AMBER, 2, true)
	draw_line(plot_point(graph, 0, y), plot_point(graph, 1, y), AQUA, 2, true)
	var position: float = 0.5 + displacement() / (2 * STROKE_MM)
	var mark: Vector2 = plot_point(graph, position, 0.5 + stiffness() * displacement() / (2 * range_n))
	draw_line(Vector2(mark.x, graph.position.y), Vector2(mark.x, graph.end.y), MUTED, 1, true)
	draw_circle(mark, 4.5, INK, true, -1, true)
	centered(Vector2(size.x * 0.27, 266), "Pressure force", AQUA)
	centered(Vector2(size.x * 0.73, 266), "Spring force needed", AMBER)
	centered(Vector2(size.x / 2, 391), "Diaphragm travel", MUTED)

func _draw() -> void:
	draw_panel()
	if size.x < 220: return
	draw_pressure_controls()
	var left: float = 22
	var right: float = size.x - left
	var center: float = size.x / 2
	var travel_px: float = minf(71, size.x * 0.2)
	var divider: float = center + displacement() / STROKE_MM * travel_px
	var chamber := Rect2(left, 105, right - left, 61)
	draw_rect(chamber, FRAME)
	draw_rect(Rect2(left, 105, divider - left, 61), Color("0e3544").lerp(Color("206572"), settings[0]))
	draw_rect(Rect2(divider, 105, right - divider, 61), Color("122f49").lerp(Color("2b5074"), settings[1]))
	draw_rect(chamber, STEEL, false, 2)
	draw_line(Vector2(center, 104), Vector2(center, 113), MUTED, 1)
	draw_line(Vector2(center, 158), Vector2(center, 166), MUTED, 1)
	draw_spring(divider + 6, right - 4, 148, 4 + settings[2] * 5)
	draw_polyline(PackedVector2Array([
		Vector2(center, 105), Vector2(divider, 115), Vector2(divider, 156), Vector2(center, 166),
	]), INK, 4, true)
	var force_px: float = pressure_force() * minf(1.25, size.x / 350.0)
	if absf(force_px) >= 4:
		arrow(Vector2(divider - force_px, 129), Vector2(divider, 129), AQUA, 2)
	var spring_track: PackedVector2Array = travel(2)
	draw_line(spring_track[0], spring_track[1], STEEL, 2, true)
	var spring_center: float = (spring_track[0].x + spring_track[1].x) * 0.5
	centered(Vector2(spring_center, 185), "Spring stiffness", MUTED, 11)
	centered(Vector2(spring_center, 198), number("%.1f N/mm", stiffness()), AMBER, 11)
	centered(Vector2(size.x * 0.26, 190), "Travel stop" if is_equal_approx(absf(displacement()), STROKE_MM) else "Diaphragm travel", MUTED)
	centered(Vector2(size.x * 0.26, 215), number("%+.1f mm", displacement()), INK, 16)
	draw_grips()
	if comparison_visible: draw_forces()
