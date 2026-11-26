class_name BathysCausticsDiagram
extends BathysLessonDiagram

signal parameter_changed(key: String, value: float)
var params: Dictionary = {}
var floor_texture: ImageTexture
var field := PackedFloat64Array()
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
	custom_minimum_size.y = (640 if size.x < 680 else 360) if comparison_visible else 360
	tooltip_text = "Drag the ripple, sun or lake bed. Tab focuses the scene; R selects the ripple, S the sun, D the bed; arrows adjust the selected part."
	queue_redraw()

func panel(index: int) -> Rect2:
	if not comparison_visible: return Rect2(Vector2.ZERO, size)
	if size.x < 680: return Rect2(0, index * 320, size.x, 320)
	return Rect2(index * size.x / 2, 0, size.x / 2, size.y)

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

func refresh_floor() -> void:
	field = BathysCausticsModel.irradiance(params)
	var picture := Image.create(72, 72, false, Image.FORMAT_RGB8)
	for y: int in 72:
		for x: int in 72:
			var intensity: float = field[y * 72 + x]
			var display: float = 1 - exp(-0.45 * intensity)
			picture.set_pixel(x, y, Color(0.015 + 0.3 * display, 0.05 + 0.9 * display, 0.08 + 0.92 * display))
	if floor_texture == null: floor_texture = ImageTexture.create_from_image(picture)
	else: floor_texture.update(picture)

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
	for i: int in 29:
		var ray: Dictionary = BathysCausticsModel.trace(-2 + i / 28.0 * 4, 0, params)
		var entry: Vector3 = ray["surface"]
		var finish: Vector3 = ray["floor"]
		var a := Vector2(20 + (entry.x + 2) * scale, surface_y() - entry.y * 100)
		var b := Vector2(20 + (finish.x + 2) * scale, floor_y)
		if b.x < 15 or b.x > area.end.x - 15: continue
		var top := a - Vector2(sin(deg_to_rad(params["sun"])), cos(deg_to_rad(params["sun"]))) * 45
		draw_line(top, a, Color(1, 0.77, 0.42, 0.38), 1, true)
		draw_line(a, b, Color(1, 0.85, 0.56, 0.43), 1.4, true)
		draw_circle(b, 3, Color(1, 0.88, 0.59, 0.7))
	draw_line(Vector2(15, floor_y), Vector2(area.end.x - 15, floor_y), MUTED, 2, true)
	grip(Vector2(area.end.x - 30, floor_y), true)
	grip(ripple_handle(), true)
	grip(ripple_handle())
	draw_circle(sun_handle(), 9, AMBER)
	for i: int in 8:
		var direction := Vector2.from_angle(i * TAU / 8)
		draw_line(sun_handle() + direction * 12, sun_handle() + direction * 16, AMBER, 1.5, true)
	if has_focus():
		var focused: Vector2 = sun_handle() if keyboard_part == "sun" else (Vector2(area.end.x - 30, floor_y) if keyboard_part == "bed" else ripple_handle())
		draw_arc(focused, 20, 0, TAU, 32, AQUA, 1, true)
	words(Vector2(16, area.end.y - 24), tr("Bed depth: %.1f m") % float(params["depth"]), INK, 12)
	if comparison_visible and floor_texture != null:
		var other: Rect2 = panel(1)
		words(other.position + Vector2(16, 27), "Light on the lake bed", INK, 13)
		var box := Rect2(other.position + Vector2(20, 48), other.size - Vector2(40, 90))
		draw_texture_rect(floor_texture, box, false)
		draw_dashed_line(Vector2(box.position.x, box.get_center().y), Vector2(box.end.x, box.get_center().y), Color(1, 1, 1, 0.3), 1, 5)
		words(other.position + Vector2(16, other.size.y - 18), "Bright patches = more rays per area", AQUA, 11)
