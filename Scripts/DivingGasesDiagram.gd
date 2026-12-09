extends BathysEquipmentDiagram

const STAGES := ["Breathing", "Research", "Drysuit", "Traces"]
const OPTIONS := [["Air", "Nitrox", "Trimix", "Heliox"], ["He", "H₂", "Ne", "Crude Ne"], ["Air", "Argon"], ["CO", "CO₂"]]
const MIXES := [Vector3(0.21, 0.79, 0), Vector3(0.32, 0.68, 0), Vector3(0.21, 0.44, 0.35), Vector3(0.21, 0, 0.79)]
const MIX_COLORS := [AQUA, STEEL, Color("b5a3f3")]
const MOLAR_MASS := [4.0026, 2.0159, 20.1797, 0.75 * 20.1797 + 0.25 * 4.0026]
const TRACE_PPM := [5, 400]
const DIVER := preload("res://Assets/Icons/buoyancy-diver.svg")
const CONTEXT := [
	["O₂ supports metabolism. N₂ contributes to narcosis and dissolved-gas loading.",
	 "More O₂ displaces some N₂. At the same depth, oxygen partial pressure rises.",
	 "He replaces some N₂ and lowers density. All three gases are present.",
	 "Heliox combines O₂ and He. It removes nitrogen from the breathing mixture."],
	["Helium is the light reference. High-pressure nervous syndrome can occur during very deep helium-based dives.",
	 "Very deep research dives have explored light, flammable hydrogen to address gas density and high-pressure nervous syndrome.",
	 "Neon was tested in diving research. At equal pressure it is denser than helium.",
	 "Historical crude neon was a neon–helium feedstock. This example is 75% Ne and 25% He, before any oxygen is added."],
	["Air can inflate the suit. The suit gas and breathing gas have different jobs.",
	 "Argon can inflate a drysuit through a separate supply. It conducts less heat than air. Whole-suit warmth also depends on the undergarment and conditions."],
	["Carbon monoxide can enter a fill from exhaust or compression-related contamination. It binds to haemoglobin and has no reliable smell.",
	 "Carbon dioxide can come from the fill or build up through retention or rebreathing. This view changes the pressure of CO₂ in the supplied gas."]
]
var stage: int = 0
var choices: Array[int] = [0, 0, 0, 0]
var stages: HBoxContainer
var options: HBoxContainer
var context: Label

func _ready() -> void:
	super._ready()
	depth_m = 20
	tooltip_text = "Drag the diver or use the arrow keys to change depth."
	stages = HBoxContainer.new()
	options = HBoxContainer.new()
	add_child(stages)
	add_child(options)
	for i: int in STAGES.size(): add_choice(stages, STAGES[i], choose_stage.bind(i))
	context = BathysUiStyle.wrapped("", 13, INK)
	context.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(context)
	choose_stage(0)

func add_choice(row: HBoxContainer, caption: String, action: Callable) -> void:
	var button := Button.new()
	button.text = caption
	button.tooltip_text = caption
	button.clip_text = true
	button.toggle_mode = true
	button.add_theme_font_size_override("font_size", 12)
	for state: String in ["normal", "pressed", "hover", "focus"]:
		var style := get_theme_stylebox(state, "Button").duplicate() as StyleBox
		style.content_margin_left = 3
		style.content_margin_right = 3
		button.add_theme_stylebox_override(state, style)
	button.custom_minimum_size.y = 44
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.pressed.connect(action)
	row.add_child(button)

func choose_stage(index: int) -> void:
	stage = index
	focus_mode = FOCUS_NONE if stage == 2 else FOCUS_ALL
	for child: Node in options.get_children():
		options.remove_child(child)
		child.queue_free()
	for i: int in OPTIONS[stage].size(): add_choice(options, OPTIONS[stage][i], select_option.bind(i))
	for i: int in STAGES.size(): (stages.get_child(i) as Button).set_pressed_no_signal(i == stage)
	select_option(choices[stage])

func select_option(index: int) -> void:
	choices[stage] = index
	for i: int in options.get_child_count(): (options.get_child(i) as Button).set_pressed_no_signal(i == index)
	context.text = CONTEXT[stage][index]
	adapt()

func adapt() -> void:
	if context == null: return
	var info_y: float = 300 if comparison_visible and stage != 2 else 232
	for row: HBoxContainer in [stages, options]:
		row.position = Vector2(12, 10 if row == stages else 60)
		row.size = Vector2(size.x - 24, 44)
	context.position = Vector2(16, info_y)
	context.size = Vector2(maxf(1, size.x - 32), 0)
	custom_minimum_size.y = info_y + maxf(90, context.get_minimum_size().y + 16)
	queue_redraw()

func _notification(what: int) -> void:
	super._notification(what)
	if what == NOTIFICATION_TRANSLATION_CHANGED and context != null: adapt.call_deferred()

func travel(_index: int) -> PackedVector2Array:
	return PackedVector2Array([Vector2(41, 135), Vector2(41, 252 if comparison_visible else 199)])

func hit_grip(at: Vector2) -> int:
	if stage == 2: return -1
	return 0 if at.distance_to(handle(0) + Vector2(24, 0)) < 21 else super.hit_grip(at)

func setting(_index: int) -> float: return depth_m / 40

func set_setting(_index: int, value: float) -> void:
	depth_m = roundf(value * 40)
	queue_redraw()

func pressure() -> float: return 1 + depth_m / 10

func mix_density(mix: Vector3) -> float:
	return sample_density(mix.dot(Vector3(31.9988, 28.0134, MOLAR_MASS[0])))

func sample_density(mass: float) -> float:
	return pressure() * 100 * mass / (BathysPhysics.R * 293.15)

func trace_pressure(index: int) -> float: return pressure() * TRACE_PPM[index] * 0.1

func draw_depth() -> void:
	var track: PackedVector2Array = travel(0)
	draw_rect(Rect2(15, track[0].y, 79, track[1].y - track[0].y + 12), FRAME)
	draw_line(Vector2(15, track[0].y), Vector2(94, track[0].y), AQUA, 1.5)
	draw_texture_rect(DIVER, Rect2(handle(0) + Vector2(7, -16), Vector2(34, 34)), false)
	draw_grips()
	centered(Vector2(54, track[1].y + 31), number("%.0f m", depth_m), INK, 12)

func meter(y: float, fraction: float, caption: String, tint: Color = AQUA, left: float = 112) -> void:
	var span: float = size.x - left - 17
	words(Vector2(left, y - 6), caption, INK, 11)
	draw_rect(Rect2(left, y, span, 9), FRAME)
	draw_rect(Rect2(left, y, span * clampf(fraction, 0, 1), 9), tint)

func draw_mix(index: int) -> void:
	var mix: Vector3 = MIXES[index]
	var span: float = size.x - 129
	var x: float = 112
	for i: int in 3:
		draw_rect(Rect2(x, 133, span * mix[i], 15), MIX_COLORS[i])
		x += span * mix[i]
	for i: int in 3:
		centered(Vector2(112 + span / 3 * (i + 0.5), 166), ["O₂", "N₂", "He"][i] + " %d%%" % roundi(mix[i] * 100), MIX_COLORS[i], 10)
	words(Vector2(112, 199), "pO₂  " + number("%.2f bar", pressure() * mix.x), INK, 13)
	if comparison_visible:
		var air: float = mix_density(MIXES[0])
		meter(227, mix_density(mix) / 7, tr("Mix") + "  " + number("%.2f g/L", mix_density(mix)))
		meter(266, air / 7, tr("Air") + "  " + number("%.2f g/L", air), STEEL)

func draw_research(index: int) -> void:
	words(Vector2(112, 138), "Equal pressure and temperature", INK, 11)
	words(Vector2(112, 164), tr(OPTIONS[1][index]) + "  " + number("%.2f g/L", sample_density(MOLAR_MASS[index])), AQUA, 13)
	words(Vector2(112, 190), "Gas samples · no breathing mix", MUTED, 11)
	if comparison_visible:
		meter(227, sample_density(MOLAR_MASS[index]) / 4.3, tr(OPTIONS[1][index]), AQUA)
		meter(266, sample_density(MOLAR_MASS[0]) / 4.3, "He", STEEL)

func draw_traces(index: int) -> void:
	words(Vector2(112, 138), "Fixed fraction", MUTED, 11)
	words(Vector2(112, 166), OPTIONS[3][index] + "  %d ppm" % TRACE_PPM[index], INK, 14)
	words(Vector2(112, 192), "p" + OPTIONS[3][index] + "  " + number("%.1f Pa", trace_pressure(index)), AMBER, 14)
	if comparison_visible:
		meter(227, pressure() / 5, tr("At depth") + "  " + number("%.1f Pa", trace_pressure(index)), AMBER)
		meter(266, 0.2, tr("At surface") + "  " + number("%.1f Pa", TRACE_PPM[index] * 0.1), STEEL)

func draw_suit(index: int) -> void:
	draw_texture_rect(DIVER, Rect2(20, 125, 76, 76), false)
	draw_arc(Vector2(58, 164), 42, 0, TAU, 42, AQUA, 2, true)
	words(Vector2(112, 133), "Heat conduction", INK, 11)
	var relative: float = 0.68 if index == 1 else 1.0
	meter(165, relative, tr(OPTIONS[2][index]) + "  %d%%" % roundi(relative * 100))
	if comparison_visible: meter(200, 1, tr("Air reference") + "  100%", STEEL)

func _draw() -> void:
	draw_panel()
	if size.x < 210 or context == null: return
	var index: int = choices[stage]
	if stage != 2: draw_depth()
	match stage:
		0: draw_mix(index)
		1: draw_research(index)
		2: draw_suit(index)
		3: draw_traces(index)
