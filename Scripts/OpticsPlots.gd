class_name BathysOpticsPlots
extends BathysLessonDiagram

signal probe_changed(value: float)
signal baseline_changed(value: float)
var torch_drag: bool = false
var torch_selected: bool = false
var torch_pick_offset: float = 0.0

signal range_changed(value: float)
var stage: int = 0
var probe_touched: bool = false
var engine: BathysUnderwaterOptics
var params: Dictionary = {}
var result: Dictionary = {}
var curves: Array[Vector3] = []
var ray_phase: float = 0

func _process(delta: float) -> void:
	if stage == 0 and is_visible_in_tree():
		ray_phase = fposmod(ray_phase + delta * 0.25, 1)
		queue_redraw()
const VIOLET := Color("b5a3f3")
const RED := Color("f18e87")

func _ready() -> void:
	super._ready()
	focus_mode = FOCUS_ALL

func adapt() -> void:
	custom_minimum_size.y = (330 if bool(params.get("torch", false)) else (250 if comparison_visible else 200)) if stage == 0 else (600 if comparison_visible and size.x < 660 else 350)
	mouse_default_cursor_shape = Control.CURSOR_DRAG
	tooltip_text = "Drag the fish for depth and distance; drag the torch vertically for its offset" if stage == 0 else "Drag the spectral plot to select a wavelength" if stage == 1 else "Drag the model plot to change viewing distance"
	queue_redraw()

func _draw() -> void:
	draw_style_box(BathysUiStyle.box(Color("08232f"), BathysUiStyle.EDGE, 10, 0), Rect2(Vector2.ZERO, size))
	if params.is_empty() or result.is_empty(): return
	match stage:
		0: geometry()
		1:
			spectra()
			if comparison_visible: phase_plot()
		2:
			coefficients()
			if comparison_visible: components()

func panel(index: int) -> Rect2:
	if not comparison_visible: return Rect2(Vector2.ZERO, size)
	if size.x < 660: return Rect2(0, index * 300, size.x, 300)
	return Rect2(index * size.x * 0.5, 0, size.x * 0.5, size.y)

func plot(index: int) -> Rect2:
	var area: Rect2 = panel(index)
	return Rect2(area.position + Vector2(47, 51), area.size - Vector2(72, 111))

func depth_span() -> float:
	return size.y - (200 if bool(params.get("torch", false)) else 112)

func torch_position() -> Vector2:
	var y: float = 62 + float(params.get("depth", 10)) / 30 * depth_span()
	# A screen-space rail stays underwater and leaves the full physical offset editable.
	return Vector2(42, maxf(67, y) + 24 + float(params.get("baseline", 0.5)) * 32)

func _gui_input(event: InputEvent) -> void:
	if stage == 0 and event is InputEventKey and event.pressed:
		if event.keycode == KEY_T and bool(params.get("torch", false)): torch_selected = not torch_selected
		elif event.keycode in [KEY_UP, KEY_DOWN] and torch_selected and bool(params.get("torch", false)):
			baseline_changed.emit(clampf(float(params["baseline"]) + (-0.05 if event.keycode == KEY_UP else 0.05), 0, 1.5))
		elif event.keycode in [KEY_UP, KEY_DOWN]: depth_changed.emit(clampf(float(params["depth"]) + (-0.1 if event.keycode == KEY_UP else 0.1), 0, 30))
		elif event.keycode in [KEY_LEFT, KEY_RIGHT]: range_changed.emit(clampf(float(params["range"]) + (-0.1 if event.keycode == KEY_LEFT else 0.1), 0.2, 15))
		else: return
		accept_event()
		queue_redraw()
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			torch_drag = stage == 0 and bool(params.get("torch", false)) and event.position.distance_to(torch_position()) < 40
			torch_selected = torch_drag
			grab_focus()
			if torch_drag: torch_pick_offset = event.position.y - torch_position().y
		super._gui_input(event)
		if not event.pressed: torch_drag = false
	else: super._gui_input(event)

func manipulate(at: Vector2) -> void:
	if stage == 0:
		if torch_drag:
			var y: float = 62 + float(params["depth"]) / 30 * depth_span()
			baseline_changed.emit(clampf((at.y - torch_pick_offset - maxf(67, y) - 24) / 32, 0, 1.5))
			return
		range_changed.emit(clampf((at.x - 85) / maxf(1, size.x - 145) * 15, 0.2, 15))
		depth_changed.emit(clampf((at.y - 62) / depth_span() * 30, 0, 30))
		return
	if not plot(0).grow(10).has_point(at): return
	var p: Rect2 = plot(0)
	var f: float = clampf((at.x - p.position.x) / p.size.x, 0, 1)
	if stage == 1:
		probe_touched = true
		probe_changed.emit(400 + f * 300)
	else: range_changed.emit(clampf(f * 15, 0.2, 15))

func axes(rect: Rect2, xmin: float, xmax: float, ymin: float, ymax: float, unit: String) -> void:
	for i: int in 3:
		var f: float = i / 2.0
		var y: float = rect.end.y - rect.size.y * f
		draw_line(Vector2(rect.position.x, y), Vector2(rect.end.x, y), Color(0.4, 0.65, 0.7, 0.16))
		words(Vector2(rect.position.x - 34, y + 4), "%.2f" % lerpf(ymin, ymax, f), MUTED, 10)
		words(Vector2(rect.position.x + rect.size.x * f - 7, rect.end.y + 20), "%.0f" % lerpf(xmin, xmax, f), MUTED, 10)
	draw_line(rect.position, Vector2(rect.position.x, rect.end.y), MUTED)
	draw_line(Vector2(rect.position.x, rect.end.y), rect.end, MUTED)
	words(rect.position + Vector2(-30, -12), unit, MUTED, 10)

func geometry() -> void:
	draw_rect(Rect2(1, 40, size.x - 2, size.y - 41), Color("0b3747"))
	draw_line(Vector2(1, 40), Vector2(size.x - 1, 40), AQUA, 2)
	var y: float = 62 + float(params["depth"]) / 30 * depth_span()
	var camera := Vector2(42, y)
	var target := Vector2(85 + float(params["range"]) / 15 * (size.x - 145), y)
	draw_texture_rect(preload("res://Assets/Icons/lesson-eye.svg"), Rect2(camera - Vector2(19, 15), Vector2(38, 30)), false)
	if result.has("scene_rays"):
		var rays: Dictionary = result["scene_rays"]
		draw_light_path(Vector2(target.x, 43), target - Vector2(0, 20), rays["ambient"], float(params["depth"]), false)
		draw_light_path(target - Vector2(22, 0), camera + Vector2(20, 0), rays["reflected"], float(params["range"]), true)
		var tint: Color = ray_colour(rays["reflected"][0])
		draw_texture_rect(preload("res://Assets/Icons/lesson-fish-white.svg"), Rect2(target - Vector2(22, 18), Vector2(44, 36)), false, Color(0.6, 0.8, 0.8, 0.3))
		draw_texture_rect(preload("res://Assets/Icons/lesson-fish-white.svg"), Rect2(target - Vector2(20, 16), Vector2(40, 32)), false, tint)
	grip(target + Vector2(0, 29))
	words(Vector2(16, 25), tr("Depth: %.1f m") % float(params["depth"]), AMBER, 12)
	words(Vector2(maxf(100, size.x - 155), 25), tr("View: %.1f m") % float(params["range"]), AQUA, 12)
	for depth: int in [0, 15, 30]:
		var level: float = 62 + depth / 30.0 * depth_span()
		words(Vector2(size.x - 38, level + 4), "%d m" % depth, MUTED, 10)
	words(Vector2(16, size.y - 12), "× absorbed     ↗ scattered", MUTED, 11)
	if bool(params["torch"]):
		var lamp: Vector2 = torch_position()
		draw_dashed_line(camera + Vector2(0, 14), lamp - Vector2(0, 13), MUTED, 1, 3)
		grip(lamp + Vector2(24, 0), true)
		if torch_selected and has_focus(): draw_arc(lamp, 20, 0, TAU, 32, AMBER, 1.5, true)
		words(lamp + Vector2(35, 4), "%.2f m" % float(params["baseline"]), AMBER, 10)
		draw_texture_rect(preload("res://Assets/Icons/lesson-torch.svg"), Rect2(lamp - Vector2(16, 12), Vector2(32, 24)), false)
		if result.has("scene_rays"):
			draw_light_path(lamp + Vector2(18, 0), target - Vector2(20, 3), result["scene_rays"]["torch"], sqrt(pow(float(params["range"]), 2) + pow(float(params["baseline"]), 2)), true)

func spectra() -> void:
	var rect: Rect2 = plot(0)
	words(panel(0).position + Vector2(16, 25), "Spectral water properties", INK, 13)
	var profile: Dictionary = engine.water(params)
	var maximum: float = 0.1
	for i: int in engine.wavelengths.size(): maximum = maxf(maximum, float(profile["a"][i]) + float(profile["b"][i]))
	maximum *= 1.08
	axes(rect, 400, 700, 0, maximum, "m⁻¹")
	for key: String in ["a", "b", "c", "kd"]:
		var points := PackedVector2Array()
		for i: int in engine.wavelengths.size():
			var value: float = float(profile["a"][i]) + float(profile["b"][i]) if key == "c" else float(profile[key][i])
			points.append(Vector2(rect.position.x + rect.size.x * i / (engine.wavelengths.size() - 1), rect.end.y - rect.size.y * value / maximum))
		draw_polyline(points, {"a": AMBER, "b": VIOLET, "c": AQUA, "kd": MUTED}[key], 2, true)
	var x: float = rect.position.x + rect.size.x * (float(params["probe"]) - 400) / 300
	draw_dashed_line(Vector2(x, rect.position.y), Vector2(x, rect.end.y), INK, 1, 4)
	words(Vector2(rect.position.x, rect.end.y + 40), "Wavelength · nm", MUTED, 11)
	if probe_touched and not comparison_visible:
		var index: int = clampi(roundi((float(params["probe"]) - 400) / 5), 0, 60)
		words(Vector2(clampf(x - 18, rect.position.x, rect.end.x - 45), rect.position.y - 8), "%.0f nm" % float(params["probe"]), INK, 10)
		var labels: Array[String] = ["a %.3f", "b %.3f", "c %.3f", "Kd %.3f"]
		var values: Array = [profile["a"][index], profile["b"][index], float(profile["a"][index]) + float(profile["b"][index]), profile["kd"][index]]
		for i: int in 4: words(Vector2(rect.position.x + i * rect.size.x / 4, rect.end.y + 56), labels[i] % float(values[i]), [AMBER, VIOLET, AQUA, MUTED][i], 10)
	else: words(Vector2(rect.position.x, rect.end.y + 56), "c = a + b; Kd is a different quantity", MUTED, 10)

func phase_plot() -> void:
	var rect: Rect2 = plot(1)
	words(panel(1).position + Vector2(16, 25), "HG phase function · logarithmic scale", INK, 12)
	axes(rect, 0, 180, -3, 3, "log₁₀ p")
	var points := PackedVector2Array()
	for i: int in 181:
		var value: float = log(BathysUnderwaterOptics.phase_hg(cos(deg_to_rad(i)), params["g"])) / log(10)
		points.append(Vector2(rect.position.x + rect.size.x * i / 180, rect.end.y - rect.size.y * (value + 3) / 6))
	draw_polyline(points, AMBER, 2, true)
	var cone_width: float = rect.size.x * float(params["cone"]) / 180
	draw_rect(Rect2(rect.position, Vector2(cone_width, rect.size.y)), Color(0.44, 0.9, 0.85, 0.12))
	words(Vector2(rect.position.x, rect.end.y + 40), "0° forward · 180° backward", MUTED, 11)
	words(Vector2(rect.position.x, rect.end.y + 56), "Chosen surrogate, not a measured Jerlov phase", MUTED, 10)

func coefficients() -> void:
	var rect: Rect2 = plot(0)
	words(panel(0).position + Vector2(16, 25), "Effective Y coefficients / range", INK, 12)
	var maximum: float = 0.1
	for point: Vector3 in curves: maximum = maxf(maximum, maxf(point.x, maxf(point.y, point.z)))
	maximum *= 1.08
	axes(rect, 0, 15, 0, maximum, "m⁻¹")
	for channel: int in 3:
		var line := PackedVector2Array()
		for i: int in curves.size():
			var distance: float = 0.2 + 14.8 * i / (curves.size() - 1)
			line.append(Vector2(rect.position.x + rect.size.x * distance / 15, rect.end.y - rect.size.y * curves[i][channel] / maximum))
		draw_polyline(line, [INK, RED, AQUA][channel], 2, true)
	var x: float = rect.position.x + rect.size.x * float(params["range"]) / 15
	draw_dashed_line(Vector2(x, rect.position.y), Vector2(x, rect.end.y), MUTED, 1, 4)
	words(Vector2(rect.position.x, rect.end.y + 40), "Viewing distance · m", MUTED, 11)
	words(Vector2(rect.position.x, rect.end.y + 56), "Ambient-only, linear CIE Y; not camera RGB fits", MUTED, 10)

func components() -> void:
	var area: Rect2 = panel(1)
	words(area.position + Vector2(16, 25), "White-target signal budget", INK, 12)
	var forward: float = result["forward_share"]
	var back: float = result["veil_share"]
	var shares: Array[float] = [maxf(0, 1 - forward - back), forward, back]
	var x: float = area.position.x + 35
	var y: float = area.position.y + 74
	var width: float = area.size.x - 70
	for i: int in 3:
		var w: float = width * shares[i]
		if w > 0: draw_rect(Rect2(x, y, w, 44), [AQUA, AMBER, VIOLET][i])
		x += w
		words(area.position + Vector2(25, 150 + i * 28), tr(["Direct: %.1f%%", "Forward halo: %.1f%%", "Backscatter: %.1f%%"][i]) % (shares[i] * 100), [AQUA, AMBER, VIOLET][i], 13)
	words(area.position + Vector2(16, area.size.y - 25), "Light fractions, not visibility probabilities", MUTED, 11)


func ray_colour(rgb: Vector3) -> Color:
	var exposure: float = pow(2, float(params.get("exposure", 0)))
	# Fixed exposure preserves loss of brightness; no per-ray colour normalization.
	return Color(maxf(0, rgb.x) * exposure, maxf(0, rgb.y) * exposure, maxf(0, rgb.z) * exposure).linear_to_srgb().clamp()

func draw_light_path(start: Vector2, end: Vector2, samples: PackedVector3Array, metres: float, scatter: bool) -> void:
	if start.distance_to(end) < 6 or samples.is_empty(): return
	var tangent: Vector2 = (end - start).normalized()
	var normal := Vector2(-tangent.y, tangent.x)
	var profile: Dictionary = engine.water(params)
	var scattering: float = 1 - exp(-float(profile["b"][30]) * metres)
	var absorption: float = 1 - exp(-float(profile["a"][50]) * metres)
	for i: int in samples.size() - 1:
		var f: float = float(i) / (samples.size() - 1)
		var next: float = float(i + 1) / (samples.size() - 1)
		var colour: Color = ray_colour(samples[i])
		draw_line(start.lerp(end, f), start.lerp(end, next), Color(colour, 0.09), 10, true)
		draw_line(start.lerp(end, f), start.lerp(end, next), Color(colour, 0.9), 3, true)
	for i: int in 3:
		var f: float = 0.22 + i * 0.23
		var at: Vector2 = start.lerp(end, f)
		var colour: Color = ray_colour(samples[roundi(f * (samples.size() - 1))])
		if scatter:
			var spread: float = lerpf(1.1, 0.2, float(params["g"]))
			var direction: Vector2 = tangent.rotated(spread * (-1 if i % 2 == 0 else 1))
			var branch_end: Vector2 = at + direction * (28 + 45 * scattering)
			draw_line(at, branch_end, Color(colour, scattering * 0.5), 1.5, true)
			draw_circle(at, 2.3, Color(INK, scattering * 0.65))
		# A terminating side packet distinguishes removal from a direction change.
		var absorbed: Vector2 = at + normal * (8 + i % 2 * 5)
		draw_line(at, absorbed, Color(colour, absorption * 0.4), 1, true)
		draw_line(absorbed - Vector2(3, 3), absorbed + Vector2(3, 3), Color(AMBER, absorption * 0.75), 1, true)
		draw_line(absorbed + Vector2(-3, 3), absorbed + Vector2(3, -3), Color(AMBER, absorption * 0.75), 1, true)
	var fraction: float = fposmod(ray_phase, 1)
	var packet: Color = ray_colour(samples[roundi(fraction * (samples.size() - 1))])
	draw_circle(start.lerp(end, fraction), 3.2, packet)
	# Pale incident paths converging on the eye depict veiling light, independently
	# of the fish colour. Their strength follows the image model's backscatter.
	if scatter and start.x > end.x:
		var veil: Color = ray_colour(result["back"])
		for side: float in [-1, 1]:
			var point: Vector2 = start.lerp(end, 0.55) + normal * side * 24
			draw_line(point, end, Color(veil, 0.4), 1, true)
