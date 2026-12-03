class_name BathysCompressorDiagram
extends BathysEquipmentDiagram

const ROOM_K := 293.15
const GAMMA := 1.4
const PRESSURE_RATIO := 6.0
const CLEARANCE := 0.08
const HEAD_Y := 113.0
const CYCLE_Y := 326.0
const HOT := Color("ffb36f")
var cycle: float = 0.68
var motion: float = 0.0
var play_button: Button
var cooling_button: Button

func _ready() -> void:
	super._ready()
	tooltip_text = "Drag through the compressor cycle or use the arrow keys."
	play_button = Button.new()
	play_button.toggle_mode = true
	play_button.custom_minimum_size = Vector2(40, 36)
	play_button.toggled.connect(update_play_icon)
	add_child(play_button)
	update_play_icon(false)
	cooling_button = Button.new()
	cooling_button.icon = preload("res://Assets/Icons/compressor-fan.svg")
	cooling_button.toggle_mode = true
	cooling_button.set_pressed_no_signal(true)
	cooling_button.custom_minimum_size = Vector2(38, 33)
	cooling_button.toggled.connect(func(_on: bool) -> void:
		update_cooling_hint()
		queue_redraw())
	add_child(cooling_button)
	update_cooling_hint()
	adapt()

func adapt() -> void:
	custom_minimum_size.y = 363
	if is_instance_valid(play_button):
		play_button.position = Vector2(size.x - 54, CYCLE_Y - 18)
		play_button.size = play_button.custom_minimum_size
	if is_instance_valid(cooling_button):
		cooling_button.position = Vector2(size.x / 2 - 19, 8)
		cooling_button.size = cooling_button.custom_minimum_size
	queue_redraw()

func update_play_icon(playing: bool) -> void:
	play_button.icon = preload("res://Assets/Icons/pause.svg") if playing else preload("res://Assets/Icons/play.svg")
	play_button.tooltip_text = "Pause compressor" if playing else "Animate compressor"

func update_cooling_hint() -> void:
	cooling_button.tooltip_text = "Turn intercooling off" if cooling_button.button_pressed else "Turn intercooling on"

func travel(_index: int) -> PackedVector2Array:
	return PackedVector2Array([Vector2(26, CYCLE_Y), Vector2(size.x - 69, CYCLE_Y)])

func setting(_index: int) -> float: return cycle

func set_setting(_index: int, value: float) -> void:
	cycle = value
	play_button.button_pressed = false
	queue_redraw()

func hit_grip(at: Vector2) -> int:
	return 0 if absf(at.y - CYCLE_Y) <= 20 and at.x >= 16 and at.x <= size.x - 63 else -1

func start_drag(index: int, at: Vector2) -> void:
	var bounds: PackedVector2Array = travel(index)
	set_setting(index, clampf(inverse_lerp(bounds[0].x, bounds[1].x, at.x), 0, 1))
	super.start_drag(index, at)

func _process(delta: float) -> void:
	if not is_visible_in_tree() or not play_button.button_pressed: return
	cycle = fposmod(cycle + delta / 3.2, 1.0)
	motion = fposmod(motion + delta * 1.9, 1.0)
	queue_redraw()

static func discharge_temp(inlet_k: float) -> float:
	return inlet_k * pow(PRESSURE_RATIO, (GAMMA - 1.0) / GAMMA)

func second_inlet_k() -> float:
	return lerpf(ROOM_K, discharge_temp(ROOM_K), 0.13) if cooling_button.button_pressed else discharge_temp(ROOM_K)

static func stroke(phase: float, supply: float, inlet_k: float) -> Dictionary:
	var t: float = fposmod(phase, 1.0)
	var piston: float = (1.0 - cos(TAU * t)) / 2.0
	var volume: float = lerpf(CLEARANCE, 1.0, piston)
	var intake: bool = false
	var exhaust: bool = false
	var pressure: float
	if t < 0.5:
		pressure = supply * PRESSURE_RATIO * pow(CLEARANCE / volume, GAMMA)
		intake = pressure <= supply
		pressure = maxf(pressure, supply)
	else:
		pressure = supply * pow(1.0 / volume, GAMMA)
		exhaust = pressure >= supply * PRESSURE_RATIO
		pressure = minf(pressure, supply * PRESSURE_RATIO)
	return {"piston": piston, "intake": intake, "exhaust": exhaust, "pressure": pressure,
		"temperature": inlet_k * pow(pressure / supply, (GAMMA - 1.0) / GAMMA),
		"phase": t}

func stage_center(index: int) -> float:
	return size.x / 2 + minf(size.x * 0.26, 216.0) * (-1 if index == 0 else 1)

func bore(index: int) -> float:
	return minf(size.x * (0.27 if index == 0 else 0.20), 108 if index == 0 else 75)

func port(stage: int, exhaust: bool) -> Vector2:
	return Vector2(stage_center(stage) + bore(stage) * (0.25 if exhaust else -0.25), HEAD_Y)

func draw_pipe(path: PackedVector2Array) -> void:
	draw_polyline(path, STEEL, 8, true)
	draw_polyline(path, Color("0c2a36"), 5, true)

func draw_flow(path: PackedVector2Array, from: Color, to: Color, begin: int, end: int) -> void:
	for i: int in range(begin, end):
		var tint: Color = from.lerp(to, (i + 0.5) / (path.size() - 1))
		var a: Vector2 = path[i]
		var b: Vector2 = path[i + 1]
		draw_line(a, b, Color(tint, 0.55), 2, true)
		var count: int = maxi(1, int(a.distance_to(b) / 15))
		for j: int in count:
			draw_circle(a.lerp(b, (j + motion) / count), 2.2, tint, true, -1, true)
		if a.distance_to(b) > 30: arrow(a.lerp(b, 0.45), a.lerp(b, 0.85), tint, 1)

func draw_cooler(first: Dictionary, second: Dictionary) -> void:
	var hot: Vector2 = port(0, true)
	var cold: Vector2 = port(1, false)
	var path := PackedVector2Array([hot, Vector2(hot.x, 52)])
	for i: int in range(1, 9):
		path.append(Vector2(lerpf(hot.x, cold.x, i / 9.0), 52 if i % 2 == 0 else 72))
	path.append(Vector2(cold.x, 52))
	path.append(cold)
	draw_pipe(path)
	var outlet_tint: Color = AQUA if cooling_button.button_pressed else HOT
	for i: int in path.size() - 1:
		var tint: Color = HOT.lerp(outlet_tint, (i + 0.5) / (path.size() - 1))
		draw_line(path[i], path[i + 1], Color(tint, 0.6), 2, true)
	if first["exhaust"]: draw_flow(path, HOT, outlet_tint, 0, 6)
	if second["intake"]: draw_flow(path, HOT, outlet_tint, 5, path.size() - 1)
	centered(Vector2(hot.x - 13, 38), number("%.0f °C", discharge_temp(ROOM_K) - 273.15), HOT, 11)
	centered(Vector2(cold.x + 13, 38), number("%.0f °C", second_inlet_k() - 273.15), outlet_tint, 11)
	centered(Vector2(size.x / 2, 97), "Intercooler", MUTED, 11)

func draw_reed(at: Vector2, open: bool, outlet: bool) -> void:
	var tilt: float = (-7 if outlet else 7) if open else 0
	draw_line(at + Vector2(-8, 0), at + Vector2(8, 0), AXIS, 5, true)
	draw_line(at + Vector2(-8, 0), at + Vector2(8, tilt), (HOT if outlet else AQUA) if open else INK, 2.5, true)
	draw_circle(at + Vector2(-8, 0), 2, STEEL)

func draw_stage(index: int, state: Dictionary) -> void:
	var x: float = stage_center(index)
	var width: float = bore(index)
	var piston_y: float = HEAD_Y + lerpf(9, 96, state["piston"])
	var shell := Rect2(x - width / 2, HEAD_Y, width, 117)
	draw_rect(shell, FRAME)
	var warmth: float = clampf((float(state["temperature"]) - ROOM_K) / 230, 0, 1)
	draw_rect(Rect2(shell.position.x + 1, HEAD_Y + 1, width - 2, piston_y - HEAD_Y), Color("145563").lerp(Color("a05939"), warmth))
	draw_rect(shell, STEEL, false, 2)
	for i: int in 18:
		var point := Vector2(lerpf(shell.position.x + 6, shell.end.x - 6, fposmod(i * 0.618, 1)),
			lerpf(HEAD_Y + 4, piston_y - 3, fposmod(i * 0.432, 1)))
		draw_circle(point, 1.5, AQUA.lerp(HOT, warmth), true, -1, true)
	var crank := Vector2(x, 240)
	var pin: Vector2 = crank + Vector2.from_angle(TAU * float(state["phase"]) - PI / 2) * 10
	draw_line(Vector2(x, piston_y + 8), pin, STEEL, 4, true)
	draw_circle(crank, 13, FRAME, true, -1, true)
	draw_arc(crank, 13, 0, TAU, 32, STEEL, 1.5, true)
	draw_circle(pin, 3.5, INK, true, -1, true)
	draw_rect(Rect2(shell.position.x + 2, piston_y, width - 4, 10), STEEL)
	draw_line(Vector2(shell.position.x + 2, piston_y + 3), Vector2(shell.end.x - 2, piston_y + 3), INK, 1, true)
	draw_reed(port(index, false), state["intake"], false)
	draw_reed(port(index, true), state["exhaust"], true)
	var status: String
	if state["intake"]: status = "Intake"
	elif state["exhaust"]: status = "Discharge"
	else: status = "Re-expansion" if float(state["phase"]) < 0.5 else "Compression"
	centered(Vector2(x, 271), "Stage 1" if index == 0 else "Stage 2", INK, 12)
	centered(Vector2(x, 288), status, AQUA if state["intake"] else HOT if state["exhaust"] else MUTED, 11)
	centered(Vector2(x, 305), number("%.1f", state["pressure"]) + " " + tr("bar abs."), INK, 11)

func _draw() -> void:
	draw_panel()
	if not is_instance_valid(cooling_button) or size.x < 220: return
	var first: Dictionary = stroke(cycle, 1.0, ROOM_K)
	var second: Dictionary = stroke(cycle + 0.5, PRESSURE_RATIO, second_inlet_k())
	var inlet: Vector2 = port(0, false)
	var outlet: Vector2 = port(1, true)
	var input_path := PackedVector2Array([Vector2(15, 98), Vector2(inlet.x, 98), inlet])
	var output_path := PackedVector2Array([outlet, Vector2(outlet.x, 98), Vector2(size.x - 15, 98)])
	draw_pipe(input_path)
	draw_pipe(output_path)
	draw_cooler(first, second)
	if first["intake"]: draw_flow(input_path, AQUA, AQUA, 0, input_path.size() - 1)
	if second["exhaust"]: draw_flow(output_path, HOT, HOT, 0, output_path.size() - 1)
	words(Vector2(14, 84), "Air inlet", AQUA, 10)
	var caption: String = tr("To next stage")
	var caption_width: float = ThemeDB.fallback_font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
	words(Vector2(size.x - 14 - caption_width, 84), caption, HOT, 10)
	draw_stage(0, first)
	draw_stage(1, second)
	var track: PackedVector2Array = travel(0)
	draw_line(track[0], track[1], STEEL, 3, true)
	draw_grips()
	centered(Vector2(size.x * 0.5 - 21, 351), "Compressor cycle", MUTED, 11)
