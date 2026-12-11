extends Control

const BG := Color("071c29")
const INK := Color("f5fbf7")
const AQUA := Color("72e9dd")
const AMBER := Color("ffb96f")
const RED := Color("ff6676")
const SETTINGS_PATH := "user://settings.json"
const SURVEY_2015_PACK_PATH := "/tmp/bathys-survey-2015.pck"

const PLAN_PATH := "user://plan.json"

var workspace_switch: BathysWorkspaceSwitch
var learning_view: BathysLearningView
var learning_mode: bool = false
var planning_header_controls: Array[Control] = []
var educational_notice: BathysEducationalNotice
var educational_shade: ColorRect
var educational_use_acknowledged: bool = false
var touch_cancel_callback: JavaScriptObject
var page_scroll: ScrollContainer
var workspace_scroll: Array[int] = [0, 0]
var language_button: Button
var survey_picker: OptionButton
var route_count_label: Label
var settings_dialog: ConfirmationDialog
var settings_inputs: Dictionary = {}
var settings_route_inputs: Dictionary = {}
var gpx_overlays: Array[Dictionary] = []
var gpx_list: VBoxContainer
var gpx_status: Label
var gpx_callback: JavaScriptObject
var next_gpx_color: int = 0
var last_file_directory: String = ""
var gpx_batch_active: bool = false
var gpx_batch_loaded: int = 0
var gpx_batch_errors: Array[String] = []
var gpx_batch_filename: String = ""
var gpx_batch_outside: bool = false
var gpx_batch_skipped: int = 0

const GPX_PICKER_SCRIPT := """
(async () => {
  const send = window.bathysGpxImport;
  const readFiles = async (entries) => {
    if (!entries.length) return;
    const batch = entries.length > 1;
    if (batch) send('', '', 'begin');
    try {
      for (const entry of entries) {
        try {
          const file = entry.getFile ? await entry.getFile() : entry;
          if (file.size > 10485760) { send('', file.name, 'large'); continue; }
          send(await file.text(), file.name, '');
        } catch (e) { send('', entry.name, 'read'); }
      }
    } finally { if (batch) send('', '', 'end'); }
  };
  if (window.showOpenFilePicker && window.isSecureContext) {
    let handles;
    try {
      const options = {id: 'bathys-gpx', multiple: true,
        types: [{description: 'GPX', accept: {'application/gpx+xml': ['.gpx']}}]};
      if (window.bathysGpxStartIn) options.startIn = window.bathysGpxStartIn;
      handles = await window.showOpenFilePicker(options);
    } catch (e) { if (e.name === 'AbortError') return; }
    if (handles) {
      if (handles.length) window.bathysGpxStartIn = handles[0];
      await readFiles(handles);
      return;
    }
  }
  // Keep the same fallback input for repeat selections; its folder is browser-managed.
  let input = document.getElementById('bathys-gpx-input');
  if (!input) {
    input = document.createElement('input'); input.id = 'bathys-gpx-input';
    input.type = 'file'; input.style.display = 'none'; document.body.appendChild(input);
  }
  input.multiple = true; input.accept = '.gpx,application/gpx+xml'; input.value = '';
  input.onchange = () => readFiles(Array.from(input.files));
  input.click();
})();
"""
var left_divider: BathysPanelDivider
var right_divider: BathysPanelDivider
const TANK_PANEL_DEFAULT := Vector2(275, 320)
const ROUTE_PANEL_DEFAULT := Vector2(370, 400)
const PHYSIOLOGY_PANEL_DEFAULT := 200.0
var tank_panel_width: float = TANK_PANEL_DEFAULT.x
var route_panel_width: float = ROUTE_PANEL_DEFAULT.x
var tank_panel_height: float = TANK_PANEL_DEFAULT.y
var route_panel_height: float = ROUTE_PANEL_DEFAULT.y
var panel_drag_origin: Vector2 = Vector2.ZERO
var panel_drag_extent: float = 0
var side_drag_direction: float = 1
var divider_overlay: Control
var left_divider_slot: Control
var right_divider_slot: Control
var bottom_divider_slot: Control
var settings_error: Label
var metric_cards: Dictionary = {}
var visible_metrics: Array[String] = ["depthM"]
var metric_grid: GridContainer
var metrics_menu: PopupMenu
var inspection: PanelContainer
var inspection_overlay: Control
var saved_state: String = ""
var save_state_label: Label
var feedback_label: Label
var simulation_notice: Button
var content_box: BoxContainer
var header_box: HFlowContainer
var phone_form_sizes: bool = false
var bottom_panel: PanelContainer
var bottom_divider: BathysPanelDivider
var physiology_scroll: ScrollContainer
var physiology_panel_height: float = PHYSIOLOGY_PANEL_DEFAULT
var physiology_collapsed: bool = true
var physiology_drag_origin: Vector2 = Vector2.ZERO
var physiology_drag_height: float = 0
var physiology_drag_restore_height: float = 200
var playback_controls: Array[Control] = []
var center_panel: PanelContainer
var left_panel: PanelContainer
var right_panel: PanelContainer
var selected_event: int = -1
var playback_route_card: BathysRouteEventCard
var inspection_location: Dictionary = {}
var inspection_interpolated: bool = false
var site: BathysSite
var graphs: Array[BathysMetricGraph] = []
var metric_values: Dictionary = {}
var range_gauges: Dictionary = {}
var view_hint: Label
var view_buttons: Dictionary = {}
var plan: Dictionary = {}
var frames: Array[Dictionary] = []
var legs: Array[Dictionary] = []
var undo_stack: Array[String] = []
var redo_stack: Array[String] = []
var map: BathysSatelliteMap
var lake: BathysLakeViewport
var view_container: Control
var view_3d: bool = false
var status_label: Label
var map_notice: Label
var map_notice_timer: Timer
var view_label: Label
var metric_label: Label
var telemetry_label: Label
var tank_list: VBoxContainer
var route_list: VBoxContainer
var site_list: VBoxContainer
var survey_readout: Label
var tissue_list: VBoxContainer
var tissue_scale_bar: float = 1.5
var graph: BathysMetricGraph
var scrubber: HSlider
var play_button: Button
var speed_picker: OptionButton
var playing: bool = false
var playback_time: float = 0.0
var speed: float = 1.0
var telemetry_elapsed: float = 0.0
var last_shown_index: int = -1
var fps_samples: Array[float] = []
var fps_context: String = "2D"
var fps_logged: Dictionary = {}
var import_callback: JavaScriptObject
var expanded_routes: Dictionary = {}
var expanded_tanks: Dictionary = {}
var tank_readouts: Array[Dictionary] = []
var route_summaries: Array[Label] = []
var route_drop_slots: Array[BathysRouteDropSlot] = []
var route_drag_id: String = ""
var route_drag_position: Vector2 = Vector2.ZERO
var route_drop_surfaces: Array[Control] = []
var route_drop_boundary: int = -1
var route_refresh_pending: bool = false
var site_readout: Label
var model_readout: Label
var sim_debounce: float = -1.0
var simulation_revision: int = 0
var simulation_busy: bool = false

func _ready() -> void:
	var started: int = Time.get_ticks_msec()
	site = BathysSite.new()
	if not site.load_packaged():
		push_error("Packaged site data could not be loaded.")
		return
	var overlay: Texture2D = load_survey_overlay(site)
	if overlay == null:
		return
	plan = BathysPlan.empty(site)
	plan["name"] = tr(str(plan["name"]))
	plan["limits"] = load_limit_preferences()
	plan["routeDefaults"] = load_route_preferences()
	saved_state = JSON.stringify(plan)
	build_ui()
	I18n.language_changed.connect(_on_language_changed)
	map.set_survey(site, overlay, float(plan["environment"]["waterlineAltitudeNf02M"]))
	refresh_all()
	show_3d()
	status_label.text = tr("%s · %d measured cells · %d interpolated cells") % [site.name, site.measured_count, site.interpolated_count]
	print("BATHYS_STARTUP_MS=", Time.get_ticks_msec() - started)
	if OS.has_feature("web"):
		print("BATHYS_PAGE_READY_MS=", JavaScriptBridge.eval("performance.now()", true))
	request_simulation()
	get_viewport().size_changed.connect(adapt_layout)
	call_deferred("adapt_layout")
	show_educational_notice()

func show_educational_notice() -> void:
	if not is_instance_valid(educational_notice):
		educational_shade = ColorRect.new()
		educational_shade.color = Color(0, 0, 0, 0.55)
		educational_shade.z_index = 500
		educational_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		educational_shade.hide()
		add_child(educational_shade)
		educational_notice = BathysEducationalNotice.new()
		add_child(educational_notice)
		educational_notice.visibility_changed.connect(func() -> void:
			if is_instance_valid(educational_shade): educational_shade.visible = educational_notice.visible)
		educational_notice.agreed.connect(acknowledge_educational_use)
		educational_notice.canceled.connect(func() -> void:
			if not educational_use_acknowledged: educational_notice.show_notice.call_deferred(true))
	educational_notice.show_notice(not educational_use_acknowledged)

func acknowledge_educational_use() -> void:
	educational_use_acknowledged = true
	if is_instance_valid(educational_notice): educational_notice.hide()

func _process(delta: float) -> void:
	if is_instance_valid(divider_overlay) and divider_overlay.visible:
		position_panel_handles()
	if not route_drag_id.is_empty():
		update_route_drag(delta)
	if sim_debounce >= 0.0:
		sim_debounce -= delta
		if sim_debounce < 0.0:
			apply_inline_changes(true)
	if playing and not frames.is_empty():
		playback_time = minf(float(frames[-1]["timeS"]), playback_time + delta * speed)
		show_frame(playback_time)
		if playback_time >= float(frames[-1]["timeS"]):
			playing = false
			play_button.text = "PLAY"
	telemetry_elapsed += delta
	if telemetry_elapsed >= 1.0 and telemetry_label != null:
		var fps: float = Engine.get_frames_per_second()
		telemetry_label.text = "%.0f FPS" % fps
		if not fps_logged.has(fps_context):
			fps_samples.append(fps)
			if fps_samples.size() >= 5:
				var total: float = 0.0
				for sample: float in fps_samples:
					total += sample
				print("BATHYS_FPS_", fps_context, "_AVG=", total / fps_samples.size())
				fps_logged[fps_context] = true
		telemetry_elapsed = 0.0

func report_web_memory(context: String) -> void:
	if not OS.has_feature("web"):
		return
	var bytes: Variant = JavaScriptBridge.eval("typeof engine !== 'undefined' && engine.rtenv ? engine.rtenv.HEAPU8.buffer.byteLength : 0", true)
	if bytes is float or bytes is int:
		print("BATHYS_WASM_MEMORY_", context, "_MB=", float(bytes) / 1048576.0)

func _unhandled_key_input(event: InputEvent) -> void:
	if learning_mode:
		return
	if event is InputEventKey and (event as InputEventKey).pressed and (event as InputEventKey).ctrl_pressed:
		var key: InputEventKey = event as InputEventKey
		if key.keycode == KEY_Z and not key.shift_pressed:
			undo()
		elif key.keycode == KEY_Y or (key.keycode == KEY_Z and key.shift_pressed):
			redo()

func make_label(value: String, font_size: int = 14, color: Color = INK) -> Label:
	var node := Label.new()
	node.text = value
	node.add_theme_color_override("font_color", color)
	node.add_theme_font_size_override("font_size", font_size)
	return node

func make_button(value: String, callback: Callable) -> Button:
	var node := Button.new()
	node.text = value
	node.custom_minimum_size.y = 31
	node.focus_mode = Control.FOCUS_ALL
	node.pressed.connect(callback)
	return node

func clear_children(container: Node) -> void:
	for child: Node in container.get_children():
		container.remove_child(child)
		child.queue_free()

func icon_button(icon: String, tooltip: String, callback: Callable) -> Button:
	var node: Button = make_button("", callback)
	node.icon = load("res://Assets/Icons/" + icon + ".svg") as Texture2D
	node.custom_minimum_size = Vector2(34, 31)
	node.tooltip_text = tooltip
	return node

func build_ui() -> void:
	theme = BathysUiStyle.create_theme()
	for variation: String in ["BathysFormCaption", "BathysCardReadout"]:
		theme.set_type_variation(variation, "Label")
	update_form_sizes()
	var backdrop := ColorRect.new()
	backdrop.color = BG
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)
	var shell := VBoxContainer.new()
	shell.name = "AppShell"
	shell.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shell.add_theme_constant_override("separation", 8)
	add_child(shell)
	page_scroll = ScrollContainer.new()
	page_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	shell.add_child(page_scroll)
	var root := VBoxContainer.new()
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_theme_constant_override("separation", 8)
	page_scroll.add_child(root)
	var header: PanelContainer = BathysUiStyle.panel(BG, 12)
	header.custom_minimum_size.y = 62
	header.name = "TopRibbon"
	shell.add_child(header)
	shell.move_child(header, 0)
	var heading := HFlowContainer.new()
	header_box = heading
	header.add_child(heading)
	var logo := TextureRect.new()
	logo.name = "BathysLogo"
	logo.texture = load("res://Assets/Brand/bathys-256.png")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.custom_minimum_size = Vector2(40, 40)
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.tooltip_text = "Bathys · Lac des Îles"
	heading.add_child(logo)
	heading.add_child(make_label("BATHYS", 24))
	survey_picker = OptionButton.new()
	survey_picker.name = "SurveySelector"
	survey_picker.custom_minimum_size.y = 40
	survey_picker.add_theme_font_size_override("font_size", 12)
	survey_picker.add_theme_color_override("font_color", AQUA)
	survey_picker.tooltip_text = "Choose a bathymetric survey"
	for year: int in BathysSite.SURVEY_FOLDERS:
		survey_picker.add_item("LAC DES ÎLES - %d" % year, year)
	survey_picker.select(survey_picker.get_item_index(site.survey_year))
	survey_picker.item_selected.connect(select_survey)
	heading.add_child(survey_picker)
	workspace_switch = BathysWorkspaceSwitch.new()
	heading.add_child(workspace_switch)
	workspace_switch.toggled.connect(set_learning_mode)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_child(spacer)
	var identity := VBoxContainer.new()
	identity.custom_minimum_size.x = 260
	identity.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_child(identity)
	planning_header_controls.append(identity)
	var plan_name := LineEdit.new()
	configure_form_field(plan_name, 28)
	plan_name.text = str(plan.get("name", "Untitled scenario"))
	plan_name.name = "PlanName"
	plan_name.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	plan_name.placeholder_text = tr("Scenario name")
	plan_name.text_changed.connect(func(value: String) -> void: plan["name"] = value; update_saved_state())
	identity.add_child(plan_name)
	save_state_label = make_label("New scenario · Load opens plan files", 12, BathysUiStyle.MUTED)
	identity.add_child(save_state_label)
	for action: Array in [["folder", "LOAD", "Open a plan file or the saved plan on this device", show_load_menu], ["save", "SAVE", "Save the plan as a JSON file", export_plan], ["image", "EXPORT", "Export the current map view as JPG", export_map_jpg]]:
		var button := make_button(str(action[1]), action[3])
		button.name = str(action[1]).capitalize() + "Action"
		button.icon = load("res://Assets/Icons/" + str(action[0]) + ".svg")
		button.tooltip_text = str(action[2])
		heading.add_child(button)
		planning_header_controls.append(button)
	var settings_button: Button = icon_button("settings", "Settings", open_settings)
	heading.add_child(settings_button)
	planning_header_controls.append(settings_button)
	var reset_button := icon_button("reset_workspace", "Clear route and tanks · Undo to restore", clear_route_and_tanks)
	reset_button.name = "ResetWorkspace"
	heading.add_child(reset_button)
	planning_header_controls.append(reset_button)
	language_button = icon_button("flag-" + I18n.language, "Language: English", show_language_menu)
	language_button.name = "LanguageSelector"
	heading.add_child(language_button)
	update_language_button()
	var content := BoxContainer.new()
	content_box = content
	content.add_theme_constant_override("separation", 0)
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(content)
	var tanks_panel: PanelContainer = BathysUiStyle.panel()
	left_panel = tanks_panel
	tanks_panel.hide()
	tanks_panel.custom_minimum_size.x = 290
	content.add_child(tanks_panel)
	tank_list = scroll_column(tanks_panel)
	left_divider = create_panel_divider(true)
	left_divider_slot = make_divider_slot(content)
	var center: PanelContainer = BathysUiStyle.panel()
	center_panel = center
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_child(center)
	var center_stack: VBoxContainer = BathysUiStyle.column(center, 8)
	var view_bar := HBoxContainer.new()
	center_stack.add_child(view_bar)
	var view_title := make_label("DIVE SITE MODEL", 16)
	view_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	view_title.visible = false
	view_bar.add_child(view_title)
	view_label = make_label("", 11, AQUA)
	view_label.visible = false
	view_bar.add_child(view_label)
	var group := ButtonGroup.new()
	for mode: String in ["3D", "SATELLITE", "BATHYMETRY"]:
		var button: Button
		if mode == "3D":
			button = make_button(mode, show_3d)
		elif mode == "SATELLITE":
			button = make_button("2D SATELLITE", func() -> void: set_bathymetry(false))
		else:
			button = make_button("2D BATHYMETRY", func() -> void: set_bathymetry(true))
		button.toggle_mode = true
		button.button_group = group
		button.add_theme_font_size_override("font_size", 11)
		view_buttons[mode] = button
		view_bar.add_child(button)
	view_bar.add_child(icon_button("home", "Reset camera / map", home_view))
	var view_frame: PanelContainer = BathysUiStyle.panel(Color("09232d"), 0)
	view_frame.clip_contents = true
	view_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	center_stack.add_child(view_frame)
	view_container = Control.new()
	view_container.clip_contents = true
	view_container.custom_minimum_size = Vector2(150, 120)
	view_frame.add_child(view_container)
	map = BathysSatelliteMap.new()
	map.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	map.poi_clicked.connect(on_poi_clicked)
	map.terrain_clicked.connect(on_terrain_clicked)
	map.pick_rejected.connect(show_map_notice)
	view_container.add_child(map)
	var notice_layer := MarginContainer.new()
	notice_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE)
	notice_layer.offset_left = 12
	notice_layer.offset_right = -12
	notice_layer.offset_top = 12
	notice_layer.offset_bottom = -12
	notice_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	view_container.add_child(notice_layer)
	var notices := VBoxContainer.new()
	notices.mouse_filter = Control.MOUSE_FILTER_IGNORE
	notice_layer.add_child(notices)
	simulation_notice = make_button("", show_simulation_details)
	simulation_notice.name = "SimulationNotice"
	simulation_notice.tooltip_text = "Show simulation details"
	simulation_notice.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	simulation_notice.add_theme_font_size_override("font_size", 12)
	simulation_notice.add_theme_color_override("font_color", AMBER)
	simulation_notice.add_theme_stylebox_override("normal", BathysUiStyle.box(BG, AMBER, 7, 7))
	notices.add_child(simulation_notice)
	simulation_notice.hide()
	map_notice = BathysUiStyle.wrapped("", 12, BathysUiStyle.TEXT)
	map_notice.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map_notice.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	map_notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	map_notice.add_theme_stylebox_override("normal", BathysUiStyle.box(BathysUiStyle.BG, BathysUiStyle.EDGE, 7, 7))
	notices.add_child(map_notice)
	map_notice.hide()
	map_notice_timer = Timer.new()
	map_notice_timer.one_shot = true
	map_notice_timer.timeout.connect(map_notice.hide)
	add_child(map_notice_timer)
	var legend := HBoxContainer.new()
	center_stack.add_child(legend)
	for entry: Array in [["0–10", "54b9b1"], ["10–20", "379f9d"], ["20–30", "1b7083"], ["30–40 m", "154966"]]:
		legend.add_child(make_label(str(entry[0]), 11, Color(str(entry[1]))))
	var north := make_label("N  ·  TRUE BEARINGS", 10, BathysUiStyle.MUTED)
	north.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	north.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	legend.add_child(north)
	view_hint = BathysUiStyle.wrapped("", 11)
	center_stack.add_child(view_hint)
	right_divider = create_panel_divider(false)
	right_divider_slot = make_divider_slot(content)
	var right: PanelContainer = BathysUiStyle.panel(BathysUiStyle.PANEL, 4)
	right_panel = right
	right.hide()
	right.custom_minimum_size.x = 390
	content.add_child(right)
	var tabs := TabContainer.new()
	right.add_child(tabs)
	route_list = scroll_column(tabs, "ROUTE")
	bind_route_drop_target(route_list)
	route_list.visibility_changed.connect(func() -> void:
		if playing and route_list.is_visible_in_tree():
			reveal_playback_route_card.call_deferred())
	site_list = scroll_column(tabs, "SITE")
	tissue_list = scroll_column(tabs, "TISSUES")
	bottom_divider = create_physiology_divider()
	bottom_divider_slot = make_divider_slot(root)
	var bottom: PanelContainer = BathysUiStyle.panel(BG, 9)
	bottom_panel = bottom
	bottom.hide()
	bottom.custom_minimum_size.y = physiology_panel_height
	bottom.size_flags_vertical = Control.SIZE_SHRINK_END
	root.add_child(bottom)
	physiology_scroll = ScrollContainer.new()
	physiology_scroll.name = "PhysiologyScroll"
	physiology_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	physiology_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_RESERVE
	bottom.add_child(physiology_scroll)
	var playback: VBoxContainer = BathysUiStyle.column(physiology_scroll, 6)
	var live_heading := HFlowContainer.new()
	feedback_label = BathysUiStyle.wrapped("", 14, AMBER)
	feedback_label.visible = false
	playback.add_child(feedback_label)
	playback.add_child(live_heading)
	live_heading.add_child(make_label("LIVE DIVE PHYSIOLOGY", 15))
	status_label = make_label("", 11, BathysUiStyle.MUTED)
	status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	live_heading.add_child(status_label)
	telemetry_label = make_label("", 11, AQUA)
	telemetry_label.visible = false
	live_heading.add_child(telemetry_label)
	var metrics_row := HBoxContainer.new()
	playback.add_child(metrics_row)
	var cards := GridContainer.new()
	metric_grid = cards
	cards.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	metrics_row.add_child(cards)
	var add_metric := make_button("+", func() -> void: open_metrics_menu())
	add_metric.tooltip_text = "Choose physiology readouts"
	add_metric.custom_minimum_size.x = 40
	add_metric.size_flags_vertical = Control.SIZE_FILL
	metrics_row.add_child(add_metric)
	metrics_menu = PopupMenu.new()
	add_child(metrics_menu)
	metrics_menu.id_pressed.connect(toggle_metric)
	for entry: Array in [["DEPTH", "depthM", "m"], ["AMBIENT", "ambientBar", "bar abs"], ["LEADING GF", "leadingGf", "%"], ["NDL", "ndlS", "min"], ["TTS", "ttsS", "min"], ["CEILING", "ceilingM", "m"], ["CNS", "cnsPercent", "%"], ["ppO₂", "ppO2Bar", "bar"], ["GAS DENSITY", "densityGPerL", "g/L"], ["NARCOSIS · END", "endM", "m"], ["OTU", "otu", "OTU"], ["WATER TEMPERATURE", "waterTempC", "°C"], ["APPLIED GF", "currentGf", "%"], ["CONTROLLING TISSUE", "controllingCompartment", "compartment"], ["FIRST STOP", "firstStopM", "m"], ["ACTIVE GAS", "tankId", ""], ["GAS USED", "usedSurfaceL", "surface L"]]:
		var card: PanelContainer = BathysUiStyle.panel(BathysUiStyle.CARD, 6)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cards.add_child(card)
		metric_cards[str(entry[1])] = card
		card.visible = str(entry[1]) in visible_metrics
		var stack: VBoxContainer = BathysUiStyle.column(card, 1)
		var metric_title := HBoxContainer.new()
		stack.add_child(metric_title)
		var caption := make_label(str(entry[0]), 12, BathysUiStyle.MUTED)
		caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		metric_title.add_child(caption)
		var remove := make_button("×", func() -> void: toggle_metric(metric_cards.keys().find(str(entry[1]))))
		remove.tooltip_text = "Hide readout"
		remove.custom_minimum_size = Vector2(18, 16)
		remove.add_theme_font_size_override("font_size", 12)
		for state: String in ["normal", "hover", "pressed", "focus"]:
			remove.add_theme_stylebox_override(state, BathysUiStyle.box(Color(0, 0, 0, 0), AQUA if state != "normal" else Color(0, 0, 0, 0), 3, 0))
		metric_title.add_child(remove)
		var value := make_label("—", 21, AQUA)
		value.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		var reading := HBoxContainer.new()
		reading.add_theme_constant_override("separation", 5)
		stack.add_child(reading)
		reading.add_child(value)
		var unit := make_label(str(entry[2]), 11, BathysUiStyle.MUTED)
		unit.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		reading.add_child(unit)
		metric_values[str(entry[1])] = value
		if str(entry[1]) in ["ppO2Bar", "densityGPerL", "endM"]:
			var gauge := BathysGasRangeGauge.new()
			if entry[1] == "ppO2Bar":
				gauge.working_min = 0.16
				gauge.working_max = 1.4
				gauge.rest_max = 1.6
				gauge.chart_max = 1.9
				gauge.min_caption = "0.16"
				gauge.working_caption = "1.4"
				gauge.rest_caption = "1.6"
			elif entry[1] == "densityGPerL":
				gauge.working_max = 5.2
				gauge.rest_max = 6.2
				gauge.chart_max = 7.2
				gauge.working_caption = "5.2"
				gauge.rest_caption = "6.2"
			else:
				gauge.working_max = 30
				gauge.rest_max = 30
				gauge.chart_max = 40
				gauge.working_caption = "30"
			stack.add_child(gauge)
			range_gauges[str(entry[1])] = gauge
			card.tooltip_text = "Reference display guidance only. Exertion and individual response are not measured."
	var controls := HBoxContainer.new()
	playback.add_child(controls)
	playback_controls.append(controls)
	play_button = make_button("PLAY", toggle_play)
	play_button.icon = load("res://Assets/Icons/play.svg")
	controls.add_child(play_button)
	metric_label = make_label("00:00 / 00:00", 13)
	controls.add_child(metric_label)
	scrubber = HSlider.new()
	scrubber.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scrubber.step = 0.01
	scrubber.value_changed.connect(seek)
	controls.add_child(scrubber)
	speed_picker = OptionButton.new()
	for item: String in ["0.5×", "1×", "2×", "4×", "8×"]:
		speed_picker.add_item(item)
	speed_picker.select(1)
	speed_picker.item_selected.connect(func(index: int) -> void: speed = [0.5, 1.0, 2.0, 4.0, 8.0][index])
	controls.add_child(speed_picker)
	var plot_buttons := HFlowContainer.new()
	playback.add_child(plot_buttons)
	playback_controls.append(plot_buttons)
	plot_buttons.add_child(make_label("PLOTS", 11, BathysUiStyle.MUTED))
	var plot_scroll := ScrollContainer.new()
	plot_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	plot_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	plot_scroll.custom_minimum_size.y = 145
	playback.add_child(plot_scroll)
	playback_controls.append(plot_scroll)
	var plot_stack: VBoxContainer = BathysUiStyle.column(plot_scroll, 8)
	for metric: String in ["depth", "tts", "ndl", "cns", "otu"]:
		var chart := BathysMetricGraph.new()
		chart.metric = metric
		chart.custom_minimum_size.y = 130
		chart.seek_requested.connect(seek)
		plot_stack.add_child(chart)
		graphs.append(chart)
		chart.visible = metric == "depth"
		var jump := make_button(metric.to_upper(), func() -> void:
			for item: BathysMetricGraph in graphs:
				item.visible = item.metric == metric)
		jump.add_theme_font_size_override("font_size", 11)
		plot_buttons.add_child(jump)
	graph = graphs[0]
	learning_view = BathysLearningView.new()
	learning_view.site = site
	learning_view.hide()
	shell.add_child(learning_view)
	# Keep input on the same control throughout a drag as it moves between
	# an overlay icon and a divider in the layout.
	divider_overlay = Control.new()
	divider_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	divider_overlay.clip_contents = true
	add_child(divider_overlay)
	for divider: BathysPanelDivider in [left_divider, right_divider, bottom_divider]:
		divider_overlay.add_child(divider)
	set_playback_available(false)
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.addEventListener('beforeunload', function(e) { if(window.bathysHasChanges) { e.preventDefault(); e.returnValue = ''; } });", true)
		# The web template reports touchcancel as a release. Clear map contacts
		# in capture phase, before that release could become an inspection tap.
		touch_cancel_callback = JavaScriptBridge.create_callback(func(_args: Array) -> void: cancel_map_navigation())
		JavaScriptBridge.get_interface("window").bathysCancelMapGestures = touch_cancel_callback
		JavaScriptBridge.eval("document.getElementById('canvas').addEventListener('touchcancel', () => window.bathysCancelMapGestures(), {capture: true, passive: true});", true)

func cancel_map_navigation() -> void:
	map.navigation.clear()
	map.dragging = false
	learning_view.scenario_view.cancel_gestures()
	if lake != null:
		lake.navigation.clear()
		lake.dragging = false
		lake.panning = false

func set_learning_mode(enabled: bool) -> void:
	if learning_mode == enabled:
		return
	if not learning_mode:
		workspace_scroll[0] = page_scroll.scroll_vertical
	learning_mode = enabled
	workspace_switch.set_pressed_no_signal(enabled)
	workspace_switch.update_hint()
	workspace_switch.queue_redraw()
	if enabled:
		dismiss_inspection()
		playing = false
		play_button.text = "PLAY"
	content_box.visible = not enabled
	bottom_panel.visible = not enabled and not physiology_collapsed
	divider_overlay.visible = not enabled
	for control: Control in planning_header_controls:
		control.visible = not enabled
	learning_view.visible = enabled
	page_scroll.visible = not enabled
	if lake != null:
		lake.viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS if view_3d and not enabled else SubViewport.UPDATE_DISABLED
	call_deferred("restore_workspace_scroll")

func restore_workspace_scroll() -> void:
	if not learning_mode:
		page_scroll.scroll_vertical = workspace_scroll[0]
	learning_view.adapt_layout()

func scroll_column(parent: Node, title: String = "") -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.name = title if not title.is_empty() else "Scroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_RESERVE
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	parent.add_child(scroll)
	return BathysUiStyle.column(scroll, 8)

func load_survey_overlay(survey: BathysSite) -> Texture2D:
	var texture: Texture2D = load(survey.survey_path("bathymetry_default.png")) as Texture2D
	if texture == null or texture.get_width() != survey.width or texture.get_height() != survey.height:
		push_error("Missing or mismatched bathymetry overlay for %d" % survey.survey_year)
		return null
	return texture

func select_survey(index: int) -> void:
	if index < 0 or index >= survey_picker.item_count:
		return
	var year: int = survey_picker.get_item_id(index)
	if year == site.survey_year:
		return
	if OS.has_feature("web") and year == 2015 \
			and not FileAccess.file_exists(BathysSite.SURVEY_FOLDERS[2015].path_join("survey_grid.dat")):
		survey_picker.select(survey_picker.get_item_index(site.survey_year))
		survey_picker.disabled = true
		show_map_notice("Downloading the 2015 survey…", 0.0)
		var downloaded: bool = await download_survey_2015()
		survey_picker.disabled = false
		if not downloaded:
			show_map_notice("The 2015 survey could not be downloaded. Select it again to retry.")
			return
		survey_picker.select(index)
	var survey := BathysSite.new()
	var overlay: Texture2D = load_survey_overlay(survey) if survey.load_packaged(year) else null
	var waterline: float = float(plan["environment"]["waterlineAltitudeNf02M"])
	if overlay == null or (lake != null and not lake.set_survey(survey, waterline)):
		survey_picker.select(survey_picker.get_item_index(site.survey_year))
		show_map_notice("The selected survey could not be loaded.")
		return
	cancel_map_navigation()
	dismiss_inspection()
	inspection_location.clear()
	map_notice_timer.stop()
	map_notice.hide()
	site = survey
	map.set_survey(site, overlay, waterline)
	update_survey_readout()
	var gpx_error: String = ""
	for item: Dictionary in gpx_overlays:
		var geometry: Dictionary = BathysGpxOverlay.prepare(item["data"], site, waterline)
		if not str(geometry["error"]).is_empty():
			gpx_error = str(geometry["error"])
			geometry = {"paths": [], "markers": PackedVector3Array(), "outside": true}
		item["geometry"] = geometry
		item["waterline"] = waterline
	refresh_gpx_maps()
	if not gpx_error.is_empty():
		gpx_message(gpx_error, true)

func download_survey_2015() -> bool:
	var url: String = JavaScriptBridge.eval("new URL('survey-2015.pck', document.baseURI).href")
	var request := HTTPRequest.new()
	# Fetch already decodes HTTP compression on the web.
	request.accept_gzip = false
	request.timeout = 120.0
	request.body_size_limit = 32 * 1024 * 1024
	request.download_chunk_size = 512 * 1024
	add_child(request)
	var error: Error = request.request(url)
	if error != OK:
		request.queue_free()
		push_warning("Could not start the 2015 survey download: %s" % error_string(error))
		return false
	var response: Array = await request.request_completed
	request.queue_free()
	if response[0] != HTTPRequest.RESULT_SUCCESS or response[1] != 200:
		push_warning("2015 survey download failed (result %s, HTTP %s)." % [response[0], response[1]])
		return false
	# Web HTTP responses have no reliable decoded length. Write only after a successful transfer.
	var pack := FileAccess.open(SURVEY_2015_PACK_PATH, FileAccess.WRITE)
	if pack == null or not pack.store_buffer(response[3] as PackedByteArray):
		push_warning("Could not write the downloaded 2015 survey pack.")
		return false
	pack.close()
	# Mounted pack resources are read lazily. Keep the file in the browser's temporary filesystem.
	return ProjectSettings.load_resource_pack(SURVEY_2015_PACK_PATH, false)

func set_bathymetry(enabled: bool) -> void:
	view_3d = false
	map.show()
	if lake != null:
		lake.hide()
		lake.viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	map.show_bathymetry = enabled
	view_label.text = ""
	update_view_buttons("BATHYMETRY" if enabled else "SATELLITE")
	view_hint.text = "Drag / two fingers to pan · Pinch / wheel to zoom · Tap a point to inspect"
	view_hint.tooltip_text = ""
	fps_context = "2D"
	fps_samples.clear()

func show_3d() -> void:
	if lake == null:
		var started: int = Time.get_ticks_msec()
		lake = BathysLakeViewport.new()
		lake.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		lake.poi_clicked.connect(on_poi_clicked)
		lake.terrain_clicked.connect(on_terrain_clicked)
		lake.pick_rejected.connect(show_map_notice)
		view_container.add_child(lake)
		view_container.move_child(map_notice.get_parent().get_parent(), -1)
		if not lake.load_site(site, float(plan["environment"]["waterlineAltitudeNf02M"])):
			lake.queue_free()
			lake = null
			set_bathymetry(true)
			show_map_notice("The selected survey could not be loaded.")
			return
		lake.set_gpx_overlays(gpx_overlays)
		var compass := BathysCompass.new()
		compass.lake = lake
		lake.hud.add_child(compass)
		lake.set_route(route_array())
		if not frames.is_empty():
			var frame: Dictionary = current_frame()
			lake.set_diver(float(frame["latitudeDeg"]), float(frame["longitudeDeg"]), float(frame["depthM"]))
		print("BATHYS_TERRAIN_LOAD_MS=", Time.get_ticks_msec() - started)
	report_web_memory("3D")
	view_3d = true
	fps_context = "3D"
	fps_samples.clear()
	map.hide()
	lake.show()
	lake.viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	view_label.text = ""
	update_view_buttons("3D")
	view_hint.text = "One finger / drag to orbit · Two fingers / Shift-drag to pan · Pinch / wheel to zoom · Twist to rotate"
	view_hint.tooltip_text = "Warm relief: steep slopes · Contours: 5 m"

func home_view() -> void:
	if view_3d and lake != null:
		lake.reset_view()
	else:
		map.reset_view()

func clear_route_and_tanks() -> void:
	if (plan["waypoints"] as Array).is_empty() and (plan["tanks"] as Array).is_empty():
		return
	snapshot()
	dismiss_inspection()
	playing = false
	plan["waypoints"] = []
	plan["tanks"] = []
	plan["initialTankId"] = ""
	changed()

func set_simulation_feedback(caption: String, details: String) -> void:
	feedback_label.text = details
	feedback_label.visible = not details.is_empty()
	simulation_notice.text = caption
	simulation_notice.visible = feedback_label.visible

func show_simulation_details() -> void:
	var dialog := AcceptDialog.new()
	dialog.title = tr("Simulation details")
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var viewport_size: Vector2 = get_viewport_rect().size
	scroll.custom_minimum_size = Vector2(minf(500, viewport_size.x - 44), minf(260, viewport_size.y * 0.5))
	dialog.add_child(scroll)
	var details: Label = BathysUiStyle.wrapped(feedback_label.text, 14)
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(details)
	add_child(dialog)
	dialog.confirmed.connect(dialog.queue_free)
	dialog.canceled.connect(dialog.queue_free)
	dialog.popup_centered()

func update_view_buttons(selected: String) -> void:
	for mode: String in view_buttons:
		(view_buttons[mode] as Button).set_pressed_no_signal(mode == selected)

func route_array() -> Array[Dictionary]:
	var output: Array[Dictionary] = []
	for item: Variant in plan.get("waypoints", []):
		output.append(item as Dictionary)
	return output

func refresh_all() -> void:
	map.set_route(route_array())
	if lake != null:
		lake.set_route(route_array())
	refresh_route()
	refresh_site()
	refresh_tanks()
	refresh_tissues()
	refresh_vitals()

func refresh_route() -> void:
	if not route_drag_id.is_empty():
		route_refresh_pending = true
		return
	playback_route_card = null
	route_drop_slots.clear()
	route_list.add_theme_constant_override("separation", 0)
	clear_children(route_list)
	route_summaries.clear()
	route_list.add_child(make_label("ROUTE TIMELINE", 16))
	route_list.add_child(BathysUiStyle.wrapped("Inspect a map point, then choose Add waypoint. Use + between events to insert a hold or gas switch. The route starts at Dive entrance. Ctrl+Z undo · Ctrl+Y redo."))
	var history := HBoxContainer.new()
	route_list.add_child(history)
	history.add_child(icon_button("undo", "Undo · Ctrl+Z", undo))
	history.add_child(icon_button("redo", "Redo · Ctrl+Y", redo))
	var route: Array = plan.get("waypoints", []) as Array
	var switches: int = 0
	for item: Variant in route:
		if (item as Dictionary).get("kind") == "switch":
			switches += 1
	route_count_label = make_label(BathysI18n.text("%d waypoints / holds · %d gas switches") % [route.size()-switches, switches], 11, BathysUiStyle.MUTED)
	history.add_child(route_count_label)
	if route.is_empty():
		route_list.add_child(BathysUiStyle.wrapped("Your route is empty. Inspect the map to choose your first destination."))
	add_insertion_slot(0)
	for index: int in route.size():
		var waypoint: Dictionary = route[index] as Dictionary
		var kind: String = str(waypoint.get("kind", "travel"))
		var card := BathysRouteEventCard.new()
		card.kind = kind
		card.simulation_error = index == selected_event
		card.name = "Route_" + str(index)
		bind_route_drop_target(card)
		route_list.add_child(card)
		var row: VBoxContainer = BathysUiStyle.column(card, 5)
		var header := HBoxContainer.new()
		row.add_child(header)
		var event_icon := TextureRect.new()
		event_icon.name = "EventTypeIcon"
		var icon_name: String = {"travel": "event-swim", "hold": "event-clock", "switch": "event-gas-switch"}.get(kind, "event-swim")
		event_icon.texture = load("res://Assets/Icons/" + icon_name + ".svg")
		event_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		event_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		event_icon.custom_minimum_size = Vector2(28, 28)
		event_icon.tooltip_text = {"travel": "Waypoint", "hold": "Hold", "switch": "Gas switch"}.get(kind, "Waypoint")
		header.add_child(event_icon)
		var details := VBoxContainer.new()
		var waypoint_id: String = str(waypoint.get("id", index))
		details.name = "InlineEditor"
		details.visible = bool(expanded_routes.get(waypoint_id, false))
		var name_input: LineEdit = inline_name(header, waypoint)
		name_input.editable = details.visible
		details.visibility_changed.connect(func() -> void:
			name_input.editable = details.visible
			bind_route_card_drop_targets(card))
		header.add_child(editor_toggle(details, expanded_routes, waypoint_id, waypoint, false, name_input))
		card.event_id = waypoint_id
		card.owner_id = get_instance_id()
		card.event_name = str(waypoint.get("name", ""))
		card.event_icon = event_icon.texture
		card.started.connect(func(id: String) -> void:
			route_drag_id = id
			route_drag_position = card.get_global_rect().get_center()
			show_route_drop_surfaces())
		card.finished.connect(func() -> void: call_deferred("finish_route_drag"))
		card.keyboard_move.connect(func(id: String, direction: int) -> void:
			var source: int = route_index_by_id(id)
			if source >= 0:
				move_route(source, direction)
				call_deferred("focus_route_card", id))
		header.add_child(icon_button("trash", "Remove event", func() -> void: remove_route(index)))
		var summary: Label = form_label("", "BathysCardReadout")
		row.add_child(summary)
		route_summaries.append(summary)
		add_insertion_slot(index + 1)
		row.add_child(details)
		if kind == "switch":
			details.add_child(make_label("GAS", 10, BathysUiStyle.MUTED))
			gas_selector(details, waypoint, "tankId")
			bind_route_card_drop_targets(card)
			continue
		var grid: GridContainer = inline_grid(details)
		if kind == "travel":
			inline_number(grid, "targetDepthM", "TARGET DEPTH", waypoint, 0, 100, 0.1, "m")
			inline_number(grid, "speedMPerMin", "SWIM SPEED", waypoint, 1, 60, 0.5, "m/min")
		else:
			details.add_child(BathysUiStyle.wrapped("At the preceding position and depth.", 11))
			inline_number(grid, "holdSeconds", "DURATION", waypoint, 1, 7200, 30, "s")
		inline_number(grid, "sacLPerMin", "SAC", waypoint, 1, 100, 0.5, "L/min")
		if kind == "travel":
			var position := VBoxContainer.new()
			position.visible = false
			details.add_child(make_button("WGS84 POSITION", func() -> void: position.visible = not position.visible))
			details.add_child(position)
			var coordinates: GridContainer = inline_grid(position)
			inline_number(coordinates, "latitudeDeg", "LATITUDE N", waypoint, -90, 90, 0.00000001, "°")
			inline_number(coordinates, "longitudeDeg", "LONGITUDE E", waypoint, -180, 180, 0.00000001, "°")
		bind_route_card_drop_targets(card)
	update_route_summaries()

func update_route_summaries() -> void:
	var route: Array = plan.get("waypoints", []) as Array
	var active_id: String = str(plan.get("initialTankId", ""))
	var active: String = tank_name(active_id)
	var tanks_by_id: Dictionary = {}
	for tank: Dictionary in plan.get("tanks", []): tanks_by_id[str(tank["id"])] = tank
	var depth: float = 0.0
	for index: int in mini(route.size(), route_summaries.size()):
		var waypoint: Dictionary = route[index] as Dictionary
		var kind: String = str(waypoint.get("kind", "travel"))
		var summary: String
		var label: Label = route_summaries[index]
		if kind == "switch":
			label.add_theme_color_override("font_color", BathysUiStyle.MUTED)
			label.tooltip_text = ""
			var next_id: String = str(waypoint.get("tankId", ""))
			active = tank_name(next_id)
			summary = BathysI18n.text("%s at %.1f m") % [active, depth]
			if tanks_by_id.has(active_id) and tanks_by_id.has(next_id):
				var ambient: float = BathysPhysics.ambient_bar(plan["environment"], depth)
				var icd: Dictionary = BathysCounterdiffusion.evaluate(tanks_by_id[active_id], tanks_by_id[next_id], ambient)
				summary += "\n" + BathysCounterdiffusion.burton_label(icd) + "\n" + BathysCounterdiffusion.bsac_label(icd)
				if icd["burton_exceeded"] or icd["bsac_exceeded"]:
					summary += "\n" + tr("Guideline exceeded")
					label.add_theme_color_override("font_color", AMBER)
				label.tooltip_text = "Gas-switch guidelines are screening checks, not a prediction of counterdiffusion risk. pp means percentage points."
			active_id = next_id
		elif index < legs.size():
			var leg: Dictionary = legs[index]
			summary = BathysI18n.text("%.1f m · %.1f min") % [float(leg["targetDepthM"]), float(leg["durationS"])/60] if kind == "hold" else BathysI18n.text("%.0f m · %03.0f° true · %.1f to %.1f m · %.1f min") % [float(leg["distanceM"]), float(leg["bearingTrueDeg"]), float(leg["startDepthM"]), float(leg["targetDepthM"]), float(leg["durationS"])/60]
			summary += BathysI18n.text("\n%s · SAC %.0f L/min") % [active, float(waypoint.get("sacLPerMin", 18))]
			if kind == "travel":
				summary += " · %.0f m/min" % float(waypoint.get("speedMPerMin", 12))
		else:
			summary = BathysI18n.text("Target depth %.1f m") % float(waypoint.get("targetDepthM", 0))
		if kind != "switch": depth = float(waypoint.get("targetDepthM", depth))
		label.text = summary

func tank_name(tank_id: String) -> String:
	for entry: Variant in plan.get("tanks", []):
		var tank: Dictionary = entry as Dictionary
		if str(tank.get("id", "")) == tank_id:
			return str(tank.get("name", tank_id))
	return tank_id

func refresh_site() -> void:
	clear_children(site_list)
	site_list.add_child(make_label("SITE & ENVIRONMENT", 16))
	survey_readout = BathysUiStyle.wrapped("")
	site_list.add_child(survey_readout)
	update_survey_readout()
	var env: Dictionary = plan.get("environment", {}) as Dictionary
	site_list.add_child(make_label("WATER & ATMOSPHERE", 12, AQUA))
	site_readout = BathysUiStyle.wrapped("", 11)
	site_list.add_child(site_readout)
	model_readout = BathysUiStyle.wrapped("", 11)
	update_site_readout()
	build_environment_editor(site_list, env)

func update_survey_readout() -> void:
	var description: String = tr("0.5 m survey. Depth uses the editable waterline.")
	if site.survey_year == 2017:
		description += " " + tr("The source vertical datum is unspecified.")
	survey_readout.text = "%s · %s" % [site.bathymetry_source, description]

func refresh_tanks() -> void:
	clear_children(tank_list)
	tank_readouts.clear()
	tank_list.add_child(make_label("TANKS · LIVE SPG", 16))
	tank_list.add_child(BathysUiStyle.wrapped("Gauge pressure · red arc marks reserve. Gas metrics follow playback depth. MOD uses the working ppO₂ limit in Settings.", 11))
	if (plan["tanks"] as Array).is_empty():
		tank_list.add_child(BathysUiStyle.wrapped("No gases selected. Add a tank and enter its mix and pressures to simulate your route."))
	tank_list.add_child(make_label("START GAS", 10, BathysUiStyle.MUTED))
	if not (plan["tanks"] as Array).is_empty():
		gas_selector(tank_list, plan, "initialTankId")
	tank_list.add_child(make_button("+ ADD TANK", add_tank))
	var tanks: Array = plan["tanks"] as Array
	for index: int in tanks.size():
		var tank: Dictionary = tanks[index] as Dictionary
		var tank_id: String = str(tank["id"])
		var card: PanelContainer = BathysUiStyle.panel(BathysUiStyle.CARD, 9)
		card.name = "Tank_" + str(index)
		tank_list.add_child(card)
		var column: VBoxContainer = BathysUiStyle.column(card, 5)
		var title := HBoxContainer.new()
		column.add_child(title)
		var name_input: LineEdit = inline_name(title, tank, true)
		var details := VBoxContainer.new()
		details.name = "InlineEditor"
		details.visible = bool(expanded_tanks.get(tank_id, false))
		title.add_child(editor_toggle(details, expanded_tanks, tank_id, tank, true, name_input))
		var header := HBoxContainer.new()
		header.add_theme_constant_override("separation", 4)
		column.add_child(header)
		var glyph := BathysTankGlyph.new()
		glyph.oxygen_percent = float(tank.get("o2", 0.21)) * 100
		header.add_child(glyph)
		var mix: Label = form_label("", "BathysCardReadout", AQUA)
		header.add_child(mix)
		var dial := BathysSpgDial.new()
		header.add_child(dial)
		var metrics: Label = form_label("", "BathysCardReadout")
		column.add_child(metrics)
		column.add_child(details)
		var grid: GridContainer = inline_grid(details)
		inline_number(grid, "volumeL", "VOLUME", tank, 1, 40, 0.5, "L")
		inline_number(grid, "startGaugeBar", "START SPG", tank, 1, 400, 1, "bar g")
		inline_number(grid, "reserveGaugeBar", "RESERVE", tank, 0, 399, 1, "bar g")
		inline_number(grid, "o2", "O₂", tank, 0, 100, 1, "%", 100)
		var nitrogen := inline_number(grid, "n2", "N₂ (BALANCE)", tank, 0, 100, 1, "%", 100)
		nitrogen.editable = false
		inline_number(grid, "he", "He", tank, 0, 100, 1, "%", 100)
		details.add_child(BathysUiStyle.wrapped("Set oxygen and helium; nitrogen fills the remaining percentage automatically.", 10))
		var remove := icon_button("trash", "Remove tank", func() -> void: remove_tank(index))
		remove.size_flags_horizontal = Control.SIZE_SHRINK_END
		details.add_child(remove)
		tank_readouts.append({"mix":mix, "glyph":glyph, "dial":dial, "metrics":metrics})
	update_tank_readouts()

func update_tank_readouts() -> void:
	var frame: Dictionary = current_frame()
	var tanks: Array = plan.get("tanks", []) as Array
	for index: int in mini(tanks.size(), tank_readouts.size()):
		var tank: Dictionary = tanks[index] as Dictionary
		var nodes: Dictionary = tank_readouts[index]
		var mix: Label = nodes["mix"] as Label
		mix.text = "O₂ %.0f · N₂ %.0f · He %.0f" % [float(tank.get("o2", 0.21))*100, float(tank.get("n2", 0.79))*100, float(tank.get("he", 0))*100]
		var glyph: BathysTankGlyph = nodes["glyph"] as BathysTankGlyph
		glyph.oxygen_percent = float(tank.get("o2", 0.21))*100
		glyph.queue_redraw()
		var dial: BathysSpgDial = nodes["dial"] as BathysSpgDial
		dial.maximum_bar = maxf(200, ceilf(float(tank.get("startGaugeBar", 200))/50)*50)
		dial.reserve_bar = float(tank.get("reserveGaugeBar", 50))
		var gauge: float = float(tank.get("startGaugeBar", 200))
		if frame.has("tankGaugeBar") and index < (frame["tankGaugeBar"] as Array).size() and sim_debounce < 0:
			gauge = float((frame["tankGaugeBar"] as Array)[index])
		dial.set_pressure(gauge)
		var metrics: Label = nodes["metrics"] as Label
		var total: float = float(tank.get("o2",0)) + float(tank.get("n2",0)) + float(tank.get("he",0))
		if absf(total-1)>0.0001:
			metrics.text = BathysI18n.text("Balance O₂, N₂ and He to 100%.")
			continue
		if frame.is_empty():
			metrics.text = "Plan inputs need attention."
			continue
		var env: Dictionary = plan["environment"] as Dictionary
		var ambient: float = float(frame["ambientBar"])
		var temperature: float = float(frame["waterTempC"])
		var working_pp: float = float(BathysPlan.limits_for(plan)["ppO2WorkingMax"])
		var mod_pressure: float = working_pp / maxf(0.001, float(tank.get("o2", 0.21)))
		var mod_text: String = ">150" if mod_pressure > BathysPhysics.ambient_bar(env, 150) else "%.0f" % BathysPhysics.depth_at_bar(env, mod_pressure)
		metrics.text = BathysI18n.text("ppO₂ %.2f · ppN₂ %.2f bar\nMOD%s %s m · density %.1f g/L · END %.0f m%s") % [float(tank.get("o2",0.21))*ambient, float(tank.get("n2",0.79))*ambient, " (%.2f)" % working_pp, mod_text, BathysPhysics.gas_density(tank,ambient,temperature), BathysPhysics.end_m(tank,ambient), tr(" · ACTIVE") if tank["id"]==frame.get("tankId") else ""]
	# Keep gas names current without replacing a focused selector.
	for selector: Node in find_children("*", "OptionButton", true, false):
		var choice: OptionButton = selector as OptionButton
		if choice.name not in ["tankId", "initialTankId"]:
			continue
		for i: int in choice.item_count:
			choice.set_item_text(i, tank_name(str(choice.get_item_metadata(i))))

func build_environment_editor(parent: Node, env: Dictionary) -> void:
	var grid: GridContainer = inline_grid(parent)
	inline_number(grid, "waterlineAltitudeNf02M", "WATERLINE", env, 0, 3000, 0.01, "m NF02")
	inline_number(grid, "salinityGPerKg", "SALINITY", env, 0, 40, 0.5, "g/kg")
	inline_number(grid, "surfaceTempC", "SURFACE WATER", env, 0, 40, 0.5, "°C")
	inline_number(grid, "tempDropCPerM", "TEMP DROP", env, 0, 2, 0.01, "°C/m")
	inline_number(grid, "minTempC", "MIN WATER", env, 0, 40, 0.5, "°C")
	parent.add_child(BathysUiStyle.wrapped("478.50 m NF02 is an illustrative reference, not a measured lake level. Waterline controls both survey depth and ISA surface pressure. Density uses the UNESCO model.", 11))
	parent.add_child(make_label("DECOMPRESSION SETTINGS", 12, AQUA))
	parent.add_child(model_readout)
	var deco: GridContainer = inline_grid(parent)
	inline_number(deco, "gfLow", "GF LOW", plan, 1, 100, 1, "%", 100)
	inline_number(deco, "gfHigh", "GF HIGH", plan, 1, 100, 1, "%", 100)
	inline_number(deco, "descentMPerMin", "DESCENT", plan, 1, 40, 0.5, "m/min")
	inline_number(deco, "ascentMPerMin", "ASCENT", plan, 1, 30, 0.5, "m/min")

func update_site_readout() -> void:
	if not is_instance_valid(site_readout):
		return
	var env: Dictionary = plan["environment"] as Dictionary
	if is_instance_valid(model_readout):
		model_readout.text = BathysI18n.text("ZH-L16C · GF %.0f / %.0f\nAscent %.1f m/min · descent %.1f m/min") % [float(plan["gfLow"])*100,float(plan["gfHigh"])*100,float(plan["ascentMPerMin"]),float(plan["descentMPerMin"])]
	site_readout.text = BathysI18n.text("Surface pressure  %.5f bar absolute\nDensity at 0 / 20 m  %.1f / %.1f kg/m³\nMetres per bar at 0 / 20 m  %.2f / %.2f") % [BathysPhysics.surface_bar(env), BathysPhysics.water_density(env,0), BathysPhysics.water_density(env,20), 100000/(BathysPhysics.water_density(env,0)*BathysPhysics.G), 100000/(BathysPhysics.water_density(env,20)*BathysPhysics.G)]

func remove_tank(index: int) -> void:
	var tanks: Array = plan["tanks"] as Array
	var tank: Dictionary = tanks[index] as Dictionary
	var tank_id: String = str(tank["id"])
	if tank_id == str(plan["initialTankId"]) and tanks.size() > 1:
		status_label.text = "Choose another starting gas before removing this tank."
		return
	for item: Variant in plan["waypoints"]:
		if str((item as Dictionary).get("tankId", "")) == tank_id:
			status_label.text = "Reassign gas switches before removing this tank."
			return
	snapshot()
	tanks.remove_at(index)
	if str(plan["initialTankId"]) == tank_id:
		plan["initialTankId"] = (tanks[0] as Dictionary)["id"] if not tanks.is_empty() else ""
	changed()

func refresh_tissues() -> void:
	clear_children(tissue_list)
	tissue_list.add_child(make_label("ZH-L16C · 16 TISSUES", 16))
	tissue_list.add_child(BathysUiStyle.wrapped("One shared pressure scale. N₂ turquoise · He violet · amber tick: current GF limit. Trends compare the preceding second.", 11))
	var frame: Dictionary = current_frame()
	if frame.is_empty():
		return
	var n2: PackedFloat64Array = frame["tissueN2Bar"] as PackedFloat64Array
	var he: PackedFloat64Array = frame["tissueHeBar"] as PackedFloat64Array
	var ambient: float = float(frame["ambientBar"])
	var gf: float = float(frame["currentGf"])
	var index: int = BathysSimulation.frame_index_at(frames, playback_time)
	var previous_index: int = index - 1
	while previous_index >= 0 and float(frames[previous_index]["timeS"]) >= float(frame["timeS"]) - 1e-9:
		previous_index -= 1
	var previous: Dictionary = frames[previous_index] if previous_index >= 0 else frame
	var prior_n2: PackedFloat64Array = previous["tissueN2Bar"] as PackedFloat64Array
	var prior_he: PackedFloat64Array = previous["tissueHeBar"] as PackedFloat64Array
	for i: int in 16:
		var limit: float = BathysTissue.allowed_inert(i, n2[i], he[i], ambient, clampf(gf, 0.001, 1.0))
		var tissue_card: PanelContainer = BathysUiStyle.panel(BathysUiStyle.CARD, 6)
		tissue_list.add_child(tissue_card)
		var tissue_row: VBoxContainer = BathysUiStyle.column(tissue_card, 3)
		var gases := HBoxContainer.new()
		gases.add_theme_constant_override("separation", 4)
		tissue_row.add_child(gases)
		gases.add_child(make_label("%02d · N₂ %.3f" % [i+1,n2[i]], 11, AQUA))
		add_trend_arrow(gases, n2[i]-prior_n2[i], AQUA)
		gases.add_child(make_label("He %.3f" % he[i], 11, Color("b5a3f3")))
		add_trend_arrow(gases, he[i]-prior_he[i], Color("b5a3f3"))
		var limit_label := make_label("GF %.0f%% %.2f bar" % [gf*100,limit], 10, AMBER)
		limit_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		limit_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		gases.add_child(limit_label)
		var bar := BathysTissueBar.new()
		bar.n2_bar = n2[i]
		bar.he_bar = he[i]
		bar.limit_bar = limit
		bar.scale_max_bar = tissue_scale_bar
		tissue_row.add_child(bar)

func add_trend_arrow(parent: Node, delta: float, color: Color) -> void:
	var arrow := BathysTrendArrow.new()
	arrow.trend = 1 if delta>1e-6 else (-1 if delta < -1e-6 else 0)
	arrow.ink = color if arrow.trend >= 0 else Color("8db9f3")
	arrow.tooltip_text = "Increasing" if arrow.trend>0 else ("Decreasing" if arrow.trend<0 else "Unchanged")
	parent.add_child(arrow)

func refresh_vitals() -> void:
	update_gas_gauges()
	var frame: Dictionary = current_frame()
	for key: String in metric_values:
		var label: Label = metric_values[key] as Label
		var value: Variant = frame.get(key)
		if value == null:
			label.text = "99+" if key == "ndlS" and not frame.is_empty() and float(frame.get("depthM", 0)) >= 0.1 else "—"
		elif key == "ndlS":
			label.text = "—" if float(frame.get("depthM", 0)) < 0.1 else "%.0f" % (float(value) / 60)
		elif key == "ttsS":
			label.text = "%.1f" % (float(value) / 60)
		elif key in ["leadingGf", "currentGf"]:
			label.text = "%.0f" % maxf(0, float(value)*100)
		elif key == "tankId":
			label.text = tank_name(str(value))
		elif key == "controllingCompartment":
			label.text = "%d" % int(value)
		else:
			label.text = ("%.2f" if key in ["ambientBar", "ppO2Bar"] else "%.1f") % float(value)
		if range_gauges.has(key):
			var gauge: BathysGasRangeGauge = range_gauges[key] as BathysGasRangeGauge
			gauge.current_value = NAN if value == null else float(value)
			gauge.queue_redraw()
			label.add_theme_color_override("font_color", AQUA if value == null or (float(value) >= gauge.working_min and float(value) <= gauge.working_max) else (AMBER if float(value) <= gauge.rest_max and float(value) >= gauge.working_min else RED))

func current_frame() -> Dictionary:
	if frames.is_empty():
		return {}
	return frames[BathysSimulation.frame_index_at(frames, playback_time)]

func show_frame(time_s: float) -> void:
	if frames.is_empty():
		return
	playback_time = clampf(time_s, 0.0, float(frames[-1]["timeS"]))
	update_playback_route_card()
	var index: int = BathysSimulation.frame_index_at(frames, playback_time)
	scrubber.set_value_no_signal(playback_time)
	var frame: Dictionary = frames[index]
	var next: Dictionary = frames[mini(index + 1, frames.size() - 1)]
	var interval: float = float(next["timeS"]) - float(frame["timeS"])
	var ratio: float = clampf((playback_time - float(frame["timeS"])) / interval, 0, 1) if interval > 0 else 0.0
	var lat: float = lerpf(float(frame["latitudeDeg"]), float(next["latitudeDeg"]), ratio)
	var lon: float = lerpf(float(frame["longitudeDeg"]), float(next["longitudeDeg"]), ratio)
	var depth: float = lerpf(float(frame["depthM"]), float(next["depthM"]), ratio)
	map.set_diver(lat, lon)
	if lake != null:
		lake.set_diver(lat, lon, depth)
	for chart: BathysMetricGraph in graphs:
		chart.current_time = playback_time
		chart.queue_redraw()
	metric_label.text = "%02d:%02d / %02d:%02d" % [int(playback_time / 60), int(playback_time) % 60, int(float(frames[-1]["timeS"]) / 60), int(float(frames[-1]["timeS"])) % 60]
	if index == last_shown_index:
		return
	last_shown_index = index
	update_tank_readouts()
	refresh_tissues()
	refresh_vitals()

func playback_event_index(time: float) -> int:
	var boundary: float = 0.0
	var switch_at_boundary: int = -1
	for index: int in legs.size():
		var duration: float = float(legs[index]["durationS"])
		if duration == 0.0:
			# Gas switches have no duration. Show the last switch at that
			# instant, including when the slider snaps to its nearest tick.
			if absf(time - boundary) <= 0.005:
				switch_at_boundary = index
			continue
		if switch_at_boundary >= 0:
			return switch_at_boundary
		boundary += duration
		if time < boundary - 0.005:
			return index
	return switch_at_boundary if switch_at_boundary >= 0 else legs.size() - 1

func set_playback_route_card(card: BathysRouteEventCard) -> void:
	if playback_route_card == card:
		return
	if is_instance_valid(playback_route_card):
		playback_route_card.set_playback_current(false)
	playback_route_card = card
	if card != null:
		card.set_playback_current(true)
		if playing:
			reveal_playback_route_card.call_deferred()

func update_playback_route_card() -> void:
	if simulation_busy or sim_debounce >= 0 or legs.is_empty():
		return
	var index: int = playback_event_index(playback_time)
	set_playback_route_card(route_list.get_node_or_null("Route_" + str(index)) as BathysRouteEventCard)

func reveal_playback_route_card() -> void:
	if not is_instance_valid(playback_route_card) or not playback_route_card.is_visible_in_tree() or not route_drag_id.is_empty():
		return
	var scroll := route_list.get_parent() as ScrollContainer
	var focused: Control = get_viewport().gui_get_focus_owner()
	if focused is LineEdit and focused.editable and route_list.is_ancestor_of(focused):
		return
	var viewport: Rect2 = scroll.get_global_rect()
	var card: Rect2 = playback_route_card.get_global_rect()
	# Leave fully visible cards in place. Align oversized editors to the top.
	if viewport.encloses(card):
		return
	if card.size.y > viewport.size.y or card.position.y < viewport.position.y:
		scroll.scroll_vertical += floori(card.position.y - viewport.position.y)
	elif card.end.y > viewport.end.y:
		scroll.scroll_vertical += ceili(card.end.y - viewport.end.y)

func clear_route_simulation_highlights() -> void:
	set_playback_route_card(null)
	if selected_event >= 0:
		var card := route_list.get_node_or_null("Route_" + str(selected_event)) as BathysRouteEventCard
		if card != null:
			card.set_simulation_error(false)
		selected_event = -1

func seek(value: float) -> void:
	show_frame(value)
	if not simulation_busy and sim_debounce < 0:
		reveal_playback_route_card.call_deferred()

func toggle_play() -> void:
	if frames.is_empty():
		return
	if playback_time >= float(frames[-1]["timeS"]):
		seek(0.0)
	playing = not playing
	if playing:
		reveal_playback_route_card.call_deferred()
	play_button.text = "PAUSE" if playing else "PLAY"
	play_button.icon = load("res://Assets/Icons/pause.svg" if playing else "res://Assets/Icons/play.svg")

func request_simulation() -> void:
	simulation_revision += 1
	var revision: int = simulation_revision
	simulation_busy = true
	clear_route_simulation_highlights()
	# Cross a render frame so route changes appear before calculation.
	await get_tree().process_frame
	await get_tree().process_frame
	if revision == simulation_revision and is_inside_tree():
		recompute(true, revision)

func recompute(cooperative: bool = false, revision: int = -1) -> void:
	if revision < 0:
		simulation_revision += 1
		revision = simulation_revision
	simulation_busy = true
	sim_debounce = -1
	playing = false
	play_button.text = "PLAY"
	play_button.icon = load("res://Assets/Icons/play.svg")
	clear_route_simulation_highlights()
	if not (plan["waypoints"] as Array).any(func(item: Variant) -> bool: return (item as Dictionary).get("kind", "travel") != "switch"):
		set_simulation_feedback("", "")
		set_playback_available(false)
		frames.clear()
		legs.clear()
		playback_time = 0
		scrubber.set_value_no_signal(0)
		scrubber.max_value = 0
		metric_label.text = "00:00 / 00:00"
		for chart: BathysMetricGraph in graphs:
			chart.frames = []
			chart.legs = []
			chart.queue_redraw()
		refresh_vitals()
		(metric_values["depthM"] as Label).text = "0.0"
		(metric_values["ambientBar"] as Label).text = "%.2f" % BathysPhysics.surface_bar(plan["environment"] as Dictionary)
		update_tank_readouts()
		for entry: Dictionary in tank_readouts:
			(entry["metrics"] as Label).text = "Add a route to preview gas metrics."
		refresh_tissues()
		update_route_summaries()
		var entrance: Dictionary = site.pois[0]
		map.set_diver(float(entrance["latitudeDeg"]), float(entrance["longitudeDeg"]))
		if lake != null:
			lake.set_diver(float(entrance["latitudeDeg"]), float(entrance["longitudeDeg"]), 0)
		simulation_busy = false
		status_label.text = "Route empty · inspect the map to begin"
		return
	var started: int = Time.get_ticks_msec()
	var result: Dictionary
	if cooperative:
		var captured_plan: Dictionary = plan.duplicate(true)
		result = await BathysSimulation.run(site, captured_plan, get_tree(), func() -> bool: return revision != simulation_revision)
	else:
		result = await BathysSimulation.run(site, plan)
	if revision != simulation_revision or bool(result.get("cancelled", false)):
		return
	simulation_busy = false
	frames.clear()
	legs.clear()
	if str(result.get("error", "")) != "":
		playing = false
		play_button.text = "PLAY"
		play_button.icon = load("res://Assets/Icons/play.svg")
		status_label.text = "Simulation needs attention"
		var details: String = tr(str(result["error"])) + tr(" Edit the route or tank settings, then the simulation will update.")
		selected_event = int(result.get("eventIndex", -1))
		if selected_event >= 0:
			var route: Array = plan["waypoints"]
			details = tr("Event: %s · ") % str(route[selected_event].get("name", tr("Waypoint"))) + details
			expanded_routes[str(route[selected_event]["id"])] = true
		set_simulation_feedback("Simulation unavailable", details)
		set_playback_available(false)
		refresh_route()
		metric_label.text = "Simulation unavailable"
		scrubber.set_value_no_signal(0)
		scrubber.max_value = 0
		for chart: BathysMetricGraph in graphs:
			chart.frames = []
			chart.queue_redraw()
		refresh_vitals()
		update_tank_readouts()
		refresh_tissues()
		graph.queue_redraw()
		return
	for frame: Variant in result["frames"]:
		frames.append(frame as Dictionary)
	for leg: Variant in result["legs"]:
		legs.append(leg as Dictionary)
	for chart: BathysMetricGraph in graphs:
		chart.frames = frames
		chart.legs = legs
		chart.queue_redraw()
	update_route_summaries()
	tissue_scale_bar = compute_tissue_scale()
	scrubber.max_value = float(result["durationS"])
	playback_time = minf(playback_time, float(result["durationS"]))
	last_shown_index = -1
	show_frame(playback_time)
	set_playback_available(true)
	status_label.text = "Simulation up to date"
	var issue_lines := PackedStringArray()
	var route: Array = plan["waypoints"]
	var shortage: bool = result["gasShortage"]
	if shortage:
		issue_lines.append(tr("Not enough gas to complete the path. Playback after a gas shortfall assumes the selected gas remains available for the physiology model."))
	for issue: Dictionary in result["warnings"]:
		var index: int = int(issue["eventIndex"])
		var where: String = tr("Event: %s · ") % str(route[index].get("name", tr("Waypoint"))) if index >= 0 and index < route.size() else ""
		issue_lines.append(where + str(issue["message"]))
	var caption: String = "Not enough gas to complete the path" if shortage else "Simulation warnings"
	set_simulation_feedback(caption, "\n\n".join(issue_lines))
	print("BATHYS_SIM_MS=", Time.get_ticks_msec() - started)
	if OS.has_feature("web"):
		print("BATHYS_PAGE_SIM_READY_MS=", JavaScriptBridge.eval("performance.now()", true))
	report_web_memory("SIM")

func compute_tissue_scale() -> float:
	var maximum: float = 1.5
	for frame: Dictionary in frames:
		var n2: PackedFloat64Array = frame["tissueN2Bar"] as PackedFloat64Array
		var he: PackedFloat64Array = frame["tissueHeBar"] as PackedFloat64Array
		for i: int in n2.size():
			maximum = maxf(maximum, n2[i] + he[i])
			maximum = maxf(maximum, BathysTissue.allowed_inert(i, n2[i], he[i], float(frame["ambientBar"]), clampf(float(frame["currentGf"]), 0.001, 1.0)))
	return ceilf(maximum * 1.08 * 2.0) / 2.0

func snapshot() -> void:
	undo_stack.append(JSON.stringify(plan))
	if undo_stack.size() > 100:
		undo_stack.remove_at(0)
	redo_stack.clear()

func restore_from_stack(source: Array[String], destination: Array[String]) -> void:
	map_notice.hide()
	if source.is_empty():
		return
	destination.append(JSON.stringify(plan))
	plan = BathysPlan.from_json(source.pop_back(), site)
	(find_child("PlanName", true, false) as LineEdit).text = str(plan.get("name", "Untitled scenario"))
	map.set_waterline(float((plan["environment"] as Dictionary)["waterlineAltitudeNf02M"]))
	if lake != null:
		lake.set_waterline(float((plan["environment"] as Dictionary)["waterlineAltitudeNf02M"]))
	refresh_all()
	status_label.text = "Simulating restored plan…"
	update_saved_state()
	request_simulation()

func undo() -> void:
	restore_from_stack(undo_stack, redo_stack)

func redo() -> void:
	restore_from_stack(redo_stack, undo_stack)

func changed(route_only: bool = false) -> void:
	update_saved_state()
	BathysPlan.anchor_holds(plan, site)
	map.set_waterline(float((plan["environment"] as Dictionary)["waterlineAltitudeNf02M"]))
	if lake != null:
		lake.set_waterline(float((plan["environment"] as Dictionary)["waterlineAltitudeNf02M"]))
	if route_only:
		map.set_route(route_array())
		if lake != null:
			lake.set_route(route_array())
		refresh_route()
	else:
		refresh_all()
	status_label.text = "Simulating edited plan…"
	request_simulation()

func on_poi_clicked(poi: Dictionary) -> void:
	inspect_location(poi, false)

func on_terrain_clicked(lat: float, lon: float, depth: float, interpolated: bool) -> void:
	inspect_location({"name": "Surveyed lakebed", "latitudeDeg": lat, "longitudeDeg": lon, "depthM": depth}, interpolated)

func add_hold() -> void:
	snapshot()
	var event: Dictionary = BathysPlan.hold(tr("Hold"))
	apply_route_defaults(event)
	(plan["waypoints"] as Array).append(event)
	changed()

func add_switch() -> void:
	var tanks: Array = plan["tanks"] as Array
	var active: String = str(plan["initialTankId"])
	for item: Variant in plan["waypoints"]:
		var waypoint: Dictionary = item as Dictionary
		if waypoint.get("kind") == "switch":
			active = str(waypoint["tankId"])
	for entry: Variant in tanks:
		var tank: Dictionary = entry as Dictionary
		if str(tank["id"]) != active:
			snapshot()
			(plan["waypoints"] as Array).append(BathysPlan.gas_switch(str(tank["id"]), tr("Switch to ") + str(tank["name"])))
			changed()
			return
	status_label.text = "Add a second tank before placing a gas switch."

func clear_route() -> void:
	snapshot()
	plan["waypoints"] = []
	changed()

func move_route(index: int, direction: int) -> void:
	var route: Array = plan["waypoints"] as Array
	var target: int = index + direction
	if target < 0 or target >= route.size():
		return
	snapshot()
	var item: Variant = route[index]
	route[index] = route[target]
	route[target] = item
	changed()

func remove_route(index: int) -> void:
	snapshot()
	(plan["waypoints"] as Array).remove_at(index)
	changed()

func form_label(message: String, variation: String = "BathysFormCaption", color: Color = BathysUiStyle.MUTED) -> Label:
	var label := Label.new()
	label.text = message
	label.theme_type_variation = variation
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	label.add_theme_color_override("font_color", color)
	return label

func configure_form_field(field: Control, desktop_height: float) -> void:
	field.set_meta("desktop_form_height", desktop_height)
	field.custom_minimum_size.y = 44 if phone_form_sizes else desktop_height
	if field is SpinBox:
		field.get_line_edit().add_theme_font_size_override("font_size", 16 if phone_form_sizes else 13)

func update_form_sizes() -> void:
	phone_form_sizes = get_viewport_rect().size.x < 760
	for type: String in ["LineEdit", "OptionButton", "PopupMenu"]:
		theme.set_font_size("font_size", type, 16 if phone_form_sizes else 13)
	theme.set_font_size("font_size", "BathysFormCaption", 14 if phone_form_sizes else 12)
	theme.set_font_size("font_size", "BathysCardReadout", 13 if phone_form_sizes else 11)
	for field: Node in find_children("*", "Control", true, false):
		if field.has_meta("desktop_form_height"):
			configure_form_field(field, float(field.get_meta("desktop_form_height")))

func inline_number(grid: GridContainer, key: String, caption: String, target: Dictionary,
		minimum: float, maximum: float, step: float, suffix: String, factor: float = 1.0) -> SpinBox:
	grid.add_child(form_label(caption))
	var input := SpinBox.new()
	input.name = key
	var help: Dictionary = {"sacLPerMin": "Surface air consumption: gas used per minute at surface pressure.", "gfLow": "Gradient factor used for deeper decompression stops. Low must not exceed High.", "gfHigh": "Gradient factor approaching the surface. High must be at least Low.", "waterlineAltitudeNf02M": "Illustrative lake elevation in the NF02 datum; affects depth and atmospheric pressure.", "reserveGaugeBar": "Simulation stops if this tank would fall below its reserve.", "targetDepthM": "Depth below the selected waterline, independent of lakebed depth."}
	input.tooltip_text = str(help.get(key, tr(caption).capitalize() + " (" + tr(suffix) + ")"))
	input.min_value = minimum
	input.max_value = maximum
	input.step = step
	input.set_meta("source_suffix", suffix)
	input.suffix = tr(suffix)
	input.value = float(target.get(key, minimum / factor)) * factor
	input.select_all_on_focus = true
	input.custom_minimum_size.x = 120
	configure_form_field(input, 30)
	input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_child(input)
	input.value_changed.connect(func(value: float) -> void: commit_inline(target, key, value / factor))
	return input

func inline_grid(parent: Node) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 5)
	parent.add_child(grid)
	return grid

func inline_name(parent: Node, target: Dictionary, tank: bool = false) -> LineEdit:
	var input := LineEdit.new()
	input.name = "name"
	input.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	input.add_theme_color_override("font_uneditable_color", INK)
	input.text = str(target.get("name", ""))
	input.custom_minimum_size.x = 65
	configure_form_field(input, 28)
	input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(input)
	if tank:
		input.accessibility_name = tr("Tank name")
	var commit: Callable = func() -> void:
		var original: String = str(target.get("name", ""))
		var edited: String = input.text.strip_edges() if tank else input.text
		if tank and edited.is_empty():
			input.text = original
			return
		if tank:
			input.text = edited
		if edited == original:
			return
		commit_inline(target, "name", edited)
		if tank:
			update_tank_name_references(str(target["id"]), edited)
	input.set_meta("commit_edit", commit)
	input.text_submitted.connect(func(_value: String) -> void: commit.call())
	input.focus_exited.connect(commit)
	return input

func update_tank_name_references(tank_id: String, display_name: String) -> void:
	for choice: OptionButton in find_children("*", "OptionButton", true, false):
		if choice.name not in ["initialTankId", "tankId"]:
			continue
		for index: int in choice.item_count:
			if choice.get_item_metadata(index) == tank_id:
				choice.set_item_text(index, display_name)
	var route: Array = plan["waypoints"]
	for index: int in route.size():
		var event: Dictionary = route[index]
		if event.get("kind") != "switch" or event.get("tankId") != tank_id:
			continue
		event["name"] = tr("Switch to ") + display_name
		var card := route_list.get_node_or_null("Route_" + str(index))
		if card != null:
			var name_field := card.find_child("name", true, false) as LineEdit
			name_field.text = event["name"]
			card.event_name = event["name"]
	update_route_summaries()
	update_saved_state()

func commit_inline(target: Dictionary, key: String, value: Variant) -> void:
	if target.get(key) == value:
		return
	snapshot()
	simulation_revision += 1
	target[key] = value
	if target.has("o2") and key in ["o2", "he"]:
		var other: String = "he" if key == "o2" else "o2"
		target[key] = minf(float(value), 1.0 - float(target[other]))
		target["n2"] = maxf(0, 1.0 - float(target["o2"]) - float(target["he"]))
		var tanks: Array = plan["tanks"]
		var index: int = tanks.find(target)
		var card := tank_list.get_node_or_null("Tank_" + str(index))
		if card != null:
			for field: String in ["o2", "n2", "he"]:
				var input := card.find_child(field, true, false) as SpinBox
				input.set_value_no_signal(float(target[field]) * 100)
	if key in ["latitudeDeg", "longitudeDeg"] and target.has("poiId"):
		target["poiId"] = null
	BathysPlan.anchor_holds(plan, site)
	playing = false
	play_button.text = "PLAY"
	play_button.icon = load("res://Assets/Icons/play.svg")
	sim_debounce = 0.35
	clear_route_simulation_highlights()
	update_saved_state()
	status_label.text = "Updating simulation…"
	update_tank_readouts()
	update_site_readout()

func apply_inline_changes(cooperative: bool = false) -> void:
	sim_debounce = -1
	BathysPlan.anchor_holds(plan, site)
	map.set_waterline(float((plan["environment"] as Dictionary)["waterlineAltitudeNf02M"]))
	map.set_route(route_array())
	if lake != null:
		lake.set_waterline(float((plan["environment"] as Dictionary)["waterlineAltitudeNf02M"]))
		lake.set_route(route_array())
	if cooperative:
		request_simulation()
	else:
		recompute()

func gas_selector(parent: Node, target: Dictionary, key: String) -> OptionButton:
	var choice := OptionButton.new()
	choice.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	choice.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	choice.name = key
	choice.fit_to_longest_item = false
	choice.clip_text = true
	configure_form_field(choice, 31)
	for item: Variant in plan["tanks"]:
		var tank: Dictionary = item as Dictionary
		choice.add_item(str(tank["name"]))
		choice.set_item_metadata(choice.item_count - 1, str(tank["id"]))
		if tank["id"] == target.get(key):
			choice.select(choice.item_count - 1)
	parent.add_child(choice)
	choice.item_selected.connect(func(index: int) -> void:
		commit_inline(target, key, choice.get_item_metadata(index))
		if target.get("kind") == "switch":
			target["name"] = tr("Switch to ") + tank_name(str(target[key]))
			var input := parent.get_parent().find_child("name", true, false) as LineEdit
			if input != null:
				input.text = str(target["name"]))
	return choice

func add_tank() -> void:
	snapshot()
	var tank_id: String = BathysPlan.id()
	if (plan["tanks"] as Array).is_empty():
		plan["initialTankId"] = tank_id
	(plan["tanks"] as Array).append({"id": tank_id, "name": tr("New tank"), "volumeL": 12.0,
		"startGaugeBar": 200.0, "reserveGaugeBar": 50.0, "o2": 0.21, "n2": 0.79, "he": 0.0})
	expanded_tanks[tank_id] = true
	changed()

func save_plan() -> void:
	BathysPlan.anchor_holds(plan, site)
	var error: String = BathysPlan.validate(plan, false)
	if not error.is_empty():
		status_label.text = error
		return
	var file: FileAccess = FileAccess.open(PLAN_PATH, FileAccess.WRITE)
	if file == null:
		status_label.text = "Could not save plan."
		return
	file.store_string(JSON.stringify(plan, "  "))
	file.close()
	saved_state = JSON.stringify(plan)
	update_saved_state()
	status_label.text = "Saved on this device."

func load_plan() -> void:
	if not FileAccess.file_exists(PLAN_PATH):
		status_label.text = "No saved plan in browser storage."
		return
	accept_plan(FileAccess.get_file_as_string(PLAN_PATH), true)

func accept_plan(text: String, from_device: bool = false) -> void:
	var loaded: Dictionary = BathysPlan.from_json(text, site)
	var error: String = BathysPlan.validate(loaded, false)
	if not error.is_empty():
		status_label.text = tr("Plan import failed: ") + tr(error)
		return
	snapshot()
	plan = loaded
	playing = false
	play_button.text = "PLAY"
	playback_time = 0.0
	changed()
	if from_device:
		saved_state = JSON.stringify(plan)
	update_saved_state()
	var name_input := find_child("PlanName", true, false) as LineEdit
	name_input.text = str(plan.get("name", "Untitled scenario"))
	status_label.text = "Plan loaded."

func export_plan() -> void:
	var error: String = BathysPlan.validate(plan, false)
	if not error.is_empty():
		status_label.text = error
		return
	var bytes: PackedByteArray = JSON.stringify(plan, "  ").to_utf8_buffer()
	if OS.has_feature("web"):
		JavaScriptBridge.download_buffer(bytes, str(plan.get("name", "bathys-plan")).validate_filename() + ".json", "application/json")
		save_plan()
		status_label.text = "Plan file download requested; backup saved on this device."
	else:
		var chooser := FileDialog.new()
		chooser.access = FileDialog.ACCESS_FILESYSTEM
		chooser.file_mode = FileDialog.FILE_MODE_SAVE_FILE
		chooser.filters = PackedStringArray([tr("*.json ; JSON plans")])
		chooser.current_file = str(plan.get("name", "bathys-plan")).validate_filename() + ".json"
		add_child(chooser)
		configure_file_directory(chooser)
		chooser.file_selected.connect(func(path: String) -> void:
			var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
			if file != null:
				file.store_buffer(bytes)
				file.close()
				save_plan()
			else:
				status_label.text = "Could not write the plan file."
			chooser.queue_free())
		chooser.canceled.connect(func() -> void: chooser.queue_free())
		chooser.popup_centered_ratio()

func import_plan() -> void:
	if OS.has_feature("web"):
		import_callback = JavaScriptBridge.create_callback(on_import_callback)
		var window: JavaScriptObject = JavaScriptBridge.get_interface("window")
		window.bathysPlanImport = import_callback
		JavaScriptBridge.eval("""(() => { const input = document.createElement('input'); input.type = 'file'; input.accept = '.json,application/json'; input.onchange = async () => { if (input.files.length) { try { window.bathysPlanImport(await input.files[0].text()); } catch (e) { window.bathysPlanImport(''); } } }; input.click(); })();""", true)
	else:
		var chooser := FileDialog.new()
		chooser.access = FileDialog.ACCESS_FILESYSTEM
		chooser.file_mode = FileDialog.FILE_MODE_OPEN_FILE
		chooser.filters = PackedStringArray([tr("*.json ; JSON plans")])
		add_child(chooser)
		configure_file_directory(chooser)
		chooser.file_selected.connect(func(path: String) -> void:
			accept_plan(FileAccess.get_file_as_string(path))
			chooser.queue_free())
		chooser.canceled.connect(func() -> void: chooser.queue_free())
		chooser.popup_centered_ratio()

func on_import_callback(args: Array) -> void:
	if args.is_empty() or str(args[0]).is_empty():
		status_label.text = "Could not read selected plan."
		return
	accept_plan(str(args[0]))










func update_saved_state() -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.bathysHasChanges = " + ("true" if JSON.stringify(plan) != saved_state else "false"), true)
	if save_state_label != null:
		save_state_label.text = "Unsaved changes · Save a plan file" if JSON.stringify(plan) != saved_state else "No unsaved changes"

func adapt_layout() -> void:
	if content_box == null:
		return
	if phone_form_sizes != (get_viewport_rect().size.x < 760):
		update_form_sizes()
	for slot: BathysRouteDropSlot in route_drop_slots:
		(slot.get_child(0) as Button).custom_minimum_size = Vector2(80, 22) if phone_form_sizes else Vector2(52, 10)
	var narrow: bool = get_viewport_rect().size.x < 1100
	content_box.vertical = narrow
	var ordered: Array = [center_panel, left_divider_slot, left_panel, right_divider_slot, right_panel] if narrow else [left_panel, left_divider_slot, center_panel, right_divider_slot, right_panel]
	for index: int in ordered.size():
		content_box.move_child(ordered[index], index)
	left_divider.horizontal = narrow
	right_divider.horizontal = narrow
	left_divider.collapsed = not left_panel.visible
	right_divider.collapsed = not right_panel.visible
	bottom_divider.collapsed = physiology_collapsed
	var side_gutter := Vector2(0, 10) if narrow else Vector2(10, 0)
	left_divider_slot.custom_minimum_size = side_gutter
	right_divider_slot.custom_minimum_size = side_gutter
	bottom_divider_slot.custom_minimum_size = Vector2(0, 10)
	left_divider_slot.visible = left_panel.visible
	right_divider_slot.visible = right_panel.visible
	bottom_divider_slot.visible = not physiology_collapsed
	left_panel.custom_minimum_size = Vector2(0 if narrow else tank_panel_width, tank_panel_height if narrow else 0)
	right_panel.custom_minimum_size = Vector2(0 if narrow else route_panel_width, route_panel_height if narrow else 0)
	center_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL if narrow else Control.SIZE_FILL
	center_panel.custom_minimum_size.y = 350
	content_box.custom_minimum_size.y = (370 + (tank_panel_height if left_panel.visible else 0) + (route_panel_height if right_panel.visible else 0)) if narrow else 390
	var minimum_card_width: float = 160
	for key: String in visible_metrics:
		minimum_card_width = maxf(minimum_card_width, (metric_cards[key] as Control).get_combined_minimum_size().x)
	metric_grid.columns = maxi(1, mini(visible_metrics.size(), int((get_viewport_rect().size.x - 70) / minimum_card_width)))

func make_divider_slot(parent: Control) -> Control:
	var slot := Control.new()
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(slot)
	return slot

func position_panel_handles() -> void:
	var clip_rect: Rect2 = page_scroll.get_global_rect()
	divider_overlay.global_position = clip_rect.position
	divider_overlay.size = clip_rect.size
	var bounds: Rect2 = view_container.get_global_rect()
	var middle: Vector2 = bounds.get_center()
	var bottom: float = bounds.end.y - (52 if content_box.vertical else 28)
	var tanks_at := Vector2(bounds.position.x + 26, middle.y)
	var route_at := Vector2(bounds.end.x - 26, middle.y)
	if content_box.vertical:
		tanks_at = Vector2(middle.x - 49, bottom)
		route_at = Vector2(middle.x + 49, bottom)
	place_panel_handle(left_divider, left_divider_slot, tanks_at)
	place_panel_handle(right_divider, right_divider_slot, route_at)
	place_panel_handle(bottom_divider, bottom_divider_slot, Vector2(middle.x, bottom))

func place_panel_handle(divider: BathysPanelDivider, slot: Control, center: Vector2) -> void:
	var bounds: Rect2 = slot.get_global_rect()
	if divider.collapsed:
		var target := Vector2(40, 40)
		bounds = Rect2(center - target / 2, target)
	divider.global_position = bounds.position
	divider.size = bounds.size

func open_metrics_menu() -> void:
	metrics_menu.clear()
	var names: Array = ["Depth", "Ambient pressure", "Leading gradient factor", "No decompression limit", "Time to surface", "Ceiling", "CNS exposure", "Oxygen partial pressure", "Gas density", "Equivalent narcotic depth", "OTU exposure", "Water temperature", "Applied gradient factor", "Controlling tissue", "First stop depth", "Active gas", "Gas used"]
	for index: int in metric_cards.size():
		metrics_menu.add_check_item(str(names[index]), index)
		metrics_menu.set_item_checked(index, str(metric_cards.keys()[index]) in visible_metrics)
	metrics_menu.position = Vector2i(get_global_mouse_position())
	metrics_menu.popup()

func toggle_metric(index: int) -> void:
	var key: String = str(metric_cards.keys()[index])
	if key in visible_metrics:
		if visible_metrics.size() == 1:
			status_label.text = "Keep at least one readout visible."
			return
		visible_metrics.erase(key)
	else:
		visible_metrics.append(key)
	(metric_cards[key] as Control).visible = key in visible_metrics
	adapt_layout()

func inspect_location(location: Dictionary, interpolated: bool) -> void:
	if is_instance_valid(inspection_overlay) and inspection_overlay.visible:
		dismiss_inspection()
		return
	if is_instance_valid(inspection_overlay):
		inspection_overlay.queue_free()
	inspection_location = location.duplicate(true)
	inspection_interpolated = interpolated
	# A full-size input surface consumes the dismissal click before it reaches the map.
	inspection_overlay = Control.new()
	inspection_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	inspection_overlay.z_index = 100
	inspection_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(inspection_overlay)
	inspection_overlay.gui_input.connect(_on_inspection_outside_input)
	inspection = BathysUiStyle.panel(BathysUiStyle.CARD, 12)
	inspection.add_theme_stylebox_override("panel", BathysUiStyle.box(BathysUiStyle.CARD, AQUA, 10, 12))
	inspection.mouse_filter = Control.MOUSE_FILTER_STOP
	inspection_overlay.add_child(inspection)
	var viewport_size := get_viewport_rect().size
	var body := VBoxContainer.new()
	body.custom_minimum_size.x = minf(265, viewport_size.x - 24)
	inspection.add_child(body)
	body.add_child(make_label(str(location.get("name", "Lakebed")), 18, AQUA))
	body.add_child(make_label((BathysI18n.text("Reference depth %.1f m") if location.has("id") else BathysI18n.text("Lakebed depth %.1f m")) % float(location.get("depthM", 0)), 16))
	body.add_child(make_label("%.6f° N  ·  %.6f° E" % [float(location["latitudeDeg"]), float(location["longitudeDeg"])], 12))
	if location.has("id"):
		body.add_child(make_poi_preview(location, viewport_size.y))
	var add_waypoint: Button = make_button("Add waypoint", add_inspected_waypoint)
	add_waypoint.name = "AddWaypoint"
	body.add_child(add_waypoint)
	inspection.reset_size()
	var popup_size := inspection.get_combined_minimum_size()
	var at := get_global_mouse_position()
	at.x = clampf(at.x, 0, maxf(0, viewport_size.x - popup_size.x))
	at.y = clampf(at.y, 0, maxf(0, viewport_size.y - popup_size.y))
	inspection.position = at

func make_poi_preview(poi: Dictionary, viewport_height: float) -> TextureRect:
	var preview := TextureRect.new()
	var path: String = "res://Assets/POIPhotos/%s.jpg" % str(poi["id"])
	if ResourceLoader.exists(path, "Texture2D"):
		preview.texture = load(path) as Texture2D
	var has_photo: bool = preview.texture != null
	preview.name = "POIPreview"
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.custom_minimum_size.y = minf(220, viewport_height * 0.31) if has_photo else 36
	preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED if has_photo else TextureRect.STRETCH_KEEP_CENTERED
	preview.accessibility_name = tr("Photo of %s") % tr(str(poi["name"])) if has_photo else tr("Photo unavailable")
	if not has_photo: preview.texture = preload("res://Assets/Icons/photo-unavailable.svg")
	return preview

func _on_inspection_outside_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.device == -1: return
	if (event is InputEventMouseButton and not event.pressed) or (event is InputEventScreenTouch and not event.pressed):
		dismiss_inspection()
		inspection_overlay.accept_event()

func dismiss_inspection() -> void:
	if is_instance_valid(inspection_overlay):
		inspection_overlay.hide()

func add_insertion_slot(index: int) -> void:
	var slot := BathysRouteDropSlot.new()
	route_drop_slots.append(slot)
	bind_route_drop_target(slot)
	slot.name = "Insertion_" + str(index)
	route_list.add_child(slot)
	var button := Button.new()
	button.accessibility_name = tr("Insert a hold or gas switch here")
	button.pressed.connect(func() -> void: insertion_menu(index))
	button.tooltip_text = "Insert a hold or gas switch here"
	button.add_theme_font_size_override("font_size", 12)
	for state: String in ["normal", "hover", "pressed", "focus"]:
		button.add_theme_stylebox_override(state, BathysUiStyle.box(Color(0, 0, 0, 0), AQUA if state != "normal" else Color(0, 0, 0, 0), 3, 0))
	button.custom_minimum_size = Vector2(80, 22) if phone_form_sizes else Vector2(52, 10)
	slot.add_child(button)
	bind_route_drop_target(button)

func insertion_menu(index: int) -> void:
	var menu := PopupMenu.new()
	add_child(menu)
	menu.add_item("Insert hold", 0)
	menu.add_item("Insert gas switch", 1)
	menu.set_item_disabled(1, (plan["tanks"] as Array).size() < 2)
	menu.set_item_tooltip(1, "Add at least two tanks to switch gases.")
	menu.id_pressed.connect(func(choice: int) -> void: insert_event(index, choice == 1))
	menu.popup_hide.connect(func() -> void: menu.queue_free())
	menu.position = Vector2i(get_global_mouse_position())
	menu.popup()

func insert_event(index: int, switch: bool) -> void:
	var route: Array = plan["waypoints"]
	var event: Dictionary
	if switch:
		var active: String = str(plan["initialTankId"])
		for i: int in mini(index, route.size()):
			if route[i].get("kind") == "switch":
				active = str(route[i]["tankId"])
		for tank: Dictionary in plan["tanks"]:
			if str(tank["id"]) != active:
				event = BathysPlan.gas_switch(str(tank["id"]), tr("Switch to ") + str(tank["name"]))
				break
		if event.is_empty():
			return
	else:
		event = BathysPlan.hold(tr("Hold"))
		apply_route_defaults(event)
	snapshot()
	route.insert(clampi(index, 0, route.size()), event)
	expanded_routes[str(event["id"])] = true
	changed(true)

func show_map_notice(message: String, duration: float = 3.5) -> void:
	map_notice.text = tr(message)
	map_notice.show()
	if duration > 0.0:
		map_notice_timer.start(duration)
	else:
		map_notice_timer.stop()

func add_inspected_waypoint() -> void:
	if inspection_location.is_empty():
		return
	snapshot()
	var waypoint: Dictionary = BathysPlan.waypoint_at_poi(inspection_location)
	apply_route_defaults(waypoint)
	waypoint["name"] = tr(str(waypoint["name"]))
	if not inspection_location.has("id"):
		waypoint["poiId"] = null
		waypoint["name"] = tr("Interpolated waypoint") if inspection_interpolated else tr("Survey waypoint")
	(plan["waypoints"] as Array).append(waypoint)
	dismiss_inspection()
	changed(true)

func new_plan() -> void:
	snapshot()
	plan = BathysPlan.empty(site)
	plan["name"] = tr(str(plan["name"]))
	plan["limits"] = load_limit_preferences()
	plan["routeDefaults"] = load_route_preferences()
	playback_time = 0
	var name_input := find_child("PlanName", true, false) as LineEdit
	name_input.text = str(plan["name"])
	changed()

func set_playback_available(available: bool) -> void:
	for control: Control in playback_controls:
		control.visible = available
	# The contents scroll within the user's allocation. Simulation readiness
	# must never resize the map or reopen a collapsed panel.

func create_physiology_divider() -> BathysPanelDivider:
	var divider := BathysPanelDivider.new()
	divider.name = "PhysiologyDivider"
	divider.caption = "Playback"
	divider.icon = preload("res://Assets/Icons/lesson-chart.svg")
	divider.open_hint = "Open playback and dive physiology · click, tap or drag"
	divider.horizontal = true
	divider.drag_started.connect(func(at: Vector2) -> void:
		physiology_drag_origin = at
		physiology_drag_restore_height = physiology_panel_height
		physiology_drag_height = bottom_panel.size.y if bottom_panel.visible else 0.0)
	divider.dragged.connect(func(at: Vector2) -> void:
		resize_physiology_panel(physiology_drag_height + physiology_drag_origin.y - at.y))
	divider.toggle_requested.connect(toggle_physiology_panel)
	divider.nudged.connect(func(delta: float) -> void:
		if physiology_collapsed:
			if delta < 0: resize_physiology_panel(120)
		else: resize_physiology_panel(bottom_panel.size.y - delta))
	return divider

func toggle_physiology_panel() -> void:
	physiology_collapsed = not physiology_collapsed
	bottom_panel.visible = not learning_mode and not physiology_collapsed
	adapt_layout()

func resize_physiology_panel(extent: float) -> void:
	if extent <= 36:
		physiology_collapsed = true
		if bottom_divider.active:
			# Collapsing is one gesture: retain the size from before that drag.
			physiology_panel_height = physiology_drag_restore_height
			bottom_panel.custom_minimum_size.y = physiology_panel_height
	elif extent >= 72:
		physiology_collapsed = false
		physiology_panel_height = clampf(extent, 120, maxf(180, minf(650, page_scroll.size.y * 0.65)))
		bottom_panel.custom_minimum_size.y = physiology_panel_height
	bottom_panel.visible = not learning_mode and not physiology_collapsed
	adapt_layout()

func show_load_menu() -> void:
	var menu := PopupMenu.new()
	add_child(menu)
	menu.add_icon_item(load("res://Assets/Icons/folder.svg"), "Open plan file…", 0)
	menu.add_item("Saved plan on this device", 1)
	menu.set_item_disabled(1, not FileAccess.file_exists(PLAN_PATH))
	menu.id_pressed.connect(func(id: int) -> void:
		if id == 0:
			import_plan()
		else:
			load_plan())
	menu.popup_hide.connect(func() -> void: menu.queue_free())
	menu.position = Vector2i(get_global_mouse_position())
	menu.popup()

func load_limit_preferences() -> Dictionary:
	if FileAccess.file_exists(SETTINGS_PATH):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(SETTINGS_PATH))
		if parsed is Dictionary:
			var limits: Dictionary = BathysPlan.limits_for({"limits": parsed.get("limits", parsed)})
			if BathysPlan.validate_limits(limits).is_empty():
				return limits
	return BathysPlan.default_limits()

func open_settings() -> void:
	if is_instance_valid(settings_dialog):
		settings_dialog.queue_free()
	settings_dialog = ConfirmationDialog.new()
	settings_dialog.title = "Settings"
	settings_dialog.ok_button_text = "Apply"
	settings_dialog.dialog_hide_on_ok = false
	# Both pages scroll internally; their contents must not grow the modal beyond the screen.
	settings_dialog.wrap_controls = false
	add_child(settings_dialog)
	settings_inputs.clear()
	settings_route_inputs.clear()
	var tabs := TabContainer.new()
	tabs.name = "SettingsTabs"
	tabs.custom_minimum_size = Vector2(350, mini(500, maxi(300, int(get_viewport_rect().size.y) - 140)))
	settings_dialog.add_child(tabs)
	var scroll := ScrollContainer.new()
	scroll.name = "Dive settings"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	tabs.add_child(scroll)
	var body := VBoxContainer.new()
	body.custom_minimum_size.x = 330
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(body)
	var overlays := VBoxContainer.new()
	overlays.name = "Map overlays"
	tabs.add_child(overlays)
	var overlay_heading := HBoxContainer.new()
	overlays.add_child(overlay_heading)
	var overlay_title: Label = make_label("GPX overlays", 16, AQUA)
	overlay_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	overlay_heading.add_child(overlay_title)
	var load_gpx: Button = icon_button("folder", "Load GPX", import_gpx)
	load_gpx.name = "LoadGpx"
	overlay_heading.add_child(load_gpx)
	overlays.add_child(BathysUiStyle.wrapped("3D: 1 m above the terrain. GPX elevations are ignored.", 12))
	var overlay_scroll := ScrollContainer.new()
	overlay_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	overlay_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	overlays.add_child(overlay_scroll)
	gpx_list = VBoxContainer.new()
	gpx_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	overlay_scroll.add_child(gpx_list)
	gpx_status = BathysUiStyle.wrapped("", 12)
	overlays.add_child(gpx_status)
	refresh_gpx_list()
	tabs.tab_changed.connect(func(index: int) -> void:
		settings_dialog.ok_button_text = "Apply" if index == 0 else "Done"
		settings_dialog.get_cancel_button().visible = index == 0)
	body.add_child(make_label("GAS LIMITS", 16, AQUA))
	body.add_child(BathysUiStyle.wrapped("Oxygen, density and END limits flag warnings while playback continues."))
	var grid := GridContainer.new()
	grid.columns = 2
	body.add_child(grid)
	var limits: Dictionary = BathysPlan.limits_for(plan)
	for entry: Array in [["ppO2Min", "Minimum ppO₂", 0.01, 3.0, 0.01, "bar"], ["ppO2WorkingMax", "Working maximum ppO₂ / MOD", 0.01, 3.0, 0.01, "bar"], ["ppO2Max", "Maximum ppO₂", 0.01, 3.0, 0.01, "bar"], ["densityWarning", "Gas density warning", 0.1, 20.0, 0.1, "g/L"], ["densityMax", "Maximum gas density", 0.1, 20.0, 0.1, "g/L"], ["endMax", "Maximum END", 1.0, 100.0, 1.0, "m"]]:
		grid.add_child(form_label(str(entry[1])))
		var input := SpinBox.new()
		input.name = str(entry[0])
		input.min_value = float(entry[2])
		input.max_value = float(entry[3])
		input.step = float(entry[4])
		input.suffix = str(entry[5])
		input.value = float(limits[str(entry[0])])
		input.custom_minimum_size.x = 120
		configure_form_field(input, 30)
		grid.add_child(input)
		settings_inputs[str(entry[0])] = input
	body.add_child(make_label("NEW ROUTE EVENTS", 16, AQUA))
	body.add_child(BathysUiStyle.wrapped("Defaults apply to new waypoints and holds. Existing events keep their values."))
	var route_grid := GridContainer.new()
	route_grid.columns = 2
	body.add_child(route_grid)
	var route_defaults: Dictionary = BathysPlan.route_defaults_for(plan)
	for entry: Array in [["sacLPerMin", "Default SAC", 1.0, 100.0, 0.5, "L/min"], ["speedMPerMin", "Default swim speed", 1.0, 60.0, 0.5, "m/min"]]:
		route_grid.add_child(form_label(str(entry[1])))
		var input := SpinBox.new()
		input.name = "Default_" + str(entry[0])
		input.min_value = float(entry[2])
		input.max_value = float(entry[3])
		input.step = float(entry[4])
		input.suffix = str(entry[5])
		input.value = float(route_defaults[str(entry[0])])
		input.custom_minimum_size.x = 120
		configure_form_field(input, 30)
		route_grid.add_child(input)
		settings_route_inputs[str(entry[0])] = input
	settings_error = BathysUiStyle.wrapped("", 12, RED)
	settings_error.visible = false
	settings_error.custom_minimum_size.x = 330
	settings_error.size.x = 330
	body.add_child(settings_error)
	body.add_child(make_button("Reset limits to defaults", func() -> void:
		var defaults: Dictionary = BathysPlan.default_limits()
		for key: String in settings_inputs:
			(settings_inputs[key] as SpinBox).value = float(defaults[key])))
	body.add_child(make_button("New empty scenario", func() -> void:
		settings_dialog.hide()
		new_plan()))
	body.add_child(make_button("Educational use and limitations", func() -> void:
		settings_dialog.hide()
		show_educational_notice()))
	settings_dialog.confirmed.connect(func() -> void:
		if tabs.current_tab == 1:
			settings_dialog.hide()
			return
		var edited: Dictionary = {}
		for key: String in settings_inputs:
			var input: SpinBox = settings_inputs[key]
			input.apply()
			edited[key] = input.value
		var error: String = BathysPlan.validate_limits(edited)
		if not error.is_empty():
			settings_error.text = error
			settings_error.visible = true
			return
		var edited_defaults: Dictionary = {}
		for key: String in settings_route_inputs:
			var input: SpinBox = settings_route_inputs[key]
			input.apply()
			edited_defaults[key] = input.value
		error = BathysPlan.validate_route_defaults(edited_defaults)
		if not error.is_empty():
			settings_error.text = error
			settings_error.visible = true
			return
		if apply_limits(edited, true, edited_defaults):
			settings_dialog.hide())
	for child: Node in body.get_children():
		if child is Label:
			(child as Label).custom_minimum_size.x = 330
			(child as Label).size.x = 330
	var dialog_size := Vector2i(380, mini(590, int(get_viewport_rect().size.y) - 24))
	settings_dialog.popup_centered(dialog_size)
	await get_tree().process_frame
	if is_instance_valid(settings_dialog):
		tabs.reset_size()
		settings_dialog.reset_size()
		settings_dialog.size = dialog_size
		settings_dialog.position = (Vector2i(get_viewport_rect().size) - settings_dialog.size) / 2

func import_gpx() -> void:
	if gpx_batch_active: return
	if OS.has_feature("web"):
		gpx_callback = JavaScriptBridge.create_callback(on_gpx_callback)
		JavaScriptBridge.get_interface("window").bathysGpxImport = gpx_callback
		JavaScriptBridge.eval(GPX_PICKER_SCRIPT, true)
	else:
		var chooser := FileDialog.new()
		chooser.name = "GpxFileChooser"
		chooser.title = "Load GPX"
		chooser.access = FileDialog.ACCESS_FILESYSTEM
		chooser.file_mode = FileDialog.FILE_MODE_OPEN_FILES
		chooser.filters = PackedStringArray([tr("*.gpx ; GPX tracks")])
		settings_dialog.add_child(chooser)
		configure_file_directory(chooser)
		chooser.files_selected.connect(func(paths: PackedStringArray) -> void:
			load_gpx_files(paths)
			chooser.queue_free())
		chooser.canceled.connect(func() -> void: chooser.queue_free())
		chooser.popup_centered_ratio(0.8)

func on_gpx_callback(args: Array) -> void:
	if args.size() >= 3:
		if str(args[2]) == "begin":
			begin_gpx_batch()
			return
		if str(args[2]) == "end":
			finish_gpx_batch()
			return
		gpx_batch_filename = str(args[1]).get_file()
	if args.size() < 3 or str(args[2]) == "read":
		gpx_message("Could not read this GPX file.", true)
	elif str(args[2]) == "large":
		gpx_message("GPX file is too large (maximum 10 MB).", true)
	else: accept_gpx(str(args[0]), str(args[1]))

func configure_file_directory(chooser: FileDialog) -> void:
	if not last_file_directory.is_empty() and DirAccess.dir_exists_absolute(last_file_directory):
		chooser.current_dir = last_file_directory
	chooser.file_selected.connect(func(path: String) -> void: last_file_directory = path.get_base_dir())
	chooser.files_selected.connect(func(paths: PackedStringArray) -> void:
		if not paths.is_empty(): last_file_directory = paths[0].get_base_dir())
	chooser.canceled.connect(func() -> void: last_file_directory = chooser.current_dir)

func load_gpx_files(paths: PackedStringArray) -> void:
	if paths.is_empty(): return
	if paths.size() == 1:
		load_gpx_file(paths[0])
		return
	begin_gpx_batch()
	for path: String in paths:
		gpx_batch_filename = path.get_file()
		load_gpx_file(path)
	finish_gpx_batch()

func begin_gpx_batch() -> void:
	gpx_batch_active = true
	gpx_batch_loaded = 0
	gpx_batch_errors.clear()
	gpx_batch_outside = false
	gpx_batch_skipped = 0

func finish_gpx_batch() -> void:
	if not gpx_batch_active: return
	gpx_batch_active = false
	if gpx_batch_loaded > 0:
		refresh_gpx_maps()
		refresh_gpx_list()
	var message: String = tr("Loaded GPX files: %d") % gpx_batch_loaded
	if gpx_batch_skipped > 0: message += "\n" + tr("Invalid coordinates skipped: %d") % gpx_batch_skipped
	if gpx_batch_outside: message += "\n" + tr("Outside terrain coverage: shown in 2D only.")
	if not gpx_batch_errors.is_empty():
		message += "\n" + tr("GPX files not loaded: %d") % gpx_batch_errors.size()
		message += "\n" + "\n".join(gpx_batch_errors.slice(0, 3))
	gpx_message(message, not gpx_batch_errors.is_empty())
	if is_instance_valid(gpx_status): gpx_status.tooltip_text = "\n".join(gpx_batch_errors)

func load_gpx_file(path: String) -> bool:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		gpx_message("Could not read this GPX file.", true)
		return false
	if file.get_length() > BathysGpxOverlay.MAX_BYTES:
		gpx_message("GPX file is too large (maximum 10 MB).", true)
		return false
	return accept_gpx(file.get_as_text(), path.get_file())

func accept_gpx(text: String, filename: String = "Track.gpx") -> bool:
	var data: Dictionary = BathysGpxOverlay.parse(text)
	if not str(data["error"]).is_empty():
		gpx_message(data["error"], true)
		return false
	var waterline: float = float(plan["environment"]["waterlineAltitudeNf02M"])
	var geometry: Dictionary = BathysGpxOverlay.prepare(data, site, waterline)
	if not str(geometry["error"]).is_empty():
		gpx_message(geometry["error"], true)
		return false
	var item := {"name": filename.get_file(), "data": data, "geometry": geometry, "waterline": waterline,
		"visible": true, "color": BathysGpxOverlay.COLORS[next_gpx_color % BathysGpxOverlay.COLORS.size()]}
	next_gpx_color += 1
	gpx_overlays.append(item)
	if gpx_batch_active:
		gpx_batch_loaded += 1
		gpx_batch_outside = gpx_batch_outside or bool(geometry["outside"])
		gpx_batch_skipped += int(data["skipped"])
	else:
		refresh_gpx_maps()
		refresh_gpx_list()
	var message: String = tr("Loaded %s · %d points") % [item["name"], data["point_count"]]
	if int(data["skipped"]) > 0: message += "\n" + tr("Invalid coordinates skipped: %d") % int(data["skipped"])
	if geometry["outside"]: message += "\n" + tr("Outside terrain coverage: shown in 2D only.")
	gpx_message(message)
	return true

func gpx_message(message: String, error: bool = false) -> void:
	if gpx_batch_active:
		if error: gpx_batch_errors.append(gpx_batch_filename + ": " + tr(message))
		return
	status_label.text = tr(message)
	if is_instance_valid(gpx_status):
		gpx_status.tooltip_text = ""
		gpx_status.text = tr(message)
		gpx_status.add_theme_color_override("font_color", RED if error else BathysUiStyle.MUTED)

func refresh_gpx_maps() -> void:
	map.set_gpx_overlays(gpx_overlays)
	if lake != null: lake.set_gpx_overlays(gpx_overlays)

func set_gpx_visible(index: int, visible: bool) -> void:
	if index < 0 or index >= gpx_overlays.size(): return
	gpx_overlays[index]["visible"] = visible
	refresh_gpx_maps()
	refresh_gpx_list()

func remove_gpx(index: int) -> void:
	if index < 0 or index >= gpx_overlays.size(): return
	gpx_overlays.remove_at(index)
	refresh_gpx_maps()
	refresh_gpx_list()
	if is_instance_valid(gpx_status): gpx_status.text = ""

func refresh_gpx_list() -> void:
	if not is_instance_valid(gpx_list): return
	clear_children(gpx_list)
	if gpx_overlays.is_empty():
		gpx_list.add_child(BathysUiStyle.wrapped("Load a GPX file to display it on the map.", 12))
	for index: int in gpx_overlays.size():
		var item: Dictionary = gpx_overlays[index]
		var row := HBoxContainer.new()
		gpx_list.add_child(row)
		var swatch := ColorRect.new()
		swatch.custom_minimum_size.x = 4
		swatch.color = item["color"]
		row.add_child(swatch)
		var caption := make_label(item["name"], 12)
		caption.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		caption.tooltip_text = item["name"]
		row.add_child(caption)
		var eye: Button = icon_button("lesson-eye", "Show/hide GPX", func() -> void: set_gpx_visible(index, not bool(item["visible"])))
		eye.add_theme_constant_override("icon_max_width", 20)
		eye.toggle_mode = true
		eye.set_pressed_no_signal(item["visible"])
		row.add_child(eye)
		row.add_child(icon_button("trash", "Remove GPX", func() -> void: remove_gpx(index)))

func apply_limits(limits: Dictionary, persist: bool = true, route_defaults: Dictionary = {}) -> bool:
	if route_defaults.is_empty():
		route_defaults = BathysPlan.route_defaults_for(plan)
	if not BathysPlan.validate_limits(limits).is_empty() or not BathysPlan.validate_route_defaults(route_defaults).is_empty():
		return false
	snapshot()
	plan["limits"] = limits.duplicate(true)
	plan["routeDefaults"] = route_defaults.duplicate(true)
	if persist:
		var file := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
		if file != null:
			file.store_string(JSON.stringify({"limits": limits, "routeDefaults": route_defaults}))
			file.close()
		else:
			status_label.text = "Limits applied to this plan; could not save preferences on this device."
	changed()
	return true

func update_gas_gauges() -> void:
	var limits: Dictionary = BathysPlan.limits_for(plan)
	for key: String in range_gauges:
		var gauge: BathysGasRangeGauge = range_gauges[key]
		if key == "ppO2Bar":
			gauge.working_min = float(limits["ppO2Min"])
			gauge.working_max = float(limits["ppO2WorkingMax"])
			gauge.rest_max = float(limits["ppO2Max"])
			gauge.min_caption = "%.2f" % gauge.working_min
		elif key == "densityGPerL":
			gauge.working_max = float(limits["densityWarning"])
			gauge.rest_max = float(limits["densityMax"])
		else:
			gauge.working_max = float(limits["endMax"])
			gauge.rest_max = gauge.working_max
		gauge.chart_max = gauge.rest_max * 1.2
		gauge.working_caption = "%.2f" % gauge.working_max if key == "ppO2Bar" else "%.1f" % gauge.working_max
		gauge.rest_caption = "%.2f" % gauge.rest_max if key == "ppO2Bar" else "%.1f" % gauge.rest_max
		gauge.queue_redraw()

func capture_map_jpg() -> PackedByteArray:
	dismiss_inspection()
	map_notice.hide()
	divider_overlay.hide()
	var credit := ColorRect.new()
	credit.color = BG
	credit.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	credit.offset_top = -24
	credit.mouse_filter = Control.MOUSE_FILTER_IGNORE
	view_container.add_child(credit)
	var sources: String = "© swisstopo SWISSIMAGE"
	if view_3d:
		sources = site.bathymetry_source
	elif map.show_bathymetry:
		sources = site.bathymetry_source + " · " + sources
	var caption := make_label(tr("BATHYS · Educational model") + " · " + sources, 10)
	caption.position = Vector2(8, 4)
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	credit.add_child(caption)
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var screenshot: Image = get_viewport().get_texture().get_image()
	divider_overlay.visible = not learning_mode
	var rectangle := Rect2i(view_container.get_global_rect())
	var available := Rect2i(Vector2i.ZERO, screenshot.get_size())
	credit.queue_free()
	if not available.encloses(rectangle) or rectangle.size.x <= 0 or rectangle.size.y <= 0:
		show_map_notice("Scroll the map fully into view before exporting.")
		return PackedByteArray()
	return screenshot.get_region(rectangle).save_jpg_to_buffer(0.95)

func export_map_jpg() -> void:
	var bytes: PackedByteArray = await capture_map_jpg()
	if bytes.is_empty():
		return
	var filename: String = str(plan.get("name", "bathys-map")).validate_filename() + ".jpg"
	if OS.has_feature("web"):
		JavaScriptBridge.download_buffer(bytes, filename, "image/jpeg")
		status_label.text = "Map JPG download requested."
	else:
		var chooser := FileDialog.new()
		chooser.access = FileDialog.ACCESS_FILESYSTEM
		chooser.file_mode = FileDialog.FILE_MODE_SAVE_FILE
		chooser.filters = PackedStringArray([tr("*.jpg ; JPEG map view")])
		chooser.current_file = filename
		add_child(chooser)
		configure_file_directory(chooser)
		chooser.file_selected.connect(func(path: String) -> void:
			var file := FileAccess.open(path, FileAccess.WRITE)
			if file != null:
				file.store_buffer(bytes)
				file.close()
				status_label.text = "Map JPG saved."
			else:
				status_label.text = "Could not save the map JPG."
			chooser.queue_free())
		chooser.canceled.connect(func() -> void: chooser.queue_free())
		chooser.popup_centered_ratio()


func toggle_side_panel(tanks: bool) -> void:
	var panel: PanelContainer = left_panel if tanks else right_panel
	panel.visible = not panel.visible
	if not tanks and panel.visible:
		map_notice.hide()
	adapt_layout()

func create_panel_divider(tanks: bool) -> BathysPanelDivider:
	var divider := BathysPanelDivider.new()
	divider.name = "TankDivider" if tanks else "RouteDivider"
	divider.caption = "Tanks" if tanks else "Route"
	divider.icon = preload("res://Assets/Icons/cylinder.svg") if tanks else preload("res://Assets/Icons/event-swim.svg")
	divider.open_hint = "Open tanks · click, tap or drag" if tanks else "Open route and site details · click, tap or drag"
	divider.drag_started.connect(func(at: Vector2) -> void:
		panel_drag_origin = at
		var panel: PanelContainer = left_panel if tanks else right_panel
		panel_drag_extent = panel.size.y if panel.visible else 0.0
		side_drag_direction = 1.0 if panel.visible else -1.0)
	divider.dragged.connect(func(at: Vector2) -> void: resize_side_panel(tanks, at))
	divider.toggle_requested.connect(func() -> void: toggle_side_panel(tanks))
	divider.nudged.connect(func(distance: float) -> void:
		var at: Vector2 = divider.get_global_rect().get_center()
		var panel: PanelContainer = left_panel if tanks else right_panel
		var inward: bool = distance > 0 if tanks and not content_box.vertical else distance < 0
		if not panel.visible:
			if inward:
				toggle_side_panel(tanks)
			return
		if content_box.vertical:
			panel_drag_origin = at
			panel_drag_extent = panel.size.y
			side_drag_direction = 1.0
			at.y += distance
		else:
			at.x += distance
		resize_side_panel(tanks, at))
	return divider

func resize_side_panel(tanks: bool, at: Vector2) -> void:
	var panel: PanelContainer = left_panel if tanks else right_panel
	var extent: float
	if content_box.vertical:
		extent = panel_drag_extent + side_drag_direction * (at.y - panel_drag_origin.y)
	else:
		var bounds: Rect2 = content_box.get_global_rect()
		extent = at.x - bounds.position.x if tanks else bounds.end.x - at.x
	if extent <= 36:
		panel.hide()
	elif extent >= 72:
		panel.show()
		if content_box.vertical:
			if tanks:
				tank_panel_height = clampf(extent, 160, 700)
			else:
				route_panel_height = clampf(extent, 180, 800)
		else:
			var other: PanelContainer = right_panel if tanks else left_panel
			var other_width: float = other.size.x if other.visible else 0.0
			var maximum: float = maxf(275 if tanks else 370, content_box.size.x - other_width - 370)
			if tanks:
				tank_panel_width = clampf(extent, 275, maximum)
			else:
				route_panel_width = clampf(extent, 370, maximum)
	adapt_layout()

func load_route_preferences() -> Dictionary:
	if FileAccess.file_exists(SETTINGS_PATH):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(SETTINGS_PATH))
		if parsed is Dictionary:
			var defaults: Dictionary = BathysPlan.route_defaults_for(parsed)
			if BathysPlan.validate_route_defaults(defaults).is_empty():
				return defaults
	return BathysPlan.default_route_settings()

func apply_route_defaults(event: Dictionary) -> void:
	var defaults: Dictionary = BathysPlan.route_defaults_for(plan)
	event["sacLPerMin"] = float(defaults["sacLPerMin"])
	event["speedMPerMin"] = float(defaults["speedMPerMin"])

func update_language_button() -> void:
	language_button.icon = load("res://Assets/Icons/flag-" + I18n.language + ".svg")
	language_button.tooltip_text = "Language: French" if I18n.language == "fr" else "Language: English"

func show_language_menu() -> void:
	var menu := PopupMenu.new()
	add_child(menu)
	for index: int in 2:
		var code: String = "en" if index == 0 else "fr"
		menu.add_icon_check_item(load("res://Assets/Icons/flag-" + code + ".svg"), "English" if index == 0 else "Français", index)
		menu.set_item_checked(index, I18n.language == code)
	menu.id_pressed.connect(func(index: int) -> void: I18n.set_language("en" if index == 0 else "fr"))
	menu.popup_hide.connect(func() -> void: menu.queue_free())
	menu.position = Vector2i(language_button.get_global_rect().position + Vector2(0, language_button.size.y))
	menu.popup()

func _on_language_changed() -> void:
	update_language_button()
	(find_child("PlanName", true, false) as LineEdit).placeholder_text = tr("Scenario name")
	for input: Node in find_children("*", "SpinBox", true, false):
		if input.has_meta("source_suffix"):
			(input as SpinBox).suffix = tr(str(input.get_meta("source_suffix")))
	call_deferred("adapt_layout")
	update_saved_state()
	update_route_summaries()
	var route: Array = plan.get("waypoints", [])
	var switches: int = route.filter(func(item: Variant) -> bool: return item.get("kind") == "switch").size()
	route_count_label.text = tr("%d waypoints / holds · %d gas switches") % [route.size() - switches, switches]
	update_survey_readout()
	update_site_readout()
	update_tank_readouts()
	refresh_tissues()
	refresh_vitals()
	if feedback_label.visible and not simulation_busy:
		request_simulation()
	elif simulation_busy:
		status_label.text = "Updating simulation…"
	elif frames.is_empty():
		status_label.text = "Route empty · inspect the map to begin"
	else:
		status_label.text = "Simulation up to date"
	map.queue_redraw()
	for chart: BathysMetricGraph in graphs:
		chart.queue_redraw()

func editor_toggle(details: Control, expanded: Dictionary, item_id: String, target: Dictionary,
		tank: bool, name_input: LineEdit) -> Button:
	var button := Button.new()
	button.name = "EditorToggle"
	button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	button.custom_minimum_size.x = 34
	configure_form_field(button, 31)
	button.focus_mode = Control.FOCUS_ALL
	button.toggle_mode = true
	var edit_hint: String = "Edit tank" if tank else {"travel": "Edit waypoint", "hold": "Edit hold", "switch": "Edit gas switch"}.get(str(target.get("kind", "travel")), "Edit waypoint")
	var update_state: Callable = func() -> void:
		button.set_pressed_no_signal(details.visible)
		button.icon = load("res://Assets/Icons/check.svg" if details.visible else "res://Assets/Icons/tools.svg")
		button.tooltip_text = "Validate changes" if details.visible else edit_hint
	button.pressed.connect(func() -> void:
		if details.visible:
			# Commit text still focused in an input before validating the edited item.
			(name_input.get_meta("commit_edit") as Callable).call()
			for input: Node in details.find_children("*", "SpinBox", true, false):
				(input as SpinBox).apply()
			var error: String = validate_editor_target(target, tank)
			var error_label := details.get_node_or_null("EditorError") as Label
			if not error.is_empty():
				if error_label == null:
					error_label = BathysUiStyle.wrapped("", 12, RED)
					error_label.name = "EditorError"
					details.add_child(error_label)
				error_label.text = error
				error_label.show()
				status_label.text = error
				update_state.call()
				return
			if error_label != null:
				error_label.hide()
			if sim_debounce >= 0:
				apply_inline_changes(true)
			details.hide()
		else:
			details.show()
		expanded[item_id] = details.visible
		update_state.call())
	update_state.call()
	return button

func validate_editor_target(target: Dictionary, tank: bool) -> String:
	# Validate this item independently of unfinished settings in other cards.
	if not tank and target.get("kind") == "switch":
		for item: Dictionary in plan.get("tanks", []):
			if item.get("id") == target.get("tankId"):
				return ""
		return "Choose a valid gas for this switch."
	var draft: Dictionary = BathysPlan.empty(site)
	if tank:
		draft["tanks"] = [target.duplicate(true)]
		draft["initialTankId"] = str(target.get("id", ""))
	else:
		draft["waypoints"] = [target.duplicate(true)]
	return BathysPlan.validate(draft, false)

func route_index_by_id(event_id: String) -> int:
	var route: Array = plan.get("waypoints", [])
	for index: int in route.size():
		if str(route[index].get("id", "")) == event_id:
			return index
	return -1

func valid_route_drag(data: Variant) -> bool:
	return data is Dictionary and data.get("type") == "bathys_route_event" and data.get("owner") == get_instance_id() and route_index_by_id(str(data.get("id", ""))) >= 0

func route_boundary_at(at: Vector2) -> int:
	var route: Array = plan.get("waypoints", [])
	for index: int in route.size():
		var card := route_list.get_node_or_null("Route_" + str(index)) as Control
		if card != null and at.y < card.get_global_rect().get_center().y:
			return index
	return route.size()

func highlight_route_drop(boundary: int) -> void:
	route_drop_boundary = boundary
	for index: int in route_drop_slots.size():
		route_drop_slots[index].set_highlight(index == boundary)

func bind_route_drop_target(control: Control, drag_source: Callable = Callable()) -> void:
	control.set_drag_forwarding(
		drag_source,
		func(_at: Vector2, data: Variant) -> bool:
			if not valid_route_drag(data) or not (route_list.get_parent() as Control).get_global_rect().has_point(route_drag_position):
				return false
			highlight_route_drop(route_boundary_at(route_drag_position))
			return true,
		func(_at: Vector2, data: Variant) -> void:
			if valid_route_drag(data):
				reorder_route(str(data["id"]), route_boundary_at(route_drag_position)))

func reorder_route(event_id: String, boundary: int) -> void:
	var source: int = route_index_by_id(event_id)
	if source < 0:
		return
	var route: Array = plan["waypoints"]
	var destination: int = clampi(boundary, 0, route.size())
	if destination > source:
		destination -= 1
	if destination == source:
		return
	snapshot()
	var event: Variant = route.pop_at(source)
	route.insert(destination, event)
	changed(true)

func update_route_drag(delta: float) -> void:
	var scroll := route_list.get_parent() as ScrollContainer
	var bounds: Rect2 = scroll.get_global_rect()
	var mouse: Vector2 = route_drag_position
	if not bounds.has_point(mouse):
		highlight_route_drop(-1)
		return
	var direction: float = 0
	if mouse.y < bounds.position.y + 36:
		direction = -1
	elif mouse.y > bounds.end.y - 36:
		direction = 1
	if direction != 0:
		scroll.scroll_vertical += roundi(direction * 420 * delta)
	highlight_route_drop(route_boundary_at(mouse))

func finish_route_drag() -> void:
	route_drag_id = ""
	for surface: Control in route_drop_surfaces:
		if is_instance_valid(surface):
			surface.queue_free()
	route_drop_surfaces.clear()
	highlight_route_drop(-1)
	if route_refresh_pending:
		route_refresh_pending = false
		refresh_route()
		update_playback_route_card()

func bind_route_card_drop_targets(card: BathysRouteEventCard) -> void:
	for child: Node in card.find_children("*", "Control", true, false):
		if not child is Control:
			continue
		var control: Control = child
		if card.is_interactive_control(control):
			# Preserve native text selection, text drops, numeric gestures and buttons.
			control.mouse_filter = Control.MOUSE_FILTER_STOP
			control.set_drag_forwarding(Callable(), Callable(), Callable())
		else:
			if control is LineEdit:
				control.mouse_filter = Control.MOUSE_FILTER_IGNORE
				control.focus_mode = Control.FOCUS_NONE
			else:
				control.mouse_filter = Control.MOUSE_FILTER_PASS
			control.mouse_default_cursor_shape = Control.CURSOR_DRAG
			bind_route_drop_target(control, func(at: Vector2) -> Variant:
				return card._get_drag_data(card.get_global_transform().affine_inverse() * (control.get_global_transform() * at)))
		if control is LineEdit and control.editable:
			control.focus_mode = Control.FOCUS_ALL
			control.mouse_default_cursor_shape = Control.CURSOR_IBEAM

func focus_route_card(event_id: String) -> void:
	var index: int = route_index_by_id(event_id)
	var card := route_list.get_node_or_null("Route_" + str(index)) as Control
	if card != null:
		card.grab_focus()
		(route_list.get_parent() as ScrollContainer).ensure_control_visible(card)

func _input(event: InputEvent) -> void:
	if not route_drag_id.is_empty() and (event is InputEventMouseMotion or event is InputEventMouseButton):
		route_drag_position = event.global_position

func show_route_drop_surfaces() -> void:
	# Only during a route drag, transparent surfaces accept drops over fields too.
	# Ordinary text drags continue to use the native input controls unchanged.
	for index: int in (plan.get("waypoints", []) as Array).size():
		var card := route_list.get_node_or_null("Route_" + str(index)) as Control
		if card == null:
			continue
		var surface := Control.new()
		surface.name = "RouteDropSurface"
		surface.z_index = 1
		surface.mouse_filter = Control.MOUSE_FILTER_STOP
		surface.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		card.add_child(surface)
		bind_route_drop_target(surface)
		route_drop_surfaces.append(surface)
