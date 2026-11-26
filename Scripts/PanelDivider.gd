class_name BathysPanelDivider
extends Control

signal drag_started(position: Vector2)
signal dragged(position: Vector2)
signal toggle_requested
signal nudged(distance: float)

var horizontal: bool = false:
	set(value):
		horizontal = value
		update_handle()
var collapsed: bool = false:
	set(value):
		collapsed = value
		update_handle()
var caption: String = ""
var icon: Texture2D
var open_hint: String = ""
var press_position := Vector2.ZERO
var moved: bool = false

func update_handle() -> void:
	mouse_default_cursor_shape = Control.CURSOR_VSIZE if horizontal else Control.CURSOR_HSIZE
	accessibility_name = tr(caption)
	tooltip_text = open_hint if collapsed else "Drag to resize; drag to the outer edge to collapse. Double-click or press Enter to restore/collapse."
	queue_redraw()

var active: bool = false
var hovered: bool = false
var touch_index: int = -1

func _ready() -> void:
	focus_mode = Control.FOCUS_ALL
	mouse_filter = Control.MOUSE_FILTER_STOP
	update_handle()
	mouse_entered.connect(func() -> void: hovered = true; queue_redraw())
	mouse_exited.connect(func() -> void: hovered = false; queue_redraw())
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)
	resized.connect(queue_redraw)

func _draw() -> void:
	var color := Color("72e9dd") if hovered or active or has_focus() else Color("28515b")
	if collapsed:
		draw_tab(color)
		return
	if horizontal:
		draw_line(Vector2(8, size.y / 2), Vector2(size.x - 8, size.y / 2), color, 1)
	else:
		draw_line(Vector2(size.x / 2, 8), Vector2(size.x / 2, size.y - 8), color, 1)

func draw_tab(border: Color) -> void:
	draw_style_box(BathysUiStyle.box(BathysUiStyle.PANEL if hovered or has_focus() else Color(0.047, 0.161, 0.208, 0.88), border, 7, 0), Rect2(Vector2.ZERO, size))
	var icon_size := Vector2(20, 20)
	draw_texture_rect(icon, Rect2((size - icon_size) / 2, icon_size), false)

func begin_drag(at: Vector2) -> void:
	active = true
	moved = false
	press_position = at
	grab_focus()
	drag_started.emit(at)

func move_drag(at: Vector2) -> void:
	if not moved and at.distance_to(press_position) < 5:
		return
	moved = true
	dragged.emit(at)

func end_drag(at: Vector2, cancelled: bool = false) -> void:
	var open_tab: bool = active and collapsed and not moved and not cancelled and at.distance_to(press_position) < 5
	active = false
	if open_tab:
		toggle_requested.emit()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and touch_index == -1:
			if event.double_tap and not collapsed:
				toggle_requested.emit()
			else:
				touch_index = event.index
				begin_drag(get_global_transform() * event.position)
		elif not event.pressed and event.index == touch_index:
			touch_index = -1
			end_drag(get_global_transform() * event.position, event.canceled)
		queue_redraw()
		accept_event()
		return
	if event is InputEventScreenDrag:
		if active and event.index == touch_index: move_drag(get_global_transform() * event.position)
		accept_event()
		return
	if (event is InputEventMouseButton or event is InputEventMouseMotion) and event.device == -1:
		accept_event()
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed and event.double_click and not collapsed:
			active = false
			toggle_requested.emit()
		elif event.pressed:
			begin_drag(event.global_position)
		else:
			end_drag(event.global_position)
		queue_redraw()
		accept_event()
	elif event is InputEventMouseMotion and active:
		move_drag(event.global_position)
		accept_event()
	elif event is InputEventKey and event.pressed:
		if event.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
			toggle_requested.emit()
			accept_event()
		elif event.keycode in [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN]:
			nudged.emit(-24.0 if event.keycode in [KEY_LEFT, KEY_UP] else 24.0)
			accept_event()

func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		accessibility_name = tr(caption)
		queue_redraw()
	if what in [NOTIFICATION_VISIBILITY_CHANGED, NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
		active = false
		touch_index = -1
		queue_redraw()
