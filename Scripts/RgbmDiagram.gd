extends BathysEquipmentDiagram

# The manual gives the count and endpoints. Intermediate half-times are examples.
const HALVES := [2.5, 5.0, 10.0, 20.0, 40.0, 80.0, 160.0, 320.0, 480.0]
const PREVIOUS := [Vector2(0, 0), Vector2(2, 24), Vector2(17, 24), Vector2(21, 0)]
const HISTORY := ["First dive", "Same day", "Next day"]
const SF := ["SF0", "SF1", "SF2"]
const CROSSING_TOLERANCE := 0.02
const DESCENT := 2.0
const ASCENT_RATE := 6.0
const SCALE_DEPTH := 40.0
const RAIL_Y := 163.0
const REFERENCE := Color("d4a9ea")
const EXCEEDED := Color("ff9e9b")

var history: int = 0
var safety: int = 0
var deep_stop: bool = true
var bottom_depth: float = 24
var bottom_minutes: float = 15
var stop_depth: float = 12
var stop_minutes: float = 2
var minute: float = 20
var time_scale: float = 40
var playing: bool = false
var start_tissues := PackedFloat64Array()
var history_buttons: Array[Button] = []
var safety_buttons: Array[Button] = []
var stop_button: Button
var play_button: Button
var oxygen: HSlider
var cylinder: BathysLessonGasMixture
var direct_profile: Array[Vector2] = []
var paused_profile: Array[Vector2] = []
var reference_trace := PackedVector2Array()
var direct_crosses: bool = false
var selected_crosses: bool = false
var start_pointer := Vector2.ZERO
var start_values := Vector2.ZERO

func _ready() -> void:
	super._ready()
	active_grip = 2
	tooltip_text = "Keys 1 and 2 edit the profile. Key 3 selects the playhead. Space plays or pauses."
	oxygen = instrument_source(21, 50, 1, 21)
	oxygen.value_changed.connect(func(_value: float) -> void: rebuild())
	cylinder = BathysLessonGasMixture.new()
	cylinder.bind(oxygen)
	cylinder.custom_minimum_size.x = 98
	add_child(cylinder)
	for i: int in HISTORY.size(): history_buttons.append(make_toggle(HISTORY[i], choose_history.bind(i)))
	for i: int in SF.size(): safety_buttons.append(make_toggle(SF[i], choose_safety.bind(i)))
	stop_button = make_toggle("Deep stop", choose_stop)
	stop_button.set_pressed_no_signal(true)
	play_button = make_toggle("", toggle_playback)
	play_button.toggle_mode = false
	visibility_changed.connect(func() -> void:
		if not is_visible_in_tree():
			playing = false
			update_play_button())
	update_play_button()
	choose_history(0)
	choose_safety(0)
	adapt()

func make_toggle(caption: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = caption
	button.tooltip_text = caption
	button.toggle_mode = true
	button.clip_text = true
	button.add_theme_constant_override("icon_max_width", 18)
	button.pressed.connect(action)
	add_child(button)
	return button

func adapt() -> void:
	custom_minimum_size.y = 546 if comparison_visible else 406
	if not is_instance_valid(play_button): return
	cylinder.position = Vector2(size.x - 112, 32)
	cylinder.size = Vector2(98, 176)
	play_button.position = Vector2(15, 8)
	play_button.size = Vector2(42, 33)
	var span: float = minf(384, size.x - 24)
	var left: float = (size.x - span) / 2.0
	for i: int in HISTORY.size():
		history_buttons[i].position = Vector2(left + i * span / 3.0, 258)
		history_buttons[i].size = Vector2(span / 3.0 - 4, 41)
	var stop_width: float = 140 if size.x >= 290 else 109
	stop_button.icon = preload("res://Assets/Icons/event-clock.svg") if size.x >= 290 else null
	var chip: float = (span - stop_width) / 3.0
	for i: int in SF.size():
		safety_buttons[i].position = Vector2(left + i * chip, 305)
		safety_buttons[i].size = Vector2(chip - 4, 41)
	stop_button.position = Vector2(left + span - stop_width, 305)
	stop_button.size = Vector2(stop_width - 4, 41)
	queue_redraw()

func choose_history(index: int) -> void:
	if history != index: seek(0)
	history = index
	for i: int in history_buttons.size(): history_buttons[i].set_pressed_no_signal(i == index)
	start_tissues.resize(HALVES.size())
	start_tissues.fill(inspired(0, 0.79))
	if history > 0:
		start_tissues = segment(at_time(start_tissues, PREVIOUS, 21, 0.79), 0, 0, 60, 0.79)
		if history == 2:
			start_tissues = segment(at_time(start_tissues, PREVIOUS, 21, 0.79), 0, 0, 720, 0.79)
	rebuild()

func choose_safety(index: int) -> void:
	safety = index
	for i: int in safety_buttons.size(): safety_buttons[i].set_pressed_no_signal(i == index)
	queue_redraw()

func choose_stop() -> void:
	deep_stop = stop_button.button_pressed
	if not deep_stop and active_grip == 1: active_grip = 2
	rebuild()
	seek(paused_profile[3].x + stop_minutes * 0.5)

static func inspired(depth: float, nitrogen: float) -> float:
	return (1 + depth / 10.0 - BathysPhysics.WATER_VAPOUR_BAR) * nitrogen

static func segment(initial: PackedFloat64Array, from_depth: float, to_depth: float, minutes: float, nitrogen: float) -> PackedFloat64Array:
	if minutes <= 0: return initial
	var result := PackedFloat64Array()
	var start: float = inspired(from_depth, nitrogen)
	var seconds: float = minutes * 60
	var rate: float = (inspired(to_depth, nitrogen) - start) / seconds
	for i: int in HALVES.size():
		result.append(BathysTissue.schreiner(initial[i], start, rate, HALVES[i] * 60, seconds))
	return result

static func depth_at(profile: Array, time: float) -> float:
	for i: int in range(1, profile.size()):
		var end: Vector2 = profile[i]
		var start: Vector2 = profile[i - 1]
		if time <= end.x: return lerpf(start.y, end.y, clampf(inverse_lerp(start.x, end.x, time), 0, 1))
	return 0

static func at_time(initial: PackedFloat64Array, profile: Array, time: float, nitrogen: float) -> PackedFloat64Array:
	var state: PackedFloat64Array = initial
	for i: int in range(1, profile.size()):
		var end: Vector2 = profile[i]
		var start: Vector2 = profile[i - 1]
		if time <= end.x: return segment(state, start.y, depth_at(profile, time), time - start.x, nitrogen)
		state = segment(state, start.y, end.y, end.x - start.x, nitrogen)
	return segment(state, 0, 0, time - profile[-1].x, nitrogen)

func active_profile() -> Array[Vector2]: return paused_profile if deep_stop else direct_profile

func rebuild() -> void:
	var turn: float = DESCENT + bottom_minutes
	var pause_start: float = turn + (bottom_depth - stop_depth) / ASCENT_RATE
	direct_profile = [Vector2.ZERO, Vector2(DESCENT, bottom_depth), Vector2(turn, bottom_depth),
		Vector2(turn + bottom_depth / ASCENT_RATE, 0)]
	paused_profile = [direct_profile[0], direct_profile[1], direct_profile[2], Vector2(pause_start, stop_depth),
		Vector2(pause_start + stop_minutes, stop_depth), Vector2(direct_profile[-1].x + stop_minutes, 0)]
	if not dragging: update_time_scale()
	minute = minf(minute, active_profile()[-1].x)
	var gas: Dictionary = {"n2": 1 - oxygen.value / 100.0, "he": 0.0}
	var initial := BathysTissue.new()
	if history > 0:
		advance_reference_history(initial, 60)
		if history == 2: advance_reference_history(initial, 720)
	var direct: PackedVector2Array = make_reference(initial, direct_profile, gas)
	direct_crosses = crosses_ceiling(direct_profile, direct)
	reference_trace = make_reference(initial, paused_profile, gas) if deep_stop else direct
	selected_crosses = crosses_ceiling(paused_profile, reference_trace) if deep_stop else direct_crosses
	queue_redraw()

static func crosses_ceiling(profile: Array[Vector2], ceiling: PackedVector2Array) -> bool:
	for at: Vector2 in ceiling:
		if at.y > depth_at(profile, at.x) + CROSSING_TOLERANCE: return true
	return false

func advance_reference_history(model: BathysTissue, surface_minutes: float) -> void:
	for i: int in range(1, PREVIOUS.size()):
		model.advance(1 + PREVIOUS[i].y / 10, (PREVIOUS[i].x - PREVIOUS[i - 1].x) * 60, {})
	model.advance(1, surface_minutes * 60, {})

func make_reference(initial: BathysTissue, profile: Array[Vector2], gas: Dictionary) -> PackedVector2Array:
	var model: BathysTissue = initial.clone()
	var values := PackedVector2Array([Vector2(0, (model.ceiling(1.0)[0] - 1.0) * 10)])
	for i: int in range(1, profile.size()):
		var start: Vector2 = profile[i - 1]
		var end: Vector2 = profile[i]
		var steps: int = ceili((end.x - start.x) * 4)
		for j: int in range(1, steps + 1):
			var sample: Vector2 = start.lerp(end, float(j) / steps)
			model.advance(1 + sample.y / 10, (sample.x - values[-1].x) * 60, gas)
			values.append(Vector2(sample.x, (model.ceiling(1.0)[0] - 1.0) * 10))
	return values

func update_time_scale() -> void:
	time_scale = maxf(40, ceilf((paused_profile[-1].x + 4) / 10) * 10)

func allowance() -> float:
	# Drawing widths, independent of the numerical Bühlmann reference.
	return 1.0 - (0.15 if history > 0 else 0.0) - 0.12 * safety

func profile_area() -> Rect2: return Rect2(42, 50, maxf(90, size.x - 169), 97)

func profile_point(at: Vector2) -> Vector2:
	var area: Rect2 = profile_area()
	return area.position + area.size * Vector2(at.x / time_scale, at.y / SCALE_DEPTH)

func travel(index: int) -> PackedVector2Array:
	var area: Rect2 = profile_area()
	return PackedVector2Array([Vector2(area.position.x, RAIL_Y), Vector2(area.end.x, RAIL_Y)]) if index == 2 else PackedVector2Array([Vector2.ZERO, Vector2.RIGHT])

func setting(_index: int) -> float: return minute / time_scale

func set_setting(_index: int, value: float) -> void:
	seek(roundf(value * time_scale * 10) / 10.0)

func seek(time: float) -> void:
	playing = false
	minute = clampf(time, 0, active_profile()[-1].x)
	update_play_button()
	queue_redraw()

func grip_count() -> int: return 3

func handle(index: int) -> Vector2:
	if index == 2: return super.handle(index)
	return profile_point(direct_profile[2] if index == 0 else paused_profile[4])

func hit_grip(at: Vector2) -> int:
	if absf(at.y - RAIL_Y) <= 14 and profile_area().grow(8).has_point(Vector2(at.x, 100)): return 2
	var closest: int = -1
	var distance: float = 19
	for i: int in (2 if deep_stop else 1):
		var candidate: float = at.distance_to(handle(i))
		if candidate < distance:
			closest = i
			distance = candidate
	if closest >= 0: return closest
	return 2 if profile_area().has_point(at) else -1

func start_drag(index: int, at: Vector2) -> void:
	start_pointer = at
	start_values = Vector2(bottom_minutes, bottom_depth) if index == 0 else Vector2(stop_minutes, stop_depth)
	if index == 2:
		set_setting(2, (at.x - profile_area().position.x) / profile_area().size.x)
	super.start_drag(index, at)
	grab_offset = 0

func drag_to(at: Vector2) -> void:
	if active_grip == 2:
		super.drag_to(at)
		return
	var delta: Vector2 = (at - start_pointer) / profile_area().size * Vector2(time_scale, SCALE_DEPTH)
	if active_grip == 1: delta.x += delta.y / ASCENT_RATE
	edit_profile(active_grip, start_values + delta)

func edit_profile(index: int, values: Vector2) -> void:
	if index == 0:
		var duration: float = clampf(roundf(values.x), 2, 65)
		var depth: float = clampf(roundf(values.y), 8, SCALE_DEPTH)
		if duration == bottom_minutes and depth == bottom_depth: return
		bottom_minutes = duration
		bottom_depth = depth
		stop_depth = minf(stop_depth, bottom_depth - 3)
	else:
		var duration: float = clampf(roundf(values.x), 1, 8)
		var depth: float = clampf(roundf(values.y), 3, bottom_depth - 3)
		if duration == stop_minutes and depth == stop_depth: return
		stop_minutes = duration
		stop_depth = depth
	rebuild()
	seek(direct_profile[2].x if index == 0 else paused_profile[4].x)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		if event.keycode == KEY_SPACE:
			toggle_playback()
			accept_event()
			return
		if event.keycode == KEY_2 and not deep_stop:
			accept_event()
			return
		if active_grip < 2 and event.keycode in [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN]:
			var delta: Vector2 = {KEY_LEFT: Vector2.LEFT, KEY_RIGHT: Vector2.RIGHT, KEY_UP: Vector2.UP, KEY_DOWN: Vector2.DOWN}[event.keycode]
			var values := Vector2(bottom_minutes, bottom_depth) if active_grip == 0 else Vector2(stop_minutes, stop_depth)
			edit_profile(active_grip, values + delta)
			accept_event()
			return
	var was_dragging: bool = dragging
	super._gui_input(event)
	if was_dragging and not dragging:
		update_time_scale()
		queue_redraw()

func toggle_playback() -> void:
	if minute >= active_profile()[-1].x: minute = 0
	playing = not playing
	update_play_button()

func update_play_button() -> void:
	play_button.icon = preload("res://Assets/Icons/pause.svg") if playing else preload("res://Assets/Icons/play.svg")
	play_button.tooltip_text = "Pause profile" if playing else "Play profile · 2 dive minutes per second"
	play_button.accessibility_name = tr(play_button.tooltip_text)

func _process(delta: float) -> void:
	if not playing or not is_visible_in_tree(): return
	minute = minf(minute + delta * 2, active_profile()[-1].x)
	if minute >= active_profile()[-1].x:
		playing = false
		update_play_button()
	queue_redraw()

func draw_track(profile: Array[Vector2], tint: Color, dashed: bool) -> void:
	for i: int in range(1, profile.size()):
		var a: Vector2 = profile_point(profile[i - 1])
		var b: Vector2 = profile_point(profile[i])
		if dashed: draw_dashed_line(a, b, tint, 1.2, 5, true, true)
		else: draw_line(a, b, tint, 2.5, true)

func reference_ceiling_at(time: float) -> float:
	for i: int in range(1, reference_trace.size()):
		var a: Vector2 = reference_trace[i - 1]
		var b: Vector2 = reference_trace[i]
		if time <= b.x: return lerpf(a.y, b.y, inverse_lerp(a.x, b.x, time))
	return reference_trace[-1].y

func draw_profile(depth: float) -> void:
	var area: Rect2 = profile_area()
	centered(Vector2(area.get_center().x + 12, 30), "Dive profile", INK, 12)
	centered(Vector2(size.x - 63, 25), "Breathing gas", INK, 12)
	draw_rect(area, FRAME)
	for mark: int in [0, 20, 40]:
		var y: float = profile_point(Vector2(0, mark)).y
		draw_line(Vector2(area.position.x, y), Vector2(area.end.x, y), AXIS)
		words(Vector2(11, y + 4), "%d m" % mark, MUTED, 10)
	var ceiling := PackedVector2Array()
	for at: Vector2 in reference_trace: ceiling.append(profile_point(at))
	if ceiling.size() > 1: draw_polyline(ceiling, REFERENCE, 2, true)
	draw_track(direct_profile if deep_stop else paused_profile, STEEL, true)
	draw_track(active_profile(), AQUA, false)
	if deep_stop: draw_line(profile_point(paused_profile[3]), handle(1), AQUA, 4, true)
	for i: int in (2 if deep_stop else 1):
		var spot: Vector2 = handle(i)
		draw_circle(spot, 6, FRAME, true, -1, true)
		draw_arc(spot, 6, 0, TAU, 24, AMBER if i == 0 else AQUA, 2, true)
		draw_line(spot + Vector2(8, 0), spot + Vector2(13, 0), INK)
		draw_line(spot + Vector2(0, 8), spot + Vector2(0, 13), INK)
		if has_focus() and active_grip == i: draw_arc(spot, 16, 0, TAU, 24, AQUA, 1, true)
	var cursor: Vector2 = profile_point(Vector2(minute, depth))
	var rail: Vector2 = handle(2)
	draw_line(Vector2(area.position.x, RAIL_Y), Vector2(profile_point(active_profile()[-1]).x, RAIL_Y), STEEL, 2)
	draw_dashed_line(Vector2(rail.x, area.position.y), rail, INK, 1, 4)
	var ceiling_crossed: bool = depth + CROSSING_TOLERANCE < reference_ceiling_at(minute)
	draw_circle(cursor, 4, EXCEEDED if ceiling_crossed else INK, true, -1, true)
	draw_circle(rail, 5, INK, true, -1, true)
	centered(Vector2(area.position.x, 181), "0", MUTED, 10)
	centered(Vector2(area.end.x, 181), number("%.0f min", time_scale), MUTED, 10)
	centered(Vector2(area.get_center().x, 198), number("%.1f min", minute) + "  ·  " + number("%.1f m", depth), INK, 11)
	centered(Vector2(size.x * (0.27 if deep_stop else 0.5), 215), number("%.0f m", bottom_depth) + "  /  " + number("%.0f min", bottom_minutes), AMBER, 11)
	if deep_stop: centered(Vector2(size.x * 0.73, 215), number("%.0f m", stop_depth) + "  /  " + number("%.0f min", stop_minutes), AQUA, 11)
	centered(Vector2(size.x / 2, 228), "Bühlmann reference ceiling · GF 100/100", REFERENCE, 12)
	if deep_stop:
		centered(Vector2(size.x * 0.27, 246), "Direct: crosses" if direct_crosses else "Direct: clears", EXCEEDED if direct_crosses else MUTED, 11)
		centered(Vector2(size.x * 0.73, 246), "Pause: crosses" if selected_crosses else "Pause: clears", EXCEEDED if selected_crosses else MUTED, 11)
	else:
		centered(Vector2(size.x / 2, 246), "Direct ascent crosses the ceiling" if direct_crosses else "Direct ascent stays below the ceiling", EXCEEDED if direct_crosses else MUTED, 11)

func draw_allowance() -> void:
	centered(Vector2(size.x / 2, 368), "RGBM-style gradient allowance · illustrative", INK, 11)
	var span: float = size.x - 38
	draw_rect(Rect2(19, 375, span, 9), FRAME)
	draw_rect(Rect2(19, 375, span * allowance(), 9), AQUA)
	draw_line(Vector2(size.x - 19, 373), Vector2(size.x - 19, 386), STEEL, 2)
	var history_caption: String = ["Equilibrated start", "One dive · 1 h at surface", "Two dives · 12 h at surface"][history]
	centered(Vector2(size.x / 2, 399), history_caption, MUTED, 11)

func draw_transfer(at: Vector2, uptake: float) -> void:
	if absf(uptake) < 0.005:
		draw_line(at - Vector2(3, 0), at + Vector2(3, 0), MUTED, 1.5, true)
		return
	var direction: float = -1 if uptake > 0 else 1
	var tip: Vector2 = at + Vector2(0, direction * 5)
	var tint: Color = AQUA if uptake > 0 else AMBER
	draw_line(at - Vector2(0, direction * 4), tip, tint, 1.5, true)
	draw_polyline(PackedVector2Array([tip + Vector2(-3, -direction * 3), tip, tip + Vector2(3, -direction * 3)]), tint, 1.5, true)

func draw_tissues(state: PackedFloat64Array, depth: float, nitrogen: float) -> void:
	var area := Rect2(19, 434, size.x - 38, 61)
	var column: float = area.size.x / HALVES.size()
	var width: float = minf(column * 0.63, 30)
	var inspired_now: float = inspired(depth, nitrogen)
	var scale: float = inspired(SCALE_DEPTH, 0.79)
	var equilibrium: float = area.end.y - inspired_now / scale * area.size.y
	draw_rect(area, FRAME)
	centered(Vector2(size.x / 2, 425), "Dissolved nitrogen · 9 compartments", INK)
	for i: int in HALVES.size():
		var x: float = area.position.x + (i + 0.5) * column
		var height: float = state[i] / scale * area.size.y
		draw_rect(Rect2(x - width / 2, area.end.y - height, width, height), Color("377c86"))
		draw_transfer(Vector2(x, 443), inspired_now - state[i])
		centered(Vector2(x, 508), number("%.1f" if i == 0 else "%.0f", HALVES[i]), INK, 10)
	draw_dashed_line(Vector2(area.position.x, equilibrium), Vector2(area.end.x, equilibrium), INK, 1, 6, true, true)
	centered(Vector2(size.x / 2, 524), "Half-time (min) · arrows show gas exchange", MUTED, 10)
	centered(Vector2(size.x / 2, 538), "Dashes: inspired N₂", MUTED, 10)

func _draw() -> void:
	draw_panel()
	if size.x < 220 or start_tissues.is_empty(): return
	var profile: Array[Vector2] = active_profile()
	var depth: float = depth_at(profile, minute)
	draw_profile(depth)
	draw_allowance()
	var nitrogen: float = 1 - oxygen.value / 100.0
	if comparison_visible: draw_tissues(at_time(start_tissues, profile, minute, nitrogen), depth, nitrogen)
