extends BathysMetricGraph

const Story := preload("res://Scripts/PoiScenario.gd")
var limit: float = 0.0
var turn_time: float = 0.0
var outbound: Array[Dictionary] = []
var returns: Array = []
var perspective: int = 0
var finger: int = -1

func _ready() -> void:
	super._ready()
	custom_minimum_size.y = 82
	tooltip_text = "Scrub the scenario timeline. Use Left and Right to move 10 seconds."

func playback_duration() -> float: return limit

func point(area: Rect2, time_s: float, gas: float) -> Vector2:
	return area.position + Vector2(time_s / limit * area.size.x, (1 - gas / 100) * area.size.y)

func trace(area: Rect2, track: Array[Dictionary], tint: Color, dashed: bool = false) -> void:
	for i: int in range(1, track.size()):
		var a: Vector2 = point(area, track[i - 1]["timeS"], (track[i - 1]["gas"] as Vector2)[perspective])
		var b: Vector2 = point(area, track[i]["timeS"], (track[i]["gas"] as Vector2)[perspective])
		if dashed: draw_dashed_line(a, b, tint, 2, 6, true, true)
		else: draw_line(a, b, tint, 2.5, true)
	var last: Dictionary = track[-1]
	draw_circle(point(area, last["timeS"], (last["gas"] as Vector2)[perspective]), 3.5, tint, true, -1, true)

func sample_marker(area: Rect2, track: Array[Dictionary], tint: Color) -> void:
	if current_time > float(track[-1]["timeS"]): return
	var gas: Vector2 = Story.sample_track(track, current_time)["gas"]
	draw_circle(point(area, current_time, gas[perspective]), 4, tint, true, -1, true)

func caption(at: Vector2, text: String, color: Color = BathysUiStyle.MUTED) -> void:
	draw_string(ThemeDB.fallback_font, at, tr(text), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, color)

func _draw() -> void:
	draw_style_box(BathysUiStyle.box(Color("0b2632"), BathysUiStyle.EDGE, 8, 0), Rect2(Vector2.ZERO, size))
	if limit <= 0: return
	var area: Rect2 = plot_rect()
	var turn: float = point(area, turn_time, 50).x
	var cursor: float = point(area, current_time, 50).x
	if returns.is_empty():
		draw_line(Vector2(area.position.x, area.get_center().y), Vector2(area.end.x, area.get_center().y), BathysUiStyle.EDGE, 3, true)
		draw_line(Vector2(area.position.x, area.get_center().y), Vector2(cursor, area.get_center().y), BathysUiStyle.AQUA, 3, true)
		draw_circle(Vector2(cursor, area.get_center().y), 5, BathysUiStyle.TEXT, true, -1, true)
		caption(Vector2(14, 17), "Outbound timeline")
		caption(Vector2(area.end.x - 56, size.y - 8), "Decision")
	else:
		for gas: float in [100, 50, 0]:
			var y: float = point(area, 0, gas).y
			draw_line(Vector2(area.position.x, y), Vector2(area.end.x, y), BathysUiStyle.EDGE, 1)
			caption(Vector2(8, y + 4), "%d%%" % gas)
		trace(area, outbound, BathysUiStyle.MUTED)
		trace(area, returns[0], Story.COLORS[0])
		trace(area, returns[1], Story.COLORS[1], true)
		draw_line(Vector2(turn, area.position.y), Vector2(turn, area.end.y), BathysUiStyle.MUTED)
		draw_line(Vector2(cursor, area.position.y - 4), Vector2(cursor, area.end.y + 4), BathysUiStyle.TEXT, 1.5, true)
		if current_time <= turn_time: sample_marker(area, outbound, BathysUiStyle.MUTED)
		else:
			sample_marker(area, returns[0], Story.COLORS[0])
			sample_marker(area, returns[1], Story.COLORS[1])
		caption(Vector2(14, 17), tr("Gas remaining · %s") % tr(["Camille", "Alex"][perspective]))
		caption(Vector2(maxf(area.position.x, turn - 21), size.y - 8), "Decision")
	caption(Vector2(area.position.x - 8, size.y - 8), "0 min")
	if not returns.is_empty(): caption(Vector2(area.end.x - 31, size.y - 8), "%d min" % roundi(limit / 60))
	if has_focus(): draw_style_box(BathysUiStyle.box(Color(0, 0, 0, 0), BathysUiStyle.AQUA, 8, 0), Rect2(Vector2.ZERO, size))

func _gui_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode in [KEY_HOME, KEY_END]:
		seek_requested.emit(0.0 if event.keycode == KEY_HOME else limit)
		accept_event()
	elif event is InputEventScreenTouch:
		if event.pressed and finger < 0:
			finger = event.index
			grab_focus()
			seek_at(event.position.x)
		elif event.index == finger: finger = -1
		accept_event()
	elif event is InputEventScreenDrag and event.index == finger:
		seek_at(event.position.x)
		accept_event()
	elif (event is InputEventMouseButton or event is InputEventMouseMotion) and event.device == -1:
		accept_event()
	else: super._gui_input(event)

func _notification(what: int) -> void:
	super._notification(what)
	if what in [NOTIFICATION_VISIBILITY_CHANGED, NOTIFICATION_WM_WINDOW_FOCUS_OUT]: finger = -1
	if what in [NOTIFICATION_FOCUS_ENTER, NOTIFICATION_FOCUS_EXIT]: queue_redraw()
