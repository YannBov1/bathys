class_name BathysSecondStageDiagram
extends BathysRegulatorDiagram

const CRACKING := 0.20
const EXHAUST_THRESHOLD := 0.12
var purge_held: bool = false
var purge_travel: float = 0
var water: float = 0.78
var flushing: bool = false
var purge_button: Button
var flood_button: Button

func _ready() -> void:
	super._ready()
	purge_button = Button.new()
	purge_button.name = "Purge"
	purge_button.icon = preload("res://Assets/Icons/lesson-purge.svg")
	purge_button.tooltip_text = "Hold to purge"
	purge_button.custom_minimum_size = Vector2(44, 36)
	purge_button.button_down.connect(func() -> void:
		play_button.button_pressed = false
		purge_held = true)
	purge_button.button_up.connect(stop_purge)
	purge_button.focus_exited.connect(stop_purge)
	add_child(purge_button)
	flood_button = Button.new()
	flood_button.icon = preload("res://Assets/Icons/lesson-flood.svg")
	flood_button.tooltip_text = "Refill the case with water"
	flood_button.custom_minimum_size = Vector2(38, 36)
	flood_button.pressed.connect(func() -> void:
		play_button.button_pressed = false
		breath = 0
		water = 0.78
		queue_redraw())
	add_child(flood_button)
	play_button.toggled.connect(func(playing: bool) -> void:
		if playing: water = 0)
	adapt()

func adapt() -> void:
	super.adapt()
	if is_instance_valid(purge_button):
		purge_button.position = Vector2(size.x * 0.53 - 22, 8)
		purge_button.size = purge_button.custom_minimum_size
	if is_instance_valid(flood_button):
		flood_button.position = Vector2(9, 8)
		flood_button.size = flood_button.custom_minimum_size

func _notification(what: int) -> void:
	super._notification(what)
	if what in [NOTIFICATION_VISIBILITY_CHANGED, NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
		purge_held = false
		purge_travel = 0
		flushing = false

func stop_purge() -> void:
	purge_held = false

func set_setting(index: int, value: float) -> void:
	super.set_setting(index, value)
	water = 0

func _process(delta: float) -> void:
	super._process(delta)
	if not is_visible_in_tree() or (not purge_held and purge_travel <= 0 and not flushing): return
	var dt: float = minf(delta, 0.05)
	purge_travel = move_toward(purge_travel, 1.0 if purge_held else 0.0, dt * 12)
	flushing = water > 0 and purge_travel > 0.25
	if flushing: water = maxf(0, water - purge_travel * dt * 0.68)
	flow_phase = fposmod(flow_phase + dt * 1.8, 1)
	queue_redraw()

func demand_position() -> float: return maxf(purge_travel, inlet_opening(breath))
func exhaust_position() -> float: return maxf(purge_travel, exhaust_opening(breath))

static func case_difference(phase: float) -> float:
	var pull: float = effort(phase)
	return -pull * (0.58 if pull >= 0 else 0.48)

static func inlet_opening(phase: float) -> float:
	return clampf((-case_difference(phase) - CRACKING) / 0.38, 0, 1)

static func exhaust_opening(phase: float) -> float:
	return clampf((case_difference(phase) - EXHAUST_THRESHOLD) / 0.36, 0, 1)

func draw_chart() -> void:
	var graph: Rect2 = plot(CHART_TOP)
	var points := PackedVector2Array()
	for i: int in 101:
		var at: float = i / 100.0
		points.append(plot_point(graph, at, 0.5 + case_difference(at) / 1.4))
	draw_polyline(points, AQUA, 2, true)
	for threshold: float in [-CRACKING, EXHAUST_THRESHOLD]:
		var height: float = 0.5 + threshold / 1.4
		draw_dashed_line(plot_point(graph, 0, height), plot_point(graph, 1, height), Color(AMBER if threshold < 0 else WATER_INK, 0.70), 1, 5)
	if purge_travel <= 0:
		var marker: Vector2 = plot_point(graph, breath, 0.5 + case_difference(breath) / 1.4)
		draw_line(Vector2(marker.x, graph.position.y), Vector2(marker.x, graph.end.y), MUTED, 1, true)
		draw_circle(marker, 4.5, INK)
	centered(Vector2(size.x / 2, CHART_TOP - 8), "Case pressure minus ambient (kPa)", AQUA)
	centered(Vector2(size.x / 2, graph.end.y + 20), "Breath cycle", MUTED)
	words(Vector2(13, graph.get_center().y + 4), "0", MUTED, 11)

func _draw() -> void:
	draw_panel()
	if size.x < 220: return
	centered(Vector2(size.x * 0.30, 29), tr("Ambient") + " " + number("%.1f bar", ambient()), WATER_INK)
	var difference: float = 0.34 * purge_travel if purge_travel > 0 else case_difference(breath)
	centered(Vector2(size.x * 0.79, 29), number("%.2f kPa", 0) if is_zero_approx(difference) else number("%+.2f kPa", difference), AQUA)
	draw_set_transform(Vector2(0, -30))
	var left: float = 19
	var right: float = size.x - 19
	var mid: float = size.x * 0.53
	var half: float = minf(size.x * 0.26, 146)
	var inlet: float = demand_position()
	var exhaust: float = exhaust_position()
	var flex: float = lerpf(clampf(-case_difference(breath) / 0.58, -0.75, 1) * 16, 18, purge_travel)
	var front := Vector2(mid, 105)
	var inlet_tip: float = mid - half + 24
	var exhaust_x: float = mid + half * 0.37
	draw_rect(Rect2(mid - half, 82, half * 2, 24), WATER)
	draw_rect(Rect2(mid - half, 105, half * 2, 68), GAS)
	if water > 0:
		var level: float = 173 - water * 46
		draw_rect(Rect2(mid - half + 1, level, half * 2 - 2, 173 - level), Color("2b6596"))
		draw_line(Vector2(mid - half + 1, level), Vector2(mid + half - 1, level), WATER_INK.darkened(0.24), 1, true)
	draw_rect(Rect2(mid - half, 82, half * 2, 91), STEEL, false, 2)
	draw_rect(Rect2(left, 135, mid - half - left, 22), FRAME)
	draw_rect(Rect2(left, 135, mid - half - left, 22), STEEL, false, 2)
	var mouth := Rect2(mid + half, 130, right - mid - half, 31)
	draw_rect(mouth, GAS)
	draw_rect(mouth, STEEL, false, 2)
	draw_line(Vector2(mouth.position.x, 131), Vector2(mouth.position.x, 160), GAS, 3)
	draw_line(Vector2(right - 3, 126), Vector2(right - 3, 165), INK, 4, true)
	membrane(front, half, flex)
	var rod: Color = AQUA if purge_travel > 0 else STEEL
	draw_line(Vector2(mid, 74), front + Vector2(0, flex), rod, 3, true)
	centered(Vector2(mid - half * 0.54, 96), "Diaphragm", INK, 11)
	var opening: float = 9 * inlet
	draw_line(Vector2(mid - half, 137), Vector2(mid - half, 154), AMBER, 3)
	draw_rect(Rect2(mid - half + opening, 140, 5, 12), AMBER)
	coil(Vector2(mid - half + opening + 5, 146), Vector2(inlet_tip + 10, 146), 4)
	var pivot := Vector2(inlet_tip + 8, 150)
	draw_line(Vector2(mid - half + opening + 5, 143), pivot, STEEL, 2, true)
	draw_line(pivot, front + Vector2(0, flex + 3), STEEL, 3, true)
	draw_circle(pivot, 4, INK)
	draw_rect(Rect2(exhaust_x - 15, 171, 30, 6), WATER)
	draw_line(Vector2(exhaust_x - 16, 174), Vector2(exhaust_x + 15, 174 + 13 * exhaust), AMBER, 4, true)
	var incoming := PackedVector2Array([Vector2(left + 4, 146), Vector2(mid - half + 8, 146), Vector2(mid + 8, 157)])
	incoming.append(Vector2(exhaust_x + 7, 171) if purge_travel > 0 else Vector2(right - 7, 146))
	gas_path(incoming, AQUA, inlet)
	var outgoing := PackedVector2Array([Vector2(mid - 7, 162) if purge_travel > 0 else Vector2(right - 7, 145),
		Vector2(exhaust_x + 7, 168), Vector2(exhaust_x + 7, 178), Vector2(exhaust_x + 31, 194)])
	gas_path(outgoing, Color("6bb6ff") if flushing else WATER_INK, exhaust)
	if flushing:
		for i: int in 4:
			var t: float = fposmod(flow_phase + i / 4.0, 1)
			draw_circle(outgoing[-1].lerp(outgoing[-1] + Vector2(16, 8), t), 3 - t, Color("6bb6ff"), true, -1, true)
	words(Vector2(left, 125), "IP inlet", AMBER, 11)
	centered(Vector2(right - maxf(42, (right - mid - half) / 2), 119), "Mouthpiece", INK, 11)
	centered(Vector2(size.x * 0.23, 196), "Demand open" if inlet > 0 else "Demand shut", AMBER)
	centered(Vector2(size.x * 0.77, 196), "Exhaust open" if exhaust > 0 else "Exhaust shut", WATER_INK)
	draw_set_transform(Vector2.ZERO)
	draw_breath("Purging" if purge_travel > 0 else "")
	if comparison_visible: draw_chart()
