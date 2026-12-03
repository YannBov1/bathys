class_name BathysRepeatDivesDiagram
extends BathysEquipmentDiagram

const SURFACE_AIR := {"o2": 0.21, "n2": 0.79, "he": 0.0}
const STEP_S := 30.0
const GF := 0.85
const DESCENT_MIN := 2.0
const ASCENT_MIN := 4.0
const MIN_DEPTH := 5.0
const MAX_DEPTH := 40.0
const MIN_BOTTOM := 5.0
const MAX_BOTTOM := 45.0
const SURFACE_Y := 49.0
const FIRST_END := 0.38
const SECOND_START := 0.62
const CURSOR_Y := 132.0
var interval_input: HSlider
var scrub: float = 1.0
var dive_one := PackedVector4Array()
var surface_break := PackedVector4Array()
var dive_two := PackedVector4Array()
var fresh := PackedVector4Array()
var first_end: BathysTissue
var depths := Vector2(30, 30)
var bottoms := Vector2(20, 20)
var oxygen: Array[HSlider] = []
var helium: Array[HSlider] = []
var profile_offset := Vector2.ZERO

func _ready() -> void:
	super._ready()
	tooltip_text = "Drag a corner to edit. Keys 1 and 2 select a dive, and 3 selects playback."
	active_grip = 2
	interval_input = instrument_source(5, 240, 5, 30)
	for i: int in 2:
		oxygen.append(instrument_source(0, 100, 1, 32))
		helium.append(instrument_source(0, 100, 1, 0))
		oxygen[i].value_changed.connect(func(_value: float) -> void: rebuild(i))
		helium[i].value_changed.connect(func(_value: float) -> void: rebuild(i))
	interval_input.value_changed.connect(func(_minutes: float) -> void: rebuild())
	rebuild(2)

func adapt() -> void:
	custom_minimum_size.y = 461 if comparison_visible else 260
	queue_redraw()

func duration(dive: int) -> float: return DESCENT_MIN + bottoms[dive] + ASCENT_MIN

func depth_at(dive: int, phase: float) -> float:
	var minutes: float = phase * duration(dive)
	return depths[dive] * minf(clampf(minutes / DESCENT_MIN, 0, 1), clampf((duration(dive) - minutes) / ASCENT_MIN, 0, 1))

func gas_mix(dive: int) -> Dictionary:
	var o2: float = oxygen[dive].value / 100
	var he: float = minf(1 - o2, helium[dive].value / 100)
	return {"o2": o2, "n2": maxf(0, 1 - o2 - he), "he": he}

static func sample(model: BathysTissue, cns: float, x: float) -> Vector4:
	# The fifth compartment illustrates total inert gas. All 16 set the ceiling.
	return Vector4(x, model.n2[4] + model.he[4], cns, maxf(0, (model.ceiling(GF)[0] - 1) * 10))

func simulate(dive: int, model: BathysTissue, initial_cns: float) -> PackedVector4Array:
	var left: float = 0.0 if dive == 0 else SECOND_START
	var right: float = FIRST_END if dive == 0 else 1.0
	var gas: Dictionary = gas_mix(dive)
	var count: int = roundi(duration(dive) * 60 / STEP_S)
	var cns: float = initial_cns
	var samples := PackedVector4Array([sample(model, cns, left)])
	for i: int in range(1, count + 1):
		var phase: float = float(i) / count
		var ambient: float = 1.0 + depth_at(dive, phase) / 10
		cns += BathysPhysics.cns_rate((model.ambient_bar + ambient) * 0.5 * gas["o2"]) * STEP_S
		model.advance(ambient, STEP_S, gas)
		samples.append(sample(model, cns, lerpf(left, right, phase)))
	return samples

func rebuild(edited_dive: int = -1) -> void:
	if edited_dive in [0, 2]:
		first_end = BathysTissue.new(1.0)
		dive_one = simulate(0, first_end, 0)
	if edited_dive in [1, 2]:
		fresh = simulate(1, BathysTissue.new(1.0), 0)
	var model: BathysTissue = first_end.clone()
	var cns: float = dive_one[-1].z
	var dt: float = interval_input.value * 60 / 24
	surface_break = PackedVector4Array([sample(model, cns, FIRST_END)])
	for i: int in range(1, 25):
		model.advance(1, dt, SURFACE_AIR)
		cns *= pow(0.5, dt / BathysPhysics.HALF_LIFE_S)
		surface_break.append(sample(model, cns, lerpf(FIRST_END, SECOND_START, i / 24.0)))
	dive_two = simulate(1, model, cns)
	queue_redraw()

func read_sample(samples: PackedVector4Array) -> Vector4:
	var last: int = samples.size() - 1
	var at: float = scrub * last
	var index: int = floori(at)
	return samples[index].lerp(samples[mini(index + 1, last)], at - index)

func dive_bounds(dive: int) -> Vector2:
	return Vector2(0, FIRST_END) if dive == 0 else Vector2(SECOND_START, 1)

func travel(index: int) -> PackedVector2Array:
	var bounds: Vector2 = dive_bounds(0 if index == 0 else 1)
	return PackedVector2Array([Vector2(plot_x(bounds.x), CURSOR_Y), Vector2(plot_x(bounds.y), CURSOR_Y)])

func setting(_index: int) -> float: return scrub

func set_setting(_index: int, value: float) -> void:
	scrub = value
	queue_redraw()

func grip_count() -> int: return 3

func handle(index: int) -> Vector2:
	if index == 2: return super.handle(index)
	var bounds: Vector2 = dive_bounds(index)
	var phase: float = (DESCENT_MIN + bottoms[index]) / duration(index)
	return Vector2(plot_x(lerpf(bounds.x, bounds.y, phase)), SURFACE_Y + depths[index] * 1.7)

func hit_grip(at: Vector2) -> int:
	if at.y < CURSOR_Y - 7:
		for i: int in 2:
			if at.distance_to(handle(i)) <= 23: return i
	return 2 if at.y >= 41 and at.y <= 142 and at.x >= plot_x(SECOND_START) - 5 and at.x <= size.x - 6 else -1

func start_drag(index: int, at: Vector2) -> void:
	if index == 2:
		var track: PackedVector2Array = travel(index)
		set_setting(index, clampf(inverse_lerp(track[0].x, track[1].x, at.x), 0, 1))
	else: profile_offset = at - handle(index)
	super.start_drag(index, at)

func drag_to(at: Vector2) -> void:
	if active_grip == 2:
		super.drag_to(at)
		return
	var target: Vector2 = at - profile_offset
	var track: PackedVector2Array = travel(active_grip)
	var earliest: float = 1.0 - ASCENT_MIN / (DESCENT_MIN + MIN_BOTTOM + ASCENT_MIN)
	var latest: float = 1.0 - ASCENT_MIN / (DESCENT_MIN + MAX_BOTTOM + ASCENT_MIN)
	var phase: float = clampf(inverse_lerp(track[0].x, track[1].x, target.x), earliest, latest)
	edit_profile(active_grip, (target.y - SURFACE_Y) / 1.7, ASCENT_MIN / (1 - phase) - DESCENT_MIN - ASCENT_MIN)

func edit_profile(dive: int, depth: float, bottom: float) -> void:
	var bounded_depth: float = clampf(roundf(depth), MIN_DEPTH, MAX_DEPTH)
	var bounded_bottom: float = clampf(roundf(bottom), MIN_BOTTOM, MAX_BOTTOM)
	if depths[dive] == bounded_depth and bottoms[dive] == bounded_bottom: return
	depths[dive] = bounded_depth
	bottoms[dive] = bounded_bottom
	rebuild(dive)

func _gui_input(event: InputEvent) -> void:
	if active_grip < 2 and event is InputEventKey and event.pressed:
		var change := Vector2.ZERO
		match event.keycode:
			KEY_UP: change.y = -1
			KEY_DOWN: change.y = 1
			KEY_LEFT: change.x = -1
			KEY_RIGHT: change.x = 1
		if change != Vector2.ZERO:
			edit_profile(active_grip, depths[active_grip] + change.y, bottoms[active_grip] + change.x)
			accept_event()
			return
	super._gui_input(event)

func plot_x(value: float) -> float:
	return lerpf(18, size.x - 18, value)

func draw_profile() -> void:
	var rect := Rect2(18, 42, size.x - 36, 83)
	draw_rect(rect, FRAME)
	draw_rect(Rect2(plot_x(FIRST_END), 42, plot_x(SECOND_START) - plot_x(FIRST_END), 83), Color("183844"))
	var oxygen_warning: bool = false
	for i: int in 2:
		var ends: Vector2 = dive_bounds(i)
		var corner: Vector2 = handle(i)
		var descent_end: float = lerpf(ends.x, ends.y, DESCENT_MIN / duration(i))
		draw_polyline(PackedVector2Array([Vector2(plot_x(ends.x), SURFACE_Y), Vector2(plot_x(descent_end), corner.y),
			corner, Vector2(plot_x(ends.y), SURFACE_Y)]), AQUA, 2.2, true)
		draw_circle(corner, 7, FRAME, true, -1, true)
		draw_arc(corner, 7, 0, TAU, 24, INK, 1.5, true)
		for axis: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			draw_line(corner + axis * 9, corner + axis * 13, AQUA, 1.5, true)
		if has_focus() and active_grip == i: draw_arc(corner, 17, 0, TAU, 25, AQUA, 1.2, true)
		var pp: float = oxygen[i].value / 100 * (1 + depths[i] / 10)
		var out_of_range: bool = pp > 1.6 or oxygen[i].value < 16
		oxygen_warning = oxygen_warning or out_of_range
		centered(Vector2(plot_x((ends.x + ends.y) / 2), 153),
			number("%.0f m", depths[i]) + " · " + number("%.0f min", bottoms[i]), AMBER if out_of_range else MUTED, 11)
	if oxygen_warning: centered(Vector2(size.x / 2, 166), "ppO₂ outside lesson limits", AMBER, 10)
	draw_line(Vector2(plot_x(FIRST_END), 49), Vector2(plot_x(SECOND_START), 49), STEEL, 2, true)
	centered(Vector2(plot_x(FIRST_END / 2), 30), "Dive 1", INK, 12)
	centered(Vector2(plot_x(0.5), 30), number("%.0f min", interval_input.value), INK, 11)
	centered(Vector2(plot_x((SECOND_START + 1) / 2), 30), "Dive 2", INK, 12)
	var at: Vector2 = handle(2)
	draw_line(Vector2(at.x, 43), Vector2(at.x, CURSOR_Y), INK, 1, true)
	draw_circle(Vector2(at.x, SURFACE_Y + depth_at(1, scrub) * 1.7), 4, INK, true, -1, true)
	grip(at)
	if has_focus() and active_grip == 2: draw_arc(at, 17, 0, TAU, 25, AQUA, 1.3, true)

func draw_comparison() -> void:
	var actual: Vector4 = read_sample(dive_two)
	var reset: Vector4 = read_sample(fresh)
	centered(Vector2(size.x * 0.55, 177), "Carryover", AQUA)
	centered(Vector2(size.x * 0.82, 177), "Fresh start", AMBER)
	draw_line(Vector2(18, 186), Vector2(size.x - 18, 186), AXIS)
	words(Vector2(19, 209), "Ceiling", INK)
	words(Vector2(19, 237), "CNS exposure", INK)
	for i: int in 2:
		var x: float = size.x * (0.55 if i == 0 else 0.82)
		var value: Vector4 = actual if i == 0 else reset
		var tint: Color = AQUA if i == 0 else AMBER
		var ceiling_tint: Color = Color("ff8891") if value.w > depth_at(1, scrub) + 0.01 else tint
		centered(Vector2(x, 209), number("%.1f m", value.w), ceiling_tint, 15)
		centered(Vector2(x, 237), number("%.1f %%", value.z), tint, 15)

func trace(samples: PackedVector4Array, area: Rect2, metric: int, max_value: float, tint: Color, dashed: bool = false) -> void:
	var points := PackedVector2Array()
	for value: Vector4 in samples:
		points.append(Vector2(plot_x(value.x), area.end.y - value[metric] / max_value * area.size.y))
	if dashed:
		for i: int in range(0, points.size() - 1, 4):
			draw_line(points[i], points[mini(i + 2, points.size() - 1)], tint, 2, true)
	else: draw_polyline(points, tint, 2, true)

func draw_metric(top: float, metric: int, max_value: float, title: String) -> void:
	var area := Rect2(18, top, size.x - 36, 63)
	draw_rect(area, FRAME)
	draw_rect(Rect2(plot_x(FIRST_END), top, plot_x(SECOND_START) - plot_x(FIRST_END), 63), Color("183844"))
	trace(dive_one, area, metric, max_value, AQUA)
	trace(surface_break, area, metric, max_value, AQUA)
	trace(dive_two, area, metric, max_value, AQUA)
	trace(fresh, area, metric, max_value, AMBER, true)
	var x: float = handle(2).x
	draw_line(Vector2(x, top), Vector2(x, area.end.y), MUTED, 1)
	for readings: Array in [[dive_two, AQUA], [fresh, AMBER]]:
		var value: Vector4 = read_sample(readings[0])
		draw_circle(Vector2(x, area.end.y - value[metric] / max_value * area.size.y), 3.5, readings[1], true, -1, true)
	words(Vector2(18, top - 7), title, INK, 11)
	var scale: String = number("0–%.0f", max_value)
	var width: float = ThemeDB.fallback_font.get_string_size(scale, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
	words(Vector2(size.x - 18 - width, top - 7), scale, MUTED, 11)

func _draw() -> void:
	draw_panel()
	if not is_instance_valid(interval_input) or dive_two.is_empty() or size.x < 220: return
	draw_profile()
	draw_comparison()
	if comparison_visible:
		var peak_inert: float = 3.0
		for samples: PackedVector4Array in [dive_one, surface_break, dive_two, fresh]:
			for value: Vector4 in samples: peak_inert = maxf(peak_inert, ceilf(value.y))
		var cns_max: float = maxf(dive_one[-1].z, maxf(dive_two[-1].z, fresh[-1].z))
		draw_metric(273, 1, peak_inert, "Tissue 5 inert gas (bar)")
		draw_metric(371, 2, maxf(40, ceilf(cns_max / 40) * 40), "CNS exposure (%)")
