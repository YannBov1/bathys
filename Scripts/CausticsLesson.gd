class_name BathysCausticsLesson
extends VBoxContainer

var params: Dictionary = {"amplitude": 0.08, "wavelength": 1.2, "depth": 2.5, "sun": 0.0, "phase": 0.0}
var diagram: BathysCausticsDiagram
var play_button: Button
var flat_button: Button
var explanation: Label
var assumptions: Label
var formula: Label
var measurements: Label
var elapsed: float = 0
var playing: bool = true
var floor_dirty: bool = true

func _ready() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 9)
	var row := HFlowContainer.new()
	add_child(row)
	play_button = Button.new()
	play_button.icon = preload("res://Assets/Icons/pause.svg")
	play_button.tooltip_text = "Pause waves"
	play_button.custom_minimum_size = Vector2(40, 34)
	play_button.pressed.connect(func() -> void:
		playing = not playing
		play_button.icon = load("res://Assets/Icons/pause.svg" if playing else "res://Assets/Icons/play.svg")
		play_button.tooltip_text = "Pause waves" if playing else "Animate waves")
	row.add_child(play_button)
	flat_button = Button.new()
	flat_button.icon = preload("res://Assets/Icons/law-caustics.svg")
	flat_button.tooltip_text = "Compare a flat surface with ripples"
	flat_button.custom_minimum_size = Vector2(40, 34)
	flat_button.pressed.connect(func() -> void: params["amplitude"] = 0.08 if float(params["amplitude"]) < 0.001 else 0.0; refresh())
	row.add_child(flat_button)
	diagram = BathysCausticsDiagram.new()
	diagram.parameter_changed.connect(change_parameter)
	add_child(diagram)
	measurements = BathysUiStyle.wrapped("", 12, BathysUiStyle.AQUA)
	add_child(measurements)
	formula = BathysUiStyle.wrapped("n₁ sin θ₁ = n₂ sin θ₂\n\nI ≈ incident ray power / illuminated area", 14, BathysUiStyle.AQUA)
	add_child(formula)
	explanation = BathysUiStyle.wrapped("A ripple changes the local surface normal. Refraction redirects neighbouring rays into some regions and away from others. Where rays crowd together the lake bed is brighter; light is redistributed, not created. Drag the ripple vertically for height and horizontally for spacing; move the lake bed or sun. The floor view uses the full two-dimensional wave surface; the side view projects a strip of those rays.", 12)
	add_child(explanation)
	assumptions = BathysUiStyle.wrapped("Geometrical optics in clear, uniform water: n = 1.333, collimated sunlight, a prescribed sum of smooth waves and a flat receiving bed. Equal-power rays launch from a horizontal air plane and refract through the local normal. The floor is a finite ray-density estimate with a fixed smoothing footprint and compressed display brightness. Fresnel reflection, absorption, scattering, diffraction, finite solar-disc blur and real wave dynamics are omitted. The animation moves the prescribed wave pattern; no hydrodynamics or dive-plan data are used.", 11)
	add_child(assumptions)
	refresh()

func change_parameter(key: String, value: float) -> void:
	var limits: Dictionary = {"amplitude": Vector2(0, 0.1), "wavelength": Vector2(1, 3), "depth": Vector2(0.5, 4), "sun": Vector2(-35, 35)}
	var bounds: Vector2 = limits[key]
	params[key] = clampf(value, bounds.x, bounds.y)
	refresh()

func _process(delta: float) -> void:
	if not is_visible_in_tree(): return
	elapsed += delta
	var animated: bool = playing and not diagram.dragging and float(params["amplitude"]) > 1e-10
	if animated: params["phase"] += delta * 0.6
	if elapsed < 0.18 and diagram.floor_texture != null: return
	elapsed = 0
	if not animated and not floor_dirty: return
	diagram.params = params.duplicate()
	diagram.refresh_floor()
	diagram.queue_redraw()
	floor_dirty = false

func refresh() -> void:
	if not is_instance_valid(diagram): return
	diagram.params = params.duplicate()
	measurements.text = tr("Ripple %.1f cm · spacing %.2f m · sun %.0f°") % [float(params["amplitude"]) * 100, params["wavelength"], params["sun"]]
	floor_dirty = true
	diagram.queue_redraw()
