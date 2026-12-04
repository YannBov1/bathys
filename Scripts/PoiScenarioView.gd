class_name BathysPoiScenarioView
extends VBoxContainer

const Story := preload("res://Scripts/PoiScenario.gd")
const Timeline := preload("res://Scripts/ScenarioTimeline.gd")
const PLAY := preload("res://Assets/Icons/play.svg")
const PAUSE := preload("res://Assets/Icons/pause.svg")
const REASONS := ["Visibility had changed", "My gas use and effort", "I read Alex’s gesture as agreement", "The detour looked short"]
const ROUTE_NAMES := ["Agreed return", "Via the grid"]
enum Phase { BRIEFING, DECISION, REASON, DEBRIEF }

var site: BathysSite
var story := Story.new()
var phase: Phase = Phase.BRIEFING
var elapsed: float = 0.0
var playing: bool = false
var checked_buddy: bool = false
var chosen_route: int = 0
var followed_route: int = 0
var perspective: int = 0
var rationale: String = ""
var slower: bool = false
var map: BathysSatelliteMap
var timeline := Timeline.new()
var columns: BoxContainer
var side: PanelContainer
var play_button: Button
var clock: Label
var panels: Array[VBoxContainer] = []
var comparison: VBoxContainer
var route_controls: VBoxContainer
var buddy_reading: Label
var outcome: Label
var remembered_reason: Label
var perspective_text: Label
var trace_readings: Label
var route_buttons: Array[Button] = []
var perspective_buttons: Array[Button] = []
var check_button: Button
var slower_button: Button

func _ready() -> void:
	name = "OneMorePoi"
	add_theme_constant_override("separation", 10)
	add_child(BathysUiStyle.wrapped("Fictional scenario · Lac des Îles", 12, BathysUiStyle.AQUA))
	if site == null or not story.setup(site):
		timeline.free()
		add_child(BathysUiStyle.wrapped("The training map is unavailable."))
		return
	columns = BoxContainer.new()
	columns.add_theme_constant_override("separation", 12)
	add_child(columns)
	var visual: VBoxContainer = BathysUiStyle.column(columns, 6)
	map = BathysSatelliteMap.new()
	map.site = site
	map.poi_subset = story.pois
	map.inspection_enabled = false
	map.resized.connect(reset_map)
	visual.add_child(map)
	var controls := HBoxContainer.new()
	visual.add_child(controls)
	play_button = button(controls, "", toggle_play)
	var reset := button(controls, "", reset_map)
	reset.icon = preload("res://Assets/Icons/home.svg")
	reset.tooltip_text = "Recenter scenario map"
	reset.accessibility_name = reset.tooltip_text
	clock = BathysUiStyle.wrapped("", 14, BathysUiStyle.TEXT)
	clock.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	clock.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	controls.add_child(clock)
	visual.add_child(timeline)
	timeline.turn_time = Story.DECISION_S
	timeline.seek_requested.connect(seek)
	comparison = BathysUiStyle.column(visual, 6)
	build_comparison(comparison)
	side = BathysUiStyle.panel(BathysUiStyle.BG, 14)
	side.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	columns.add_child(side)
	for i: int in Phase.size():
		panels.append(BathysUiStyle.column(side, 9))
	build_briefing(panels[Phase.BRIEFING])
	build_decision(panels[Phase.DECISION])
	build_reason(panels[Phase.REASON])
	build_debrief(panels[Phase.DEBRIEF])
	resized.connect(adapt)
	visibility_changed.connect(func() -> void:
		if not is_visible_in_tree(): playing = false
		update_play_button())
	get_node("/root/I18n").language_changed.connect(refresh_text)
	adapt()
	update_phase()

func button(parent: Node, caption: String, action: Callable) -> Button:
	var result := Button.new()
	result.text = caption
	result.custom_minimum_size = Vector2(44, 42)
	result.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	result.tooltip_text = caption
	result.pressed.connect(action)
	parent.add_child(result)
	return result

func heading(parent: Node, caption: String) -> void:
	parent.add_child(BathysUiStyle.wrapped(caption, 19, BathysUiStyle.TEXT))

func build_briefing(panel: VBoxContainer) -> void:
	heading(panel, "The briefing")
	panel.add_child(BathysUiStyle.wrapped("You and Alex will pass the Fairy on your way to the Computer, then return along the same route. The Metal Grid is optional. You’ll decide together at the Computer.", 14))
	panel.add_child(BathysUiStyle.wrapped("You agree to keep a reserve, but leave the conditions for dropping the detour vague.", 13))
	button(panel, "Begin dive", begin_dive)

func build_decision(panel: VBoxContainer) -> void:
	heading(panel, "At the Computer")
	panel.add_child(BathysUiStyle.wrapped("Visibility has faded. You can still see Alex, but the landmarks beyond are harder to make out. You’ve been working to keep pace. Alex points toward the Metal Grid.", 14, BathysUiStyle.TEXT))
	panel.add_child(BathysUiStyle.wrapped("Your gas is at 62% of the starting amount. It has fallen faster than you expected.", 13))
	check_button = button(panel, "Check in with Alex", check_buddy)
	buddy_reading = BathysUiStyle.wrapped("Alex shows 73%. Their gas use has been close to what they expected. Alex now knows your reading, too.", 13, BathysUiStyle.AQUA)
	panel.add_child(buddy_reading)
	button(panel, "Signal to return", choose.bind(0))
	button(panel, "Head toward the Metal Grid", choose.bind(1))

func build_reason(panel: VBoxContainer) -> void:
	heading(panel, "What shaped your choice?")
	panel.add_child(BathysUiStyle.wrapped("Choose the cue that mattered most to you before seeing the outcome.", 13))
	for reason: String in REASONS:
		button(panel, reason, debrief.bind(reason))
	button(panel, "Show the debrief", debrief.bind(""))

func build_debrief(panel: VBoxContainer) -> void:
	heading(panel, "Debrief")
	outcome = BathysUiStyle.wrapped("", 14, BathysUiStyle.TEXT)
	panel.add_child(outcome)
	remembered_reason = BathysUiStyle.wrapped("", 12)
	panel.add_child(remembered_reason)
	panel.add_child(BathysUiStyle.wrapped("What would you agree before the dive so either of you could call the turn?", 13, BathysUiStyle.TEXT))
	button(panel, "Restart scenario", restart)

func build_comparison(panel: VBoxContainer) -> void:
	var buddies := HBoxContainer.new()
	panel.add_child(buddies)
	for i: int in 2:
		var buddy := button(buddies, ["Camille", "Alex"][i], show_perspective.bind(i))
		buddy.toggle_mode = true
		buddy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		perspective_buttons.append(buddy)
	perspective_text = BathysUiStyle.wrapped("", 13, BathysUiStyle.TEXT)
	panel.add_child(perspective_text)
	route_controls = BathysUiStyle.column(panel, 6)
	route_controls.add_child(BathysUiStyle.wrapped("Follow a return on the map", 12, BathysUiStyle.AQUA))
	var routes := HBoxContainer.new()
	route_controls.add_child(routes)
	for i: int in 2:
		var route := button(routes, ROUTE_NAMES[i], follow_route.bind(i))
		route.toggle_mode = true
		route.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		for style: String in ["normal", "pressed", "hover"]:
			route.add_theme_color_override("font_color" if style == "normal" else "font_" + style + "_color", Story.COLORS[i])
		route_buttons.append(route)
	trace_readings = BathysUiStyle.wrapped("", 12)
	route_controls.add_child(trace_readings)
	slower_button = button(route_controls, "What if the return took longer?", toggle_slower)
	slower_button.toggle_mode = true
	route_controls.add_child(BathysUiStyle.wrapped("The gas traces are fictional percentages of each diver’s starting supply.", 11))

func adapt() -> void:
	columns.vertical = size.x < 720
	side.custom_minimum_size.x = 0 if columns.vertical else clampf(size.x * 0.30, 276, 355)
	map.custom_minimum_size.y = 203 if columns.vertical else 340
	var dock: VBoxContainer = comparison if columns.vertical else panels[Phase.DEBRIEF]
	if route_controls.get_parent() != dock:
		route_controls.reparent(dock)
		if not columns.vertical: dock.move_child(route_controls, 3)

func reset_map() -> void:
	map.fit_pois(story.pois)

func cancel_gestures() -> void:
	if not is_instance_valid(map): return
	map.navigation.clear()
	map.dragging = false
	timeline.finger = -1

func begin_dive() -> void:
	if not playing: toggle_play()

func toggle_play() -> void:
	if phase == Phase.DECISION or phase == Phase.REASON: return
	if phase == Phase.DEBRIEF and elapsed >= active_end():
		elapsed = Story.DECISION_S
	playing = not playing
	update_play_button()
	update_cursor()

func update_play_button() -> void:
	play_button.disabled = phase == Phase.DECISION or phase == Phase.REASON
	play_button.icon = PAUSE if playing else PLAY
	play_button.tooltip_text = "Pause scenario playback" if playing else "Play scenario timeline"
	play_button.accessibility_name = tr(play_button.tooltip_text)

func _process(delta: float) -> void:
	if not playing or not is_visible_in_tree(): return
	var end: float = active_end()
	elapsed = minf(elapsed + delta * 100, end)
	update_cursor()
	if elapsed >= end:
		playing = false
		if phase == Phase.BRIEFING:
			phase = Phase.DECISION
			update_phase()
		else: update_play_button()

func active_end() -> float:
	return float(story.returns[followed_route][-1]["timeS"]) if phase == Phase.DEBRIEF else Story.DECISION_S

func seek(time_s: float) -> void:
	playing = false
	elapsed = clampf(time_s, 0, timeline.limit)
	if phase <= Phase.DECISION:
		var updated: Phase = Phase.DECISION if elapsed >= Story.DECISION_S - 0.5 else Phase.BRIEFING
		if updated != phase:
			phase = updated
			update_phase()
	elif phase == Phase.REASON: elapsed = Story.DECISION_S
	update_play_button()
	update_cursor()

func check_buddy() -> void:
	checked_buddy = true
	check_button.hide()
	buddy_reading.show()
	(panels[Phase.DECISION].get_child(-2) as Button).grab_focus()

func choose(route_index: int) -> void:
	chosen_route = route_index
	phase = Phase.REASON
	update_phase()
	(panels[Phase.REASON].get_child(2) as Button).grab_focus()

func debrief(reason: String) -> void:
	rationale = reason
	phase = Phase.DEBRIEF
	followed_route = chosen_route
	elapsed = Story.DECISION_S
	update_phase()
	perspective_buttons[0].grab_focus()

func show_perspective(index: int) -> void:
	perspective = index
	timeline.perspective = index
	refresh_text()
	timeline.queue_redraw()

func follow_route(index: int) -> void:
	playing = false
	followed_route = index
	update_play_button()
	update_routes()
	update_cursor()
	refresh_text()

func toggle_slower() -> void:
	playing = false
	slower = slower_button.button_pressed
	story.rebuild_returns(slower)
	update_phase()

func restart() -> void:
	playing = false
	checked_buddy = false
	slower = false
	perspective = 0
	elapsed = 0
	phase = Phase.BRIEFING
	story.rebuild_returns(false)
	update_phase()
	reset_map()
	(panels[Phase.BRIEFING].get_child(-1) as Button).grab_focus()

func update_phase() -> void:
	for i: int in panels.size(): panels[i].visible = i == phase
	check_button.visible = not checked_buddy
	buddy_reading.visible = checked_buddy
	var reviewing: bool = phase == Phase.DEBRIEF
	comparison.visible = reviewing
	timeline.limit = story.returns[1][-1]["timeS"] if reviewing else Story.DECISION_S
	timeline.outbound = story.outbound
	timeline.returns = story.returns if reviewing else []
	timeline.perspective = perspective
	timeline.custom_minimum_size.y = 154 if reviewing else 82
	elapsed = minf(elapsed, timeline.limit)
	update_routes()
	update_play_button()
	update_cursor()
	refresh_text()

func update_routes() -> void:
	var traces: Array[Dictionary] = [{"points": story.outbound, "color": Color("c7d9d6"), "width": 1.5}]
	if phase == Phase.DEBRIEF:
		for i: int in [1 - followed_route, followed_route]:
			traces.append({"points": story.returns[i], "color": Story.COLORS[i], "width": 4.0 if i == followed_route else 2.5, "dashed": i == 1})
	map.set_route_traces(traces)

func update_cursor() -> void:
	timeline.current_time = elapsed
	timeline.queue_redraw()
	var position: Dictionary = story.sample(elapsed, followed_route)
	map.set_diver(position["latitudeDeg"], position["longitudeDeg"])
	var seconds: int = floori(elapsed)
	clock.text = "%02d:%02d" % [seconds / 60, seconds % 60]

func refresh_text() -> void:
	update_play_button()
	map.queue_redraw()
	if phase != Phase.DEBRIEF: return
	outcome.text = ("Alex acknowledges the turn. The team follows the landmarks back and returns with more gas in reserve." if chosen_route == 0 else "Alex reads your movement as agreement. You find the grid, then take longer to pick up the return landmarks. You both get back, with a smaller reserve.")
	remembered_reason.visible = not rationale.is_empty()
	remembered_reason.text = tr("Your reason • %s") % tr(rationale)
	perspective_text.text = ("I was working harder than I’d expected. When Alex pointed, I thought they wanted to keep going." if perspective == 0 else "I was asking if that was the way. I hadn’t decided to go. I would’ve been fine heading back.")
	if perspective == 1:
		var awareness: String = "I learned how quickly Camille was using gas when we checked in." if checked_buddy else "I didn’t know Camille was using gas faster than expected."
		perspective_text.text = tr(perspective_text.text) + " " + tr(awareness)
	for i: int in 2:
		perspective_buttons[i].set_pressed_no_signal(i == perspective)
		route_buttons[i].set_pressed_no_signal(i == followed_route)
	slower_button.set_pressed_no_signal(slower)
	var direct: int = roundi((story.returns[0][-1]["gas"] as Vector2)[perspective])
	var detour: int = roundi((story.returns[1][-1]["gas"] as Vector2)[perspective])
	trace_readings.text = tr("At the exit • %s: %d%% by the agreed route, %d%% via the grid.") % [tr(["Camille", "Alex"][perspective]), direct, detour]
