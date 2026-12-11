class_name BathysCounterdiffusionDiagram
extends BathysEquipmentDiagram

const MAX_DEPTH := 50.0
const MAX_MINUTES := 20.0
const PLAY_RATE := 2.0
const RAIL_LEFT := 76.0
const RAIL_Y := 225.0
const HE_COLOR := Color("bcacf4")
const N_COLOR := Color("71e5d9")
const DIVER := preload("res://Assets/Icons/buoyancy-diver.svg")
# Mixes store oxygen and helium percentages. Nitrogen is the balance.
const PRESETS := [
	{"label": "Both warnings · 30 m", "depth": 30.0, "before": Vector2(15, 55), "after": Vector2(21, 0)},
	{"label": "Burton only · 30 m", "depth": 30.0, "before": Vector2(20, 25), "after": Vector2(21, 14)},
	{"label": "BSAC only · 50 m", "depth": 50.0, "before": Vector2(21, 14), "after": Vector2(20, 25)},
	{"label": "Neither warning · 30 m", "depth": 30.0, "before": Vector2(21, 35), "after": Vector2(32, 23)},
]
var oxygen: Array[HSlider] = []
var helium: Array[HSlider] = []
var minutes: float = 4.0
var retained: bool = true
var playing: bool = false
var paths: Button
var play_button: Button
var preset_picker: OptionButton

func _ready() -> void:
	super._ready()
	active_grip = 1
	tooltip_text = "Key 1 selects depth. Key 2 selects time. Use the arrow keys to move."
	preset_picker = OptionButton.new()
	preset_picker.accessibility_name = "Gas-switch presets"
	preset_picker.allow_reselect = true
	for preset: Dictionary in PRESETS: preset_picker.add_item(preset["label"])
	preset_picker.add_item("Custom switch")
	preset_picker.set_item_disabled(PRESETS.size(), true)
	preset_picker.item_selected.connect(apply_preset)
	preset_picker.hide()
	add_child(preset_picker)
	for i: int in 2:
		oxygen.append(instrument_source(0, 100, 1, 0))
		helium.append(instrument_source(0, 100, 1, 0))
		for input: HSlider in [oxygen[i], helium[i]]:
			input.value_changed.connect(func(_value: float) -> void: mark_custom_switch())
	paths = Button.new()
	paths.toggle_mode = true
	paths.button_pressed = true
	paths.text = "Slower helium washout"
	paths.tooltip_text = "Toggle between slower helium washout and equal exchange rates."
	paths.toggled.connect(func(enabled: bool) -> void:
		retained = enabled
		paths.text = "Slower helium washout" if retained else "Equal exchange rates"
		adapt())
	add_child(paths)
	play_button = Button.new()
	play_button.position = Vector2(12, RAIL_Y - 20)
	play_button.size = Vector2(44, 40)
	play_button.add_theme_constant_override("icon_max_width", 18)
	play_button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	play_button.pressed.connect(toggle_playback)
	add_child(play_button)
	visibility_changed.connect(func() -> void:
		if not is_visible_in_tree(): set_playing(false))
	apply_preset(0)
	minutes = 4.0
	adapt()

func apply_preset(index: int) -> void:
	if index < 0 or index >= PRESETS.size(): return
	var preset: Dictionary = PRESETS[index]
	depth_m = preset["depth"]
	for i: int in 2:
		var mix: Vector2 = preset["before" if i == 0 else "after"]
		oxygen[i].set_value_no_signal(mix.x)
		helium[i].set_value_no_signal(mix.y)
	preset_picker.select(index)
	set_playing(false)
	minutes = 0
	queue_redraw()

func mark_custom_switch() -> void:
	preset_picker.select(PRESETS.size())
	queue_redraw()

func toggle_playback() -> void:
	if minutes >= MAX_MINUTES: minutes = 0
	set_playing(not playing)
	queue_redraw()

func set_playing(enabled: bool) -> void:
	playing = enabled
	set_process(playing)
	play_button.icon = preload("res://Assets/Icons/pause.svg") if playing else preload("res://Assets/Icons/play.svg")
	play_button.tooltip_text = "Pause exchange" if playing else "Play exchange · 2 minutes per second"
	play_button.accessibility_name = tr(play_button.tooltip_text)

func _process(delta: float) -> void:
	minutes = minf(MAX_MINUTES, minutes + delta * PLAY_RATE)
	if minutes >= MAX_MINUTES: set_playing(false)
	queue_redraw()

func _notification(what: int) -> void:
	super._notification(what)
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_instance_valid(play_button):
		play_button.accessibility_name = tr(play_button.tooltip_text)

func adapt() -> void:
	custom_minimum_size.y = 492 if comparison_visible else 257
	if is_instance_valid(paths):
		paths.size = Vector2(220, 38)
		paths.position = Vector2((size.x - 220) / 2, 9)
	queue_redraw()

func gas(index: int) -> Dictionary:
	var he: float = helium[index].value / 100.0
	return {"he": he, "n2": maxf(0, 1 - oxygen[index].value / 100.0 - he)}

func pressure() -> float: return pressure_at(depth_m)

func tension(time: float) -> Vector2:
	var before: Dictionary = gas(0)
	var after: Dictionary = gas(1)
	var he_half: float = 12.0 if retained else 2.0
	return Vector2(
		lerpf(after["n2"], before["n2"], pow(0.5, time / 2.0)),
		lerpf(after["he"], before["he"], pow(0.5, time / he_half))) * pressure()

func grip_count() -> int: return 2

func travel(index: int) -> PackedVector2Array:
	if index == 0: return PackedVector2Array([Vector2(31, 73), Vector2(31, 137)])
	return PackedVector2Array([Vector2(RAIL_LEFT, RAIL_Y), Vector2(size.x - 20, RAIL_Y)])

func setting(index: int) -> float:
	return depth_m / MAX_DEPTH if index == 0 else minutes / MAX_MINUTES

func set_setting(index: int, value: float) -> void:
	if index == 0:
		var depth: float = roundf(value * MAX_DEPTH)
		if depth != depth_m:
			depth_m = depth
			mark_custom_switch()
	else:
		if playing: set_playing(false)
		minutes = roundf(value * MAX_MINUTES * 10) / 10
	queue_redraw()

func hit_grip(at: Vector2) -> int:
	if at.x >= RAIL_LEFT - 8 and absf(at.y - RAIL_Y) <= 15: return 1
	if comparison_visible and graph_area().has_point(at): return 1
	if at.distance_to(handle(0) + Vector2(23, 0)) < 23: return 0
	return super.hit_grip(at)

func start_drag(index: int, at: Vector2) -> void:
	if index == 1: set_setting(1, clampf(inverse_lerp(RAIL_LEFT, size.x - 20, at.x), 0, 1))
	super.start_drag(index, at)

func draw_exchange(state: Vector2) -> void:
	var left: float = 98
	var span: float = size.x - left - 16
	var center: float = left + span * 0.5
	var before: Vector2 = tension(0)
	var after: Dictionary = gas(1)
	var sum: float = state.x + state.y
	var diver: Vector2 = handle(0)
	draw_rect(Rect2(14, 73, 61, 73), FRAME)
	draw_line(Vector2(14, 73), Vector2(75, 73), AQUA, 1.5)
	draw_texture_rect(DIVER, Rect2(diver + Vector2(7, -15), Vector2(31, 31)), false)
	centered(Vector2(46, 164), number("%.0f m", depth_m), INK, 11)
	centered(Vector2(center, 67), tr("Ambient %s") % number("%.2f bar", pressure()), INK, 11)
	var box := Rect2(center - 40, 78, 80, 53)
	draw_style_box(BathysUiStyle.box(FRAME, STEEL, 7, 0), box)
	centered(Vector2(center, 100), "Tissue", INK, 11)
	centered(Vector2(center, 118), number("%.2f bar", sum), AMBER if sum > pressure() else INK, 12)
	var left_edge: float = box.position.x - 4
	var right_edge: float = box.end.x + 4
	var y: float = 103
	draw_flow(Vector2(left, y), Vector2(left_edge, y), after["n2"] * pressure() - state.x, N_COLOR)
	draw_flow(Vector2(size.x - 18, y), Vector2(right_edge, y), after["he"] * pressure() - state.y, HE_COLOR)
	centered(Vector2((left + left_edge) / 2, 89), "N₂", N_COLOR, 12)
	centered(Vector2((size.x - 18 + right_edge) / 2, 89), "He", HE_COLOR, 12)
	var status: String = "Tissue sum exceeds ambient" if sum > pressure() + 0.001 else ("Tissue sum rises after the switch" if sum > before.x + before.y + 0.001 else "Watch the gases exchange")
	centered(Vector2(center, 154), status, AMBER if sum > pressure() else MUTED, 10)

func draw_flow(outside: Vector2, inside: Vector2, difference: float, tint: Color) -> void:
	if absf(difference) < 0.005:
		draw_dashed_line(outside, inside, Color(tint, 0.35), 1, 4)
	else:
		arrow(outside if difference > 0 else inside, inside if difference > 0 else outside, tint, 1.5 + minf(2.5, absf(difference)))

func graph_area() -> Rect2: return Rect2(RAIL_LEFT, 282, size.x - RAIL_LEFT - 20, 105)

func draw_curves() -> void:
	var area: Rect2 = graph_area()
	var scale: float = pressure() * 1.65
	draw_rect(area, FRAME)
	centered(Vector2(size.x * 0.5, 270), "Dissolved-gas tensions", INK, 12)
	var ambient_y: float = area.end.y - area.size.y * pressure() / scale
	draw_dashed_line(Vector2(area.position.x, ambient_y), Vector2(area.end.x, ambient_y), AMBER, 1, 5, true, true)
	var nitrogen := PackedVector2Array()
	var helium_curve := PackedVector2Array()
	var total := PackedVector2Array()
	for i: int in 81:
		var fraction: float = i / 80.0
		var state: Vector2 = tension(fraction * MAX_MINUTES)
		nitrogen.append(plot_point(area, fraction, state.x / scale))
		helium_curve.append(plot_point(area, fraction, state.y / scale))
		total.append(plot_point(area, fraction, (state.x + state.y) / scale))
	draw_polyline(nitrogen, N_COLOR, 2, true)
	draw_polyline(helium_curve, HE_COLOR, 2, true)
	draw_polyline(total, INK, 2, true)
	var marker_x: float = handle(1).x
	draw_line(Vector2(marker_x, area.position.y), Vector2(marker_x, area.end.y), MUTED, 1)
	for i: int in 4:
		centered(Vector2(area.position.x + (i + 0.5) * area.size.x / 4, 405), ["N₂", "He", "Total", "Ambient"][i], [N_COLOR, HE_COLOR, INK, AMBER][i], 11)

func draw_properties() -> void:
	# Coefficients used by Doolette and Mitchell in their aqueous inner-ear model.
	for i: int in 2:
		var width: float = (size.x - 52) / 2
		var x: float = 20 + i * (width + 12)
		centered(Vector2(x + width / 2, 431), ["Diffusivity", "Solubility"][i], INK, 11)
		var lengths: Vector2 = [Vector2(1.3 / 3.94, 1), Vector2(1, 0.01 / 0.015)][i]
		draw_rect(Rect2(x, 440, width * lengths.x, 7), N_COLOR)
		draw_rect(Rect2(x, 451, width * lengths.y, 7), HE_COLOR)
	centered(Vector2(size.x / 2, 479), "Aqueous-model coefficients · relative bars", MUTED, 10)

func _draw() -> void:
	draw_panel()
	if oxygen.size() != 2 or size.x < 220: return
	draw_exchange(tension(minutes))
	var check: Dictionary = BathysCounterdiffusion.evaluate(gas(0), gas(1), pressure())
	centered(Vector2(size.x / 2, 181), BathysCounterdiffusion.burton_label(check), AMBER if check["burton_exceeded"] else MUTED, 11)
	centered(Vector2(size.x / 2, 199), BathysCounterdiffusion.bsac_label(check), AMBER if check["bsac_exceeded"] else MUTED, 11)
	var rail: PackedVector2Array = travel(1)
	draw_line(rail[0], rail[1], STEEL, 2)
	draw_grips()
	centered(Vector2((rail[0].x + rail[1].x) / 2, 248), number("%.1f min", minutes), INK, 11)
	if comparison_visible:
		draw_curves()
		draw_properties()
