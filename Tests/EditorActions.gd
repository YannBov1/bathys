extends SceneTree
var failures: int = 0
func check(ok: bool, message: String) -> void:
	if ok:
		print("EDITOR PASS: ", message)
	else:
		failures += 1
		push_error(message)
func _initialize() -> void:
	call_deferred("run")
func settle(app: Control) -> void:
	while app.simulation_busy:
		await process_frame
	await process_frame
func capture(path: String) -> void:
	if "--visual" in OS.get_cmdline_user_args():
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(path)

func run() -> void:
	root.size = Vector2i(1280, 1000)
	root.get_node("I18n").set_language("en", false)
	var app: Control = load("res://Main.tscn").instantiate()
	root.add_child(app)
	app.acknowledge_educational_use()
	await settle(app)
	app.plan = BathysPlan.example(app.site)
	app.refresh_all()
	app.request_simulation()
	await settle(app)
	var card: Control = app.route_list.get_node("Route_0")
	var button: Button = card.find_child("EditorToggle", true, false)
	var details: Control = card.find_child("InlineEditor", true, false)
	var name_input: LineEdit = card.find_child("name", true, false)
	check(button.text.is_empty() and button.icon.resource_path.ends_with("tools.svg") and not details.visible and not name_input.editable, "collapsed waypoint uses tools icon with read-only name")
	button.pressed.emit()
	check(details.visible and name_input.editable and button.icon.resource_path.ends_with("check.svg") and button.tooltip_text == "Validate changes", "opening waypoint switches to validate icon")
	var sac: SpinBox = details.find_child("sacLPerMin", true, false)
	sac.get_line_edit().text = "19.5"
	button.pressed.emit()
	check(not details.visible and app.plan["waypoints"][0]["sacLPerMin"] == 19.5 and button.icon.resource_path.ends_with("tools.svg"), "validate commits pending input and closes waypoint")
	await settle(app)
	card = app.tank_list.get_node("Tank_0")
	button = card.find_child("EditorToggle", true, false)
	details = card.find_child("InlineEditor", true, false)
	name_input = card.find_child("name", true, false)
	check(name_input.editable and not details.visible, "tank name is editable while the other fields are collapsed")
	var tank_id: String = app.plan["tanks"][0]["id"]
	name_input.text = "  Main cylinder  "
	name_input.text_submitted.emit(name_input.text)
	var start_gas: OptionButton = app.tank_list.find_child("initialTankId", true, false)
	check(app.plan["tanks"][0]["name"] == "Main cylinder" and start_gas.get_item_text(0) == "Main cylinder", "collapsed tank rename updates the plan and gas picker immediately")
	name_input.text = "  "
	name_input.focus_exited.emit()
	check(name_input.text == "Main cylinder" and app.plan["tanks"][0]["id"] == tank_id, "blank rename keeps the previous name and tank identity")
	name_input.text = "Back gas"
	name_input.focus_exited.emit()
	button.pressed.emit()
	var reserve: SpinBox = details.find_child("reserveGaugeBar", true, false)
	reserve.get_line_edit().text = "300"
	button.pressed.emit()
	check(details.visible and button.icon.resource_path.ends_with("check.svg") and details.get_node("EditorError").visible, "invalid tank stays open with inline validation error")
	reserve.get_line_edit().text = "50"
	button.pressed.emit()
	check(not details.visible and not details.get_node("EditorError").visible and button.icon.resource_path.ends_with("tools.svg"), "corrected tank validates and returns to tools icon")
	await settle(app)
	card = app.route_list.get_node("Route_2")
	button = card.find_child("EditorToggle", true, false)
	details = card.find_child("InlineEditor", true, false)
	button.pressed.emit()
	check(details.visible and details.find_child("holdSeconds", true, false) != null and button.icon.resource_path.ends_with("check.svg"), "holds use the same edit/validate flow")
	button.pressed.emit()
	card = app.route_list.get_node("Route_4")
	button = card.find_child("EditorToggle", true, false)
	details = card.find_child("InlineEditor", true, false)
	check(not details.visible, "gas selector starts collapsed")
	button.pressed.emit()
	var selector: OptionButton = details.find_child("tankId", true, false)
	check(details.visible and selector != null and button.icon.resource_path.ends_with("check.svg"), "gas switch exposes selector through tools icon")
	selector.select(0)
	selector.item_selected.emit(0)
	button.pressed.emit()
	check(not details.visible and app.plan["waypoints"][4]["tankId"] == app.plan["initialTankId"] and app.plan["waypoints"][4]["name"].contains("Back gas"), "gas selection and generated name validate together")
	root.get_node("I18n").set_language("fr", false)
	check(button.tr("Validate changes") == "Valider les modifications" and button.tr("Edit gas switch") == "Modifier le changement de gaz", "editor tooltips are available in French")
	root.size = Vector2i(390, 850)
	app.toggle_side_panel(true)
	for frame: int in 5:
		await process_frame
	app.page_scroll.scroll_vertical = 10000
	await process_frame
	check(name_input.size.y >= 44 and name_input.get_theme_font_size("font_size") >= 16, "phone tank name has a readable font and larger touch target")
	check(name_input.size.x > 200 and app.get_combined_minimum_size().x <= 390, "phone tank name has a wide row")
	await capture("res://Screenshots/tank-name-phone.png")
	var tank_toggle := name_input.get_parent().get_node("EditorToggle") as Button
	tank_toggle.pressed.emit()
	for frame: int in 4:
		await process_frame
	app.tank_list.get_parent().ensure_control_visible(reserve)
	await process_frame
	check(reserve.size.y >= 44 and reserve.get_line_edit().get_theme_font_size("font_size") >= 16, "phone numeric editor has readable text and larger targets")
	await capture("res://Screenshots/tank-fields-phone.png")
	app.open_settings()
	for frame: int in 4:
		await process_frame
	check(app.settings_dialog.size.x <= 390 and app.settings_inputs["ppO2Min"].get_line_edit().get_theme_font_size("font_size") >= 16, "French phone settings fit with larger fields")
	await capture("res://Screenshots/settings-fields-phone.png")
	app.settings_dialog.hide()
	root.get_node("I18n").set_language("en", false)
	await settle(app)
	print("EDITOR_CHECKS failures=", failures)
	app.queue_free()
	await process_frame
	quit(0 if failures == 0 else 1)
