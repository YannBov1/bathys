class_name BathysBcdInflatorDiagram
extends BathysEquipmentDiagram

const CAPACITY_L := 12.0
const FILL_RATE := 2.6
const VENT_RATE := 2.0
const BLADDER_TOP := 222.0
const VENT := Color("ffbd83")
const FABRIC_BAR := 0.01
const RELIEF_BAR := 0.08
var air_load: float = 3.0 * (1.0 + FABRIC_BAR)
var depth_input: HSlider
var volume_l: float:
	get: return minf(CAPACITY_L, air_load / (ambient_bar() + FABRIC_BAR))
var relief_pulse: float = 0.0
var held_valve: int = -1
var openings := Vector2.ZERO
var flow_phase: float = 0.0
var flowing: bool = false
var buttons: Array[Button] = []

func _ready() -> void:
	super._ready()
	focus_mode = Control.FOCUS_NONE
	tooltip_text = ""
	depth_input = instrument_source(0, 40, 1, 0)
	depth_input.value_changed.connect(func(_depth: float) -> void:
		relieve()
		queue_redraw())
	for valve: int in 2:
		var button := Button.new()
		button.name = "Inflate" if valve == 0 else "Deflate"
		button.icon = preload("res://Assets/Icons/bcd-inflate.svg") if valve == 0 else preload("res://Assets/Icons/bcd-deflate.svg")
		button.tooltip_text = "Hold to inflate" if valve == 0 else "Hold to deflate"
		button.custom_minimum_size = Vector2(49, 44)
		button.button_down.connect(begin_hold.bind(valve))
		button.button_up.connect(end_hold.bind(valve))
		button.focus_exited.connect(end_hold.bind(valve))
		add_child(button)
		buttons.append(button)
	adapt()

func _gui_input(_event: InputEvent) -> void:
	pass

func _notification(what: int) -> void:
	super._notification(what)
	if what in [NOTIFICATION_VISIBILITY_CHANGED, NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
		held_valve = -1
		flowing = false
		openings = Vector2.ZERO
		queue_redraw()

func adapt() -> void:
	custom_minimum_size.y = 410
	for i: int in buttons.size():
		buttons[i].size = buttons[i].custom_minimum_size
		buttons[i].position = Vector2(valve_x(i) - buttons[i].size.x / 2, 23)
	queue_redraw()

func body_width() -> float: return minf(size.x - 38, 408)

func valve_x(index: int) -> float:
	return size.x * 0.5 + body_width() * (-0.22 if index == 0 else 0.22)

func begin_hold(index: int) -> void:
	if held_valve < 0: held_valve = index

func end_hold(index: int) -> void:
	if held_valve == index:
		held_valve = -1
		flowing = false
		queue_redraw()

func ambient_bar() -> float:
	return 1 + (depth_input.value / 10.0 if is_instance_valid(depth_input) else 0.0)

func bladder_bar() -> float:
	return maxf(ambient_bar() + FABRIC_BAR, air_load / CAPACITY_L) if air_load > 0 else ambient_bar()

func relieve() -> void:
	var limit: float = (ambient_bar() + RELIEF_BAR) * CAPACITY_L
	if air_load > limit:
		air_load = limit
		relief_pulse = 0.45
	elif air_load < limit - 0.00001:
		relief_pulse = 0

func _process(delta: float) -> void:
	if not is_visible_in_tree(): return
	var dt: float = minf(delta, 0.05)
	var before: Vector2 = openings
	var was_relieving: bool = relief_pulse > 0
	relief_pulse = maxf(0, relief_pulse - dt)
	for valve: int in 2:
		openings[valve] = move_toward(openings[valve], 1.0 if held_valve == valve else 0.0, dt * 11.0)
	if held_valve == 0:
		air_load += FILL_RATE * openings.x * ambient_bar() * dt
	elif held_valve == 1:
		air_load = maxf(0, air_load - VENT_RATE * openings.y * ambient_bar() * dt)
	relieve()
	var active_flow: bool = held_valve == 0 or (held_valve == 1 and air_load > 0)
	if active_flow or active_flow != flowing or openings != before or was_relieving:
		flowing = active_flow
		flow_phase = fposmod(flow_phase + dt * 1.45, 1.0)
		queue_redraw()

func gas_route(valve: int) -> PackedVector2Array:
	var center: float = size.x * 0.5
	var left: float = center - body_width() * 0.5
	var right: float = center + body_width() * 0.5
	var x: float = valve_x(valve)
	var path := PackedVector2Array([
		Vector2(left - 7 if valve == 0 else right + 7, 115),
		Vector2(x - 16 if valve == 0 else x + 16, 115),
		Vector2(x, 128), Vector2(x, 151), Vector2(x, 166),
		Vector2(center, 166), Vector2(center, BLADDER_TOP + 4),
	])
	if valve == 1: path.reverse()
	return path

func draw_channel(path: PackedVector2Array, color: Color, width: float) -> void:
	draw_polyline(path, color, width, true)
	for at: Vector2 in path: draw_circle(at, width / 2, color, true, -1, true)

func draw_valve(index: int) -> void:
	var x: float = valve_x(index)
	var lift: float = openings[index] * 11.0
	var tint: Color = AQUA if index == 0 else VENT
	draw_rect(Rect2(x - 10, 69, 20, 47), Color("0c2936"))
	draw_line(Vector2(x, 69), Vector2(x, 138 + lift), STEEL, 3, true)
	var spring := PackedVector2Array([Vector2(x, 82 + lift)])
	for i: int in range(1, 10):
		spring.append(Vector2(x + (6 if i % 2 else -6), lerpf(82 + lift, 114, i / 10.0)))
	spring.append(Vector2(x, 114))
	draw_polyline(spring, tint, 1.5, true)
	for side: float in [-1.0, 1.0]:
		draw_line(Vector2(x + side * 12, 137), Vector2(x + side * 6, 137), INK, 3, true)
	draw_style_box(BathysUiStyle.box(tint, tint, 2, 0), Rect2(x - 8, 135 + lift, 16, 5))

func draw_bladder(center: float) -> void:
	var fill: float = volume_l / CAPACITY_L
	var width: float = lerpf(55, minf(132, size.x * 0.40), smoothstep(0, 1, fill))
	var height: float = lerpf(22, 106, fill)
	var outline := PackedVector2Array()
	var seam := PackedVector2Array()
	var middle := Vector2(center, BLADDER_TOP + height * 0.5)
	for i: int in 64:
		var angle: float = TAU * i / 64.0
		var horizontal: float = sin(angle)
		var vertical: float = -cos(angle)
		var offset := Vector2(width * signf(horizontal) * pow(absf(horizontal), 0.72),
			height * 0.5 * signf(vertical) * pow(absf(vertical), 0.77))
		outline.append(middle + offset)
		seam.append(middle + offset * Vector2(0.94, 0.85))
	var interior: Color = Color("143e4a").lerp(Color("176477"), fill)
	draw_colored_polygon(outline, interior)
	outline.append(outline[0])
	draw_polyline(outline, AQUA.lerp(STEEL, 0.38), 2.5, true)
	seam.append(seam[0])
	draw_polyline(seam, Color(AQUA, 0.25), 1, true)
	centered(Vector2(center, BLADDER_TOP + height / 2 + 4), "Bladder", INK, 12)
	centered(Vector2(center, 352), number("%.1f L", volume_l), AQUA, 17)
	draw_relief(outline[10])

func draw_relief(at: Vector2) -> void:
	var open: bool = relief_pulse > 0
	var tint: Color = VENT if open else STEEL
	draw_line(at, at - Vector2(0, 11), STEEL, 7, true)
	var cap_y: float = at.y - (20 if open else 12)
	var spring := PackedVector2Array([Vector2(at.x, at.y - 4)])
	for i: int in range(1, 7):
		spring.append(Vector2(at.x + (3 if i % 2 else -3), lerpf(at.y - 4, cap_y, i / 7.0)))
	spring.append(Vector2(at.x, cap_y))
	draw_polyline(spring, tint, 1.5, true)
	draw_line(Vector2(at.x - 7, cap_y), Vector2(at.x + 7, cap_y), tint, 4, true)
	draw_line(Vector2(at.x + 10, cap_y - 2), Vector2(at.x + 25, cap_y - 10), tint, 1, true)
	var right: float = size.x - 11.0
	var caption: String = "Relief open" if open else "Relief valve"
	var caption_width: float = ThemeDB.fallback_font.get_string_size(tr(caption), HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
	words(Vector2(minf(at.x + 28, right - caption_width), cap_y - 13), caption, tint, 11)
	if open: draw_bubbles(Vector2(at.x + 2, cap_y), tint, 36)

func draw_bubbles(outlet: Vector2, tint: Color, rise: float) -> void:
	for j: int in 4:
		var t: float = fposmod(flow_phase + j / 4.0, 1.0)
		var x: float = minf(outlet.x + 6 + t * 23, size.x - 8)
		draw_arc(Vector2(x, outlet.y - 8 - t * rise), lerpf(2.4, 5.0, t), 0, TAU, 20, Color(tint, 1.0 - 0.8 * t), 1.2, true)

func draw_air() -> void:
	var path: PackedVector2Array = gas_route(held_valve)
	var tint: Color = AQUA if held_valve == 0 else VENT
	draw_polyline(path, Color(tint, 0.42), 2, true)
	for i: int in range(1, path.size()):
		var a: Vector2 = path[i - 1]
		var b: Vector2 = path[i]
		var count: int = maxi(1, roundi(a.distance_to(b) / 14.0))
		if a.distance_to(b) > 58:
			arrow(a.lerp(b, 0.45), a.lerp(b, 0.67), tint, 1.1)
		for j: int in count:
			var point: Vector2 = a.lerp(b, (j + flow_phase) / count)
			draw_circle(point, 2.6, tint, true, -1, true)
	if held_valve == 1:
		draw_bubbles(path[-1], tint, 61)

func _draw() -> void:
	draw_panel()
	if size.x < 220: return
	var center: float = size.x * 0.5
	var left: float = center - body_width() * 0.5
	var right: float = center + body_width() * 0.5
	draw_style_box(BathysUiStyle.box(FRAME, STEEL, 17, 0), Rect2(left, 75, body_width(), 107))
	draw_channel(gas_route(0), Color("072733"), 16)
	draw_channel(gas_route(1), Color("072733"), 16)
	draw_line(Vector2(left - 8, 108), Vector2(left - 8, 122), STEEL, 4, true)
	draw_line(Vector2(right + 7, 106), Vector2(right + 7, 124), STEEL, 4, true)
	for rib: int in 6:
		var y: float = 183 + rib * 6.0
		draw_line(Vector2(center - 10, y), Vector2(center + 10, y), Color("41606d"), 2, true)
	draw_bladder(center)
	if flowing and held_valve >= 0: draw_air()
	draw_valve(0)
	draw_valve(1)
	centered(Vector2(left + 16, 91), "LP hose", AQUA, 11)
	centered(Vector2(right - 15, 91), "Vent", VENT, 11)
	centered(Vector2(size.x * 0.32, 375), "Inside bladder", AQUA, 11)
	centered(Vector2(size.x * 0.68, 375), "Surrounding water", MUTED, 11)
	centered(Vector2(size.x * 0.32, 394), number("%.2f", bladder_bar()) + " " + tr("bar abs."), INK)
	centered(Vector2(size.x * 0.68, 394), number("%.2f", ambient_bar()) + " " + tr("bar abs."), INK)
