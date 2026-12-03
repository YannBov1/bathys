class_name BathysCausticsDiagram
extends BathysLessonDiagram

signal parameter_changed(key: String, value: float)
var params: Dictionary = {}
const FLOOR_SIZE: int = 512
const WHITE_CELLS: int = 208
# Eight spectral passes at this resolution cost less geometry than three at 208.
const SPECTRAL_CELLS: int = 124
const SPECTRUM := [
	Color("b188ff"), Color("587fff"), Color("41e8eb"), Color("69ef81"),
	Color("ffe264"), Color("ff9b51"), Color("ff5b59"), Color("db3d54"),
]
var floor_view: SubViewport
var bed: ColorRect
var projections: Array[MeshInstance2D] = []
var spectral_weights: Array[Vector3] = []
var held_part: String = ""
var keyboard_part: String = "wave"
var touch_index: int = -1
var drag_start := Vector2.ZERO
var initial := Vector2.ZERO

func _ready() -> void:
	super._ready()
	focus_mode = Control.FOCUS_ALL

func _notification(what: int) -> void:
	super._notification(what)
	if what in [NOTIFICATION_VISIBILITY_CHANGED, NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
		dragging = false
		touch_index = -1
		held_part = ""

func adapt() -> void:
	custom_minimum_size.y = (side_height() + 350 if size.x < 680 else 400) if comparison_visible else (400 if has_dispersion() else 360)
	if is_instance_valid(bed): bed.visible = comparison_visible
	if comparison_visible and is_visible_in_tree() and not params.is_empty():
		refresh_floor.call_deferred()
	position_floor()
	tooltip_text = "Drag the ripple, sun or lake bed. Tab focuses the scene; R selects the ripple, S the sun, D the bed; arrows adjust the selected part."
	queue_redraw()

func panel(index: int) -> Rect2:
	if not comparison_visible: return Rect2(Vector2.ZERO, size)
	if size.x < 680: return Rect2(0, side_height() if index == 1 else 0, size.x, 350 if index == 1 else side_height())
	return Rect2(index * size.x / 2, 0, size.x / 2, size.y)

func has_dispersion() -> bool: return float(params.get("dispersion", 0)) > 0
func side_height() -> float: return 400 if has_dispersion() else 300

func surface_y() -> float: return 103
func bed_y() -> float: return 172 + float(params.get("depth", 2)) * 22
func ripple_handle() -> Vector2: return Vector2(panel(0).size.x * 0.48, 72)
func sun_handle() -> Vector2: return Vector2(panel(0).size.x * 0.48 - sin(deg_to_rad(params.get("sun", 0))) * 80, 29)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and touch_index == -1:
			if not panel(0).has_point(event.position): return
			if event.position.distance_to(sun_handle()) < 28: held_part = "sun"
			elif absf(event.position.y - bed_y()) < 25: held_part = "bed"
			elif event.position.distance_to(ripple_handle()) < 28: held_part = "wave"
			else: return
			touch_index = event.index
			dragging = true
			drag_start = event.position
			initial = Vector2(params["amplitude"], params["wavelength"])
			keyboard_part = held_part
			grab_focus()
		elif not event.pressed and event.index == touch_index:
			touch_index = -1
			dragging = false
			held_part = ""
		else: return
		accept_event()
		return
	if event is InputEventScreenDrag:
		if event.index == touch_index:
			manipulate(event.position)
			accept_event()
		return
	if (event is InputEventMouseButton or event is InputEventMouseMotion) and event.device == -1: return
	if event is InputEventKey and event.pressed:
		if event.keycode in [KEY_R, KEY_S, KEY_D]:
			keyboard_part = {KEY_R: "wave", KEY_S: "sun", KEY_D: "bed"}[event.keycode]
		elif event.keycode in [KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT]:
			if keyboard_part == "sun": parameter_changed.emit("sun", float(params["sun"]) + (-2 if event.keycode in [KEY_UP, KEY_LEFT] else 2))
			elif keyboard_part == "bed": parameter_changed.emit("depth", float(params["depth"]) + (-0.1 if event.keycode in [KEY_UP, KEY_LEFT] else 0.1))
			elif event.keycode in [KEY_UP, KEY_DOWN]: parameter_changed.emit("amplitude", float(params["amplitude"]) + (0.005 if event.keycode == KEY_UP else -0.005))
			else: parameter_changed.emit("wavelength", float(params["wavelength"]) + (0.1 if event.keycode == KEY_RIGHT else -0.1))
		else: return
		accept_event()
		queue_redraw()
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			if not panel(0).has_point(event.position) or event.position.y > bed_y() + 25: return
			grab_focus()
			drag_start = event.position
			initial = Vector2(params["amplitude"], params["wavelength"])
			held_part = "sun" if event.position.distance_to(sun_handle()) < 29 else ("bed" if absf(event.position.y - bed_y()) < 25 else "wave")
			keyboard_part = held_part
		else: held_part = ""
	super._gui_input(event)

func manipulate(at: Vector2) -> void:
	if held_part == "sun": parameter_changed.emit("sun", rad_to_deg(asin(clampf((panel(0).size.x * 0.48 - at.x) / 80, -0.57, 0.57))))
	elif held_part == "bed": parameter_changed.emit("depth", (at.y - 172) / 22)
	elif held_part == "wave":
		parameter_changed.emit("amplitude", initial.x + (drag_start.y - at.y) / 450)
		parameter_changed.emit("wavelength", initial.y + (at.x - drag_start.x) / 90)

func build_floor() -> void:
	floor_view = SubViewport.new()
	floor_view.size = Vector2i(FLOOR_SIZE, FLOOR_SIZE)
	floor_view.transparent_bg = true
	floor_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(floor_view)
	var total := Vector3.ZERO
	for sample: int in SPECTRUM.size():
		var linear: Color = SPECTRUM[sample].srgb_to_linear()
		# Endpoint samples represent half an interval, and yellow is sampled
		# between green and orange at half the usual wavelength spacing.
		var interval: float = [25, 50, 50, 37.5, 25, 37.5, 50, 25][sample]
		var weight := Vector3(linear.r, linear.g, linear.b) * interval
		spectral_weights.append(weight)
		total += weight
	for sample: int in spectral_weights.size():
		spectral_weights[sample] /= total
	var spectral_grid: ArrayMesh = source_grid(SPECTRAL_CELLS)
	var white_grid: ArrayMesh = source_grid(WHITE_CELLS)
	for sample: int in SPECTRUM.size() + 1:
		var projection := MeshInstance2D.new()
		projection.mesh = white_grid if sample == SPECTRUM.size() else spectral_grid
		var shader := ShaderMaterial.new()
		shader.shader = preload("res://Shaders/CausticsProjection.gdshader")
		shader.set_shader_parameter("waves", PackedVector4Array(BathysCausticsModel.WAVES))
		shader.set_shader_parameter("target_size", float(FLOOR_SIZE))
		shader.set_shader_parameter("channel", Vector3.ONE if sample == SPECTRUM.size() else spectral_weights[sample])
		projection.material = shader
		floor_view.add_child(projection)
		projections.append(projection)
	bed = ColorRect.new()
	bed.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var display := ShaderMaterial.new()
	display.shader = preload("res://Shaders/CausticsBed.gdshader")
	display.set_shader_parameter("irradiance", floor_view.get_texture())
	bed.material = display
	add_child(bed)

func source_grid(cells: int) -> ArrayMesh:
	var vertices := PackedVector3Array()
	var indices := PackedInt32Array()
	for row: int in cells + 1:
		for column: int in cells + 1:
			vertices.append(Vector3(-5.0 + 10.0 * column / cells, -5.0 + 10.0 * row / cells, 0))
	for row: int in cells:
		for column: int in cells:
			var a: int = row * (cells + 1) + column
			var b: int = a + cells + 1
			indices.append_array(PackedInt32Array([a, a + 1, b, a + 1, b + 1, b]))
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_INDEX] = indices
	var grid := ArrayMesh.new()
	grid.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return grid

func refresh_floor() -> void:
	if not is_visible_in_tree() or not comparison_visible:
		if is_instance_valid(bed): bed.hide()
		return
	if floor_view == null:
		build_floor()
	var strength: float = params.get("dispersion", 0.0)
	(bed.material as ShaderMaterial).set_shader_parameter("dispersion_strength", strength)
	for sample: int in projections.size():
		var projection: MeshInstance2D = projections[sample]
		var white: bool = sample == SPECTRUM.size()
		projection.visible = white if strength == 0 else not white
		if not projection.visible: continue
		var shader := projection.material as ShaderMaterial
		shader.set_shader_parameter("amplitude", params["amplitude"])
		shader.set_shader_parameter("wave_number", TAU / params["wavelength"])
		shader.set_shader_parameter("phase", params["phase"])
		shader.set_shader_parameter("depth", params["depth"])
		shader.set_shader_parameter("sun", deg_to_rad(params["sun"]))
		shader.set_shader_parameter("water_index", BathysCausticsModel.INDEX if white else BathysCausticsModel.water_index(sample, strength))
	bed.show()
	position_floor()
	floor_view.render_target_update_mode = SubViewport.UPDATE_ONCE

func position_floor() -> void:
	if bed == null: return
	var area: Rect2 = panel(1)
	var side: float = maxf(0, minf(area.size.x - 40, area.size.y - 84))
	bed.size = Vector2.ONE * side
	bed.position = Vector2(area.get_center().x - side / 2, area.position.y + 44)

func _draw() -> void:
	draw_style_box(BathysUiStyle.box(Color("08232f"), BathysUiStyle.EDGE, 10, 0), Rect2(Vector2.ZERO, size))
	if params.is_empty(): return
	var area: Rect2 = panel(0)
	var scale: float = (area.size.x - 40) / 4
	var floor_y: float = bed_y()
	draw_rect(Rect2(1, surface_y(), area.size.x - 2, floor_y - surface_y()), Color("0b3747"))
	var wave := PackedVector2Array()
	for i: int in 101:
		var x: float = -2 + i * 0.04
		wave.append(Vector2(20 + i * (area.size.x - 40) / 100, surface_y() - BathysCausticsModel.height(x, 0, params["amplitude"], params["wavelength"], params["phase"]) * 100))
	draw_polyline(wave, AQUA, 2, true)
	draw_line(Vector2(15, floor_y), Vector2(area.end.x - 15, floor_y), MUTED, 2, true)
	var example := PackedFloat32Array()
	var example_entry := Vector2.ZERO
	var widest_split: float = -1
	for i: int in 29:
		var ray: Dictionary = BathysCausticsModel.trace(-2 + i / 28.0 * 4, 0, params)
		var entry: Vector3 = ray["surface"]
		var finish: Vector3 = ray["floor"]
		var a := Vector2(20 + (entry.x + 2) * scale, surface_y() - entry.y * 100)
		var b := Vector2(20 + (finish.x + 2) * scale, floor_y)
		if a.x < 1 or a.x > area.end.x - 1 or b.x < 15 or b.x > area.end.x - 15: continue
		var top := a - Vector2(sin(deg_to_rad(params["sun"])), cos(deg_to_rad(params["sun"]))) * 45
		if top.x >= 1 and top.x <= area.end.x - 1:
			draw_line(top, a, Color(1, 1, 1, 0.43), 1, true)
		draw_line(a, b, Color(1, 1, 1, 0.28), 1, true)
		if not has_dispersion():
			draw_circle(b, 2, Color(1, 1, 1, 0.66))
			continue
		var hits: PackedFloat32Array = BathysCausticsModel.spectrum_bed_x(ray, params["depth"], params["dispersion"])
		for j: int in hits.size():
			hits[j] = 20 + (hits[j] + 2) * scale
		if minf(hits[0], hits[-1]) < 15 or maxf(hits[0], hits[-1]) > area.end.x - 15: continue
		spectral_fan(a, floor_y, hits, 0.68)
		var split: float = absf(hits[-1] - hits[0])
		if split > widest_split:
			example = hits
			example_entry = a
			widest_split = split
	grip(Vector2(area.end.x - 30, floor_y), true)
	grip(ripple_handle(), true)
	grip(ripple_handle())
	draw_circle(sun_handle(), 9, AMBER)
	for i: int in 8:
		var direction := Vector2.from_angle(i * TAU / 8)
		draw_line(sun_handle() + direction * 12, sun_handle() + direction * 16, AMBER, 1.5, true)
	if not example.is_empty():
		draw_arc(example_entry, 5, 0, TAU, 20, INK, 1.2, true)
		draw_spectrum_detail(Rect2(16, floor_y + 19, area.size.x - 32, 87), example)
	if has_focus():
		var focused: Vector2 = sun_handle() if keyboard_part == "sun" else (Vector2(area.end.x - 30, floor_y) if keyboard_part == "bed" else ripple_handle())
		draw_arc(focused, 20, 0, TAU, 32, AQUA, 1, true)
	words(Vector2(16, area.end.y - 24), tr("Bed depth: %.1f m") % float(params["depth"]), INK, 12)
	if comparison_visible:
		var other: Rect2 = panel(1)
		words(other.position + Vector2(16, 27), "Light on the lake bed", INK, 13)
		words(other.position + Vector2(16, other.size.y - 18), "Bright lines = concentrated light", AQUA, 11)

func spectral_fan(entry: Vector2, floor_y: float, hits: PackedFloat32Array, opacity: float) -> void:
	for j: int in hits.size() - 1:
		if absf(hits[j + 1] - hits[j]) < 0.001: continue
		var first := Vector2(hits[j], floor_y)
		var next := Vector2(hits[j + 1], floor_y)
		draw_primitive(PackedVector2Array([entry, first, next]), PackedColorArray([
			Color(1, 1, 1, opacity * 0.33), Color(SPECTRUM[j], opacity), Color(SPECTRUM[j + 1], opacity),
		]), PackedVector2Array())
		draw_line(first, next, SPECTRUM[j].lerp(SPECTRUM[j + 1], 0.5), 2.5, true)

func draw_spectrum_detail(area: Rect2, hits: PackedFloat32Array) -> void:
	draw_style_box(BathysUiStyle.box(Color("102e3b"), BathysUiStyle.EDGE, 8, 0), area)
	words(area.position + Vector2(10, 16), "Wavelength split (magnified)", INK, 11)
	var center: float = area.get_center().x
	var entry := Vector2(center, area.position.y + 38)
	var floor_y: float = area.end.y - 21
	var midpoint: float = (hits[0] + hits[-1]) * 0.5
	var spread: float = absf(hits[-1] - hits[0])
	var zoom: float = (area.size.x - 64) / maxf(spread, 2.0)
	var detail := PackedFloat32Array()
	for hit: float in hits:
		detail.append(center + (hit - midpoint) * zoom)
	draw_line(Vector2(area.position.x + 10, entry.y), Vector2(area.end.x - 10, entry.y), AQUA.darkened(0.55), 1, true)
	draw_line(Vector2(area.position.x + 10, floor_y), Vector2(area.end.x - 10, floor_y), MUTED, 1, true)
	draw_line(entry - Vector2(0, 18), entry, Color.WHITE, 2, true)
	if spread < 0.001:
		draw_line(entry, Vector2(center, floor_y), Color.WHITE, 2, true)
		return
	spectral_fan(entry, floor_y, detail, 0.96)
	var violet_left: bool = detail[0] < detail[-1]
	var left: float = minf(detail[0], detail[-1])
	var right: float = maxf(detail[0], detail[-1])
	words(Vector2(maxf(area.position.x + 8, minf(left - 19, center - 42)), area.end.y - 7), "400 nm" if violet_left else "700 nm", SPECTRUM[0] if violet_left else SPECTRUM[-2], 11)
	words(Vector2(minf(area.end.x - 49, maxf(right - 19, center + 4)), area.end.y - 7), "700 nm" if violet_left else "400 nm", SPECTRUM[-2] if violet_left else SPECTRUM[0], 11)
