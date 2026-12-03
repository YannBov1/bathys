class_name BathysEquipmentDiagram
extends BathysLessonDiagram

const SCENE_HEIGHT := 240.0
const FRAME := Color("102f3d")
const STEEL := Color("789da7")
const AXIS := Color("325766")
var active_grip: int = 0
var touch_index: int = -1
var grab_offset: float = 0.0

func _ready() -> void:
	super._ready()
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_ARROW
	tooltip_text = "Use number keys to select a grip, then use the arrow keys to move it."

func adapt() -> void:
	custom_minimum_size.y = 407 if comparison_visible else SCENE_HEIGHT
	queue_redraw()

func instrument_source(minimum: float, maximum: float, step_size: float, value: float) -> HSlider:
	var input := HSlider.new()
	input.min_value = minimum
	input.max_value = maximum
	input.step = step_size
	input.value = value
	input.hide()
	add_child(input)
	return input

# Each grip is placed at a fraction of its own travel segment.
func travel(_index: int) -> PackedVector2Array: return PackedVector2Array()
func grip_count() -> int: return 1
func setting(_index: int) -> float: return 0
func set_setting(_index: int, _value: float) -> void: pass

func handle(index: int) -> Vector2:
	var ends: PackedVector2Array = travel(index)
	return ends[0].lerp(ends[1], setting(index))

func hit_grip(at: Vector2) -> int:
	for i: int in grip_count():
		if at.distance_to(handle(i)) <= 23: return i
	return -1

func position_on_travel(at: Vector2) -> float:
	var ends: PackedVector2Array = travel(active_grip)
	var axis: Vector2 = ends[1] - ends[0]
	return (at - ends[0]).dot(axis) / maxf(1, axis.length_squared())

func start_drag(index: int, at: Vector2) -> void:
	active_grip = index
	grab_offset = position_on_travel(at) - setting(index)
	dragging = true
	grab_focus()
	queue_redraw()

func drag_to(at: Vector2) -> void:
	set_setting(active_grip, clampf(position_on_travel(at) - grab_offset, 0, 1))

func _notification(what: int) -> void:
	super._notification(what)
	if what in [NOTIFICATION_VISIBILITY_CHANGED, NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
		dragging = false
		touch_index = -1
	if what in [NOTIFICATION_FOCUS_ENTER, NOTIFICATION_FOCUS_EXIT]: queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var hit: int = hit_grip(event.position)
		if event.pressed and touch_index == -1 and hit >= 0:
			touch_index = event.index
			start_drag(hit, event.position)
		elif event.index == touch_index and (not event.pressed or event.canceled):
			dragging = false
			touch_index = -1
		else: return
	elif event is InputEventScreenDrag and event.index == touch_index:
		drag_to(event.position)
	elif event is InputEventMouseButton and event.device != -1 and event.button_index == MOUSE_BUTTON_LEFT:
		var hit: int = hit_grip(event.position)
		if event.pressed and hit >= 0:
			start_drag(hit, event.position)
		elif not event.pressed and dragging and touch_index == -1: dragging = false
		else: return
	elif event is InputEventMouseMotion and event.device != -1:
		var hit: int = active_grip if dragging else hit_grip(event.position)
		mouse_default_cursor_shape = Control.CURSOR_ARROW if hit < 0 else (Control.CURSOR_HSIZE if travel(hit)[0].y == travel(hit)[1].y else Control.CURSOR_VSIZE)
		if not dragging or touch_index != -1: return
		drag_to(event.position)
	elif event is InputEventKey and event.pressed:
		if event.keycode >= KEY_1 and event.keycode < KEY_1 + grip_count():
			active_grip = event.keycode - KEY_1
			queue_redraw()
		elif event.keycode in [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN]:
			var ends: PackedVector2Array = travel(active_grip)
			var delta: float = 0.04 if event.keycode in [KEY_DOWN, KEY_RIGHT] else -0.04
			if ends[1].x < ends[0].x or ends[1].y < ends[0].y: delta *= -1
			set_setting(active_grip, clampf(setting(active_grip) + delta, 0, 1))
		else: return
	else: return
	accept_event()

func draw_panel() -> void:
	draw_style_box(BathysUiStyle.box(Color("08232f"), BathysUiStyle.EDGE, 10, 0), Rect2(Vector2.ZERO, size))

func draw_grips() -> void:
	for i: int in grip_count():
		var ends: PackedVector2Array = travel(i)
		var at: Vector2 = handle(i)
		grip(at, ends[0].x == ends[1].x)
		if i == active_grip and has_focus(): draw_arc(at, 19, 0, TAU, 24, AQUA, 1.3, true)

func centered(at: Vector2, value: String, color: Color = INK, font_size: int = 12) -> void:
	var caption: String = tr(value)
	var width: float = ThemeDB.fallback_font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	words(at - Vector2(width * 0.5, 0), caption, color, font_size)

func number(format: String, value: float) -> String:
	var caption: String = format % value
	return caption.replace(".", ",") if TranslationServer.get_locale().begins_with("fr") else caption

func plot(top: float = 278) -> Rect2:
	var area := Rect2(28, top, maxf(size.x - 56, 10), 92)
	draw_rect(area, FRAME)
	for fraction: float in [0, 0.5, 1]:
		var y: float = area.position.y + fraction * area.size.y
		draw_line(Vector2(area.position.x, y), Vector2(area.end.x, y), AXIS, 1)
	return area

func plot_point(area: Rect2, x: float, y: float) -> Vector2:
	return area.position + Vector2(x, 1 - y) * area.size
