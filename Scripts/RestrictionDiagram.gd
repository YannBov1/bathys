class_name BathysRestrictionDiagram
extends BathysEquipmentDiagram

const SUPPLY := 120.0
const CRACKING := 2.0
const PIPE_Y := 131.0
const PIPE_R := 30.0
var settings := [0.66, 0.34]
var valve_enabled: bool = true
var valve_button: Button
var phase: float = 0

func _ready() -> void:
	super._ready()
	valve_button = Button.new()
	valve_button.icon = preload("res://Assets/Icons/law-restriction.svg")
	valve_button.toggle_mode = true
	valve_button.set_pressed_no_signal(true)
	valve_button.tooltip_text = "Toggle the check valve"
	valve_button.custom_minimum_size = Vector2(40, 36)
	valve_button.toggled.connect(func(enabled: bool) -> void:
		valve_enabled = enabled
		queue_redraw())
	add_child(valve_button)
	adapt()

func adapt() -> void:
	super.adapt()
	if is_instance_valid(valve_button):
		valve_button.position = Vector2(size.x * 0.65 - 20, 47)
		valve_button.size = valve_button.custom_minimum_size

func grip_count() -> int: return 2
func setting(index: int) -> float: return settings[index]

func travel(index: int) -> PackedVector2Array:
	if index == 0:
		return PackedVector2Array([Vector2(size.x * 0.36, 173), Vector2(size.x * 0.36, 214)])
	return PackedVector2Array([Vector2(size.x * 0.84, 81), Vector2(size.x * 0.84, 44)])

func set_setting(index: int, value: float) -> void:
	settings[index] = value
	queue_redraw()

func backpressure() -> float: return lerpf(90, 150, settings[1])
func opening_mm2() -> float: return lerpf(0, 28, settings[0])

static func flow_l_min(opening: float, downstream: float, with_check: bool) -> float:
	var difference: float = SUPPLY - downstream
	if with_check: difference = maxf(0, difference - CRACKING)
	# Q = Cd A sqrt(2 |Δp| / ρ), with Δp in kPa and water at 1000 kg/m³.
	return signf(difference) * 0.62 * opening * 0.06 * sqrt(2 * absf(difference))

func _process(delta: float) -> void:
	if not is_visible_in_tree(): return
	var q: float = flow_l_min(opening_mm2(), backpressure(), valve_enabled)
	if absf(q) > 0.001:
		phase = fposmod(phase + q * minf(delta, 0.05) * 0.12, 1)
		queue_redraw()

func draw_chart() -> void:
	var graph: Rect2 = plot()
	var points := PackedVector2Array()
	for i: int in 101:
		var x: float = i / 100.0
		var q: float = flow_l_min(opening_mm2(), lerpf(90, 150, x), valve_enabled)
		points.append(plot_point(graph, x, 0.5 + q / 18.0))
	draw_polyline(points, AQUA, 2.5, true)
	var q: float = flow_l_min(opening_mm2(), backpressure(), valve_enabled)
	var marker: Vector2 = plot_point(graph, settings[1], 0.5 + q / 18.0)
	draw_circle(marker, 5, INK, true, -1, true)
	centered(Vector2(size.x / 2, 266), "Flow (L/min)", AQUA)
	centered(Vector2(size.x / 2, 391), "Backpressure", MUTED)
	words(Vector2(13, graph.get_center().y + 4), "0", MUTED, 11)

func _draw() -> void:
	draw_panel()
	if size.x < 220: return
	var outlet: Vector2 = handle(1)
	var pressure_track: PackedVector2Array = travel(1)
	centered(Vector2(size.x * 0.16, 26), "Supply pressure", AQUA)
	centered(Vector2(size.x * 0.16, 57), number("%.0f kPa", SUPPLY), INK)
	centered(Vector2(size.x * 0.83, 22), "Backpressure", AQUA)
	draw_line(pressure_track[0], pressure_track[1], STEEL, 3, true)
	draw_line(pressure_track[0], outlet, AQUA, 3, true)
	var valve_x: float = size.x * 0.65
	var restriction_x: float = handle(0).x
	var q: float = flow_l_min(opening_mm2(), backpressure(), valve_enabled)
	var open_valve: bool = backpressure() < SUPPLY - CRACKING
	var valve_status: String = "Valve bypassed" if not valve_enabled else ("Valve open" if open_valve else "Valve shut")
	centered(Vector2(valve_x, 37), valve_status, INK)
	var pipe := Rect2(18, PIPE_Y - PIPE_R, size.x - 36, PIPE_R * 2)
	draw_rect(pipe, Color("154959"))
	draw_rect(pipe, STEEL, false, 2)
	var gap: float = sqrt(settings[0]) * 22
	for direction: float in [-1.0, 1.0]:
		draw_line(Vector2(restriction_x, PIPE_Y + gap * direction), Vector2(restriction_x, PIPE_Y + PIPE_R * direction), INK, 9, true)
	if valve_enabled:
		draw_circle(Vector2(valve_x, PIPE_Y - PIPE_R + 4), 4, INK)
		var flap := Vector2(valve_x + (34 if open_valve else 0), PIPE_Y + (-6 if open_valve else PIPE_R - 1))
		draw_line(Vector2(valve_x, PIPE_Y - PIPE_R + 4), flap, AMBER, 5, true)
	for i: int in 25:
		var x: float = lerpf(pipe.position.x + 4, pipe.end.x - 4, fposmod(i / 25.0 + phase, 1))
		var spread: float = lerpf(gap * 0.8, PIPE_R - 6, smoothstep(0, size.x * 0.17, absf(x - restriction_x)))
		var at := Vector2(x, PIPE_Y + sin(i * 2.4) * spread)
		if absf(q) > 0.001: draw_circle(at, 2, AQUA, true, -1, true)
	draw_line(Vector2(restriction_x, PIPE_Y + PIPE_R), handle(0), STEEL, 1, true)
	centered(Vector2(size.x * 0.82, 190), number("%.0f kPa", backpressure()), INK, 14)
	centered(Vector2(size.x * 0.82, 215), number("%+.1f L/min" if absf(q) > 0.001 else "%.1f L/min", q), AQUA, 14)
	centered(Vector2(size.x * 0.15, 208), number("%.0f mm²", opening_mm2()), INK)
	draw_grips()
	if comparison_visible: draw_chart()
