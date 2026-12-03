class_name BathysVenturiDiagram
extends BathysLessonDiagram

const MIN_RADIUS: float = 0.45
const INLET_SPEED: float = 0.6
const INLET_PRESSURE: float = 8.0
const PIPE_Y: float = 158.0
const PIPE_RADIUS: float = 42.0
var throat_ratio: float = 0.59
var touch_index: int = -1
var drag_offset: float = 0.0
var particles := PackedVector2Array()
var pause: Button

func _ready() -> void:
	super._ready()
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_ARROW
	pause = Button.new()
	pause.icon = preload("res://Assets/Icons/pause.svg")
	pause.tooltip_text = "Pause flow"
	pause.toggle_mode = true
	pause.custom_minimum_size = Vector2(38, 36)
	pause.toggled.connect(func(paused: bool) -> void:
		pause.icon = preload("res://Assets/Icons/play.svg") if paused else preload("res://Assets/Icons/pause.svg")
		pause.tooltip_text = "Animate flow" if paused else "Pause flow")
	add_child(pause)
	for i: int in 33:
		particles.append(Vector2(i / 33.0, sin(i * 2.39996) * 0.8))
	adapt()

func adapt() -> void:
	custom_minimum_size.y = 376 if comparison_visible else 239
	tooltip_text = "Focus the pipe and press Up or Down to resize the throat."
	if is_instance_valid(pause):
		pause.position = Vector2(size.x - 51, 12)
		pause.size = pause.custom_minimum_size
	queue_redraw()

func radius_ratio(at: float) -> float:
	return lerpf(throat_ratio, 1.0, smoothstep(0.075, 0.31, absf(at - 0.5)))

static func flow_speed(radius: float) -> float:
	return INLET_SPEED / (radius * radius)

static func static_pressure(speed: float) -> float:
	# Bernoulli, at equal elevation, with 1000 kg/m³ water. Output in kPa.
	return INLET_PRESSURE + 0.5 * (INLET_SPEED * INLET_SPEED - speed * speed)

func handle() -> Vector2:
	return Vector2(size.x * 0.5, PIPE_Y + PIPE_RADIUS * throat_ratio + 12)

func _notification(what: int) -> void:
	super._notification(what)
	if what in [NOTIFICATION_VISIBILITY_CHANGED, NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
		dragging = false
		touch_index = -1
	if what in [NOTIFICATION_FOCUS_ENTER, NOTIFICATION_FOCUS_EXIT]: queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and touch_index == -1 and event.position.distance_to(handle()) <= 24:
			touch_index = event.index
			begin_drag(event.position)
		elif event.index == touch_index and (not event.pressed or event.canceled):
			dragging = false
			touch_index = -1
		else: return
	elif event is InputEventScreenDrag and event.index == touch_index:
		manipulate(event.position)
	elif event is InputEventMouseButton and event.device != -1 and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed and event.position.distance_to(handle()) <= 24:
			begin_drag(event.position)
		elif not event.pressed and dragging and touch_index == -1:
			dragging = false
		else: return
	elif event is InputEventMouseMotion and event.device != -1:
		mouse_default_cursor_shape = Control.CURSOR_VSIZE if dragging or event.position.distance_to(handle()) <= 24 else Control.CURSOR_ARROW
		if not dragging or touch_index != -1: return
		manipulate(event.position)
	elif event is InputEventKey and event.pressed and event.keycode in [KEY_UP, KEY_DOWN]:
		set_throat(throat_ratio + (0.03 if event.keycode == KEY_DOWN else -0.03))
	else: return
	accept_event()

func begin_drag(at: Vector2) -> void:
	grab_focus()
	dragging = true
	drag_offset = at.y - handle().y

func manipulate(at: Vector2) -> void:
	set_throat((at.y - drag_offset - PIPE_Y - 12) / PIPE_RADIUS)

func set_throat(value: float) -> void:
	throat_ratio = clampf(value, MIN_RADIUS, 1.0)
	queue_redraw()

func _process(delta: float) -> void:
	if not is_visible_in_tree() or pause.button_pressed: return
	for i: int in particles.size():
		var particle: Vector2 = particles[i]
		var speed: float = flow_speed(radius_ratio(particle.x))
		particle.x = fposmod(particle.x + speed * minf(delta, 0.05) / 3.5, 1.0)
		particles[i] = particle
	queue_redraw()

func pipe_x(at: float) -> float:
	return lerpf(18, size.x - 18, at)

func manometer(at: float, pressure: float) -> void:
	var x: float = pipe_x(at)
	var bottom: float = PIPE_Y - PIPE_RADIUS * radius_ratio(at)
	var level: float = 105.0 - pressure * 7.0
	draw_rect(Rect2(x - 7, 37, 14, bottom - 37), Color("12323f"))
	draw_rect(Rect2(x - 5, level, 10, bottom - level + 1), AQUA.darkened(0.23))
	for offset: float in [-7, 7]:
		draw_line(Vector2(x + offset, 37), Vector2(x + offset, bottom), MUTED, 1.5, true)
	draw_line(Vector2(x - 5, level), Vector2(x + 5, level), AQUA, 2, true)
	var value: String = tr("%.1f kPa") % pressure
	if TranslationServer.get_locale().begins_with("fr"): value = value.replace(".", ",")
	words(Vector2(x - ThemeDB.fallback_font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x * 0.5, 28), value, AQUA, 12)

func draw_profiles() -> void:
	var area := Rect2(18, 264, size.x - 36, 75)
	draw_rect(area, Color("0b3440"))
	for fraction: float in [0.0, 0.5, 1.0]:
		var y: float = area.position.y + area.size.y * fraction
		draw_line(Vector2(area.position.x, y), Vector2(area.end.x, y), Color("24505c"), 1)
	var pressure := PackedVector2Array()
	var speed := PackedVector2Array()
	for i: int in 81:
		var at: float = i / 80.0
		var v: float = flow_speed(radius_ratio(at))
		pressure.append(Vector2(pipe_x(at), area.end.y - static_pressure(v) / 10.0 * area.size.y))
		speed.append(Vector2(pipe_x(at), area.end.y - v / 3.5 * area.size.y))
	draw_polyline(pressure, AQUA, 2, true)
	draw_polyline(speed, AMBER, 2, true)
	words(Vector2(18, 255), "Static pressure", AQUA, 12)
	var caption: String = tr("Flow speed")
	var caption_width: float = ThemeDB.fallback_font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
	words(Vector2(size.x - 18 - caption_width, 255), caption, AMBER, 12)
	words(Vector2(18, 357), "Along the pipe", MUTED, 11)

func _draw() -> void:
	draw_style_box(BathysUiStyle.box(Color("08232f"), BathysUiStyle.EDGE, 10, 0), Rect2(Vector2.ZERO, size))
	if size.x < 140: return
	var top := PackedVector2Array()
	var bottom := PackedVector2Array()
	for i: int in 81:
		var at: float = i / 80.0
		var radius: float = PIPE_RADIUS * radius_ratio(at)
		top.append(Vector2(pipe_x(at), PIPE_Y - radius))
		bottom.append(Vector2(pipe_x(at), PIPE_Y + radius))
	var pipe: PackedVector2Array = top.duplicate()
	for i: int in range(bottom.size() - 1, -1, -1): pipe.append(bottom[i])
	draw_colored_polygon(pipe, Color("124b5d"))
	draw_polyline(top, MUTED, 2, true)
	draw_polyline(bottom, MUTED, 2, true)
	for particle: Vector2 in particles:
		var ratio: float = radius_ratio(particle.x)
		var point := Vector2(pipe_x(particle.x), PIPE_Y + particle.y * PIPE_RADIUS * ratio)
		var tail_x: float = maxf(18.0, point.x - 3.5 * flow_speed(ratio))
		draw_line(Vector2(tail_x, point.y), point, AMBER, 2, true)
		draw_circle(point, 1.6, AMBER, true, -1, true)
	manometer(0.11, INLET_PRESSURE)
	manometer(0.5, static_pressure(flow_speed(throat_ratio)))
	grip(handle(), true)
	if has_focus(): draw_arc(handle(), 20, 0, TAU, 24, AQUA, 1.3, true)
	if comparison_visible: draw_profiles()
