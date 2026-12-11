extends SceneTree
var failures: int = 0
func check(ok: bool, message: String) -> void:
	if ok:
		print("PANEL PASS: ", message)
	else:
		failures += 1
		push_error(message)
func _initialize() -> void:
	call_deferred("run")
func settle(app: Control) -> void:
	while app.simulation_busy:
		await process_frame
	await process_frame
	await process_frame
func run() -> void:
	root.size = Vector2i(1280, 900)
	var app: Control = load("res://Main.tscn").instantiate()
	root.add_child(app)
	app.acknowledge_educational_use()
	app.toggle_side_panel(true)
	app.toggle_side_panel(false)
	app.toggle_physiology_panel()
	await settle(app)
	var original_width: float = app.view_container.size.x
	app.toggle_side_panel(true)
	await process_frame
	await process_frame
	check(not app.left_panel.visible and app.view_container.size.x > original_width, "collapsing tanks expands the map")
	var left_hidden_width: float = app.view_container.size.x
	app.toggle_side_panel(false)
	await process_frame
	await process_frame
	check(not app.right_panel.visible and app.view_container.size.x > left_hidden_width, "collapsing both panels gives map full width")
	check(app.left_divider.is_visible_in_tree() and app.right_divider.is_visible_in_tree(), "edge resize handles remain accessible")
	app.toggle_side_panel(true)
	app.toggle_side_panel(false)
	await process_frame
	await process_frame
	check(app.left_panel.visible and app.right_panel.visible and is_equal_approx(app.view_container.size.x, original_width), "expanding panels restores original layout")
	app.on_poi_clicked(app.site.pois[1])
	app.add_inspected_waypoint()
	await settle(app)
	var existing: Dictionary = app.plan["waypoints"][0].duplicate(true)
	var defaults := {"sacLPerMin": 22.5, "speedMPerMin": 9.5}
	check(app.apply_limits(BathysPlan.default_limits(), false, defaults), "new route defaults apply atomically with settings")
	await settle(app)
	check(app.plan["waypoints"][0] == existing, "changing defaults preserves existing events")
	app.on_poi_clicked(app.site.pois[2])
	app.add_inspected_waypoint()
	await settle(app)
	check(app.plan["waypoints"][1]["sacLPerMin"] == 22.5 and app.plan["waypoints"][1]["speedMPerMin"] == 9.5, "new waypoint inherits SAC and swim speed")
	app.insert_event(1, false)
	await settle(app)
	check(app.plan["waypoints"][1]["kind"] == "hold" and app.plan["waypoints"][1]["sacLPerMin"] == 22.5, "inserted hold inherits default SAC")
	var restored: Dictionary = BathysPlan.from_json(JSON.stringify(app.plan), app.site)
	check(BathysPlan.route_defaults_for(restored) == defaults, "route defaults survive plan-file round trip")
	check(not app.apply_limits(BathysPlan.default_limits(), false, {"sacLPerMin": 0, "speedMPerMin": 9}), "invalid route defaults are rejected")
	check(app.metric_cards["depthM"].size.y <= 65, "ordinary metric card is at most 65 pixels tall")
	app.toggle_metric(7)
	await process_frame
	await process_frame
	check(app.metric_cards["ppO2Bar"].size.y <= 95, "gas guidance card stays compact")
	app.open_settings()
	await process_frame
	check(app.settings_route_inputs.size() == 2, "settings includes both route defaults")
	app.settings_dialog.hide()
	root.size = Vector2i(390, 844)
	app.adapt_layout()
	await process_frame
	var expanded_height: float = app.content_box.custom_minimum_size.y
	app.toggle_side_panel(true)
	app.toggle_side_panel(false)
	await process_frame
	check(app.content_box.custom_minimum_size.y < expanded_height and app.left_divider.is_visible_in_tree() and app.right_divider.is_visible_in_tree(), "narrow layout releases collapsed panel space and retains toggles")
	app.toggle_side_panel(true)
	app.toggle_side_panel(false)
	app.resize_physiology_panel(300)
	app.add_tank()
	app.add_tank()
	var trimix: Dictionary = app.plan["tanks"][0]
	trimix.merge({"o2": 0.18, "n2": 0.42, "he": 0.40}, true)
	check_counterdiffusion_rules()
	app.insert_event(2, true)
	await settle(app)
	check(app.plan["tanks"].size() == 2 and app.plan["waypoints"][2]["kind"] == "switch", "reset fixture includes tanks and all three route event types")
	var switch_card: Label = app.route_summaries[2]
	check("Burton 1:5" in switch_card.text and "BSAC" in switch_card.text and "Guideline exceeded" in switch_card.text, "switch at the preceding hold depth shows both checks on the route card")
	check("Burton 1:5" in app.feedback_label.text and "BSAC" in app.feedback_label.text and not app.frames.is_empty() and not app.play_button.disabled, "exceeded switch checks appear in simulation feedback while playback stays available")
	app.commit_inline(trimix, "he", 0.0)
	app.apply_inline_changes(true)
	await settle(app)
	check("outside this rule’s scope" in switch_card.text and "Guideline exceeded" not in switch_card.text, "editing the prior cylinder refreshes the card and clears the previous warning")
	app.set_bathymetry(true)
	app.map.pan = Vector2(30, 40)
	app.map.magnification = 1.4
	var plan_before: String = JSON.stringify(app.plan)
	var expected: Dictionary = app.plan.duplicate(true)
	expected["waypoints"] = []
	expected["tanks"] = []
	expected["initialTankId"] = ""
	var panel_state := [app.left_panel.visible, app.right_panel.visible, app.bottom_panel.visible, app.physiology_panel_height]
	var reset: Button = app.find_child("ResetWorkspace", true, false)
	reset.pressed.emit()
	await settle(app)
	check(app.plan == expected and app.frames.is_empty() and app.playback_time == 0, "Reset clears the route, tanks and playback")
	check(not app.view_3d and app.map.show_bathymetry and app.map.pan == Vector2(30, 40) and app.map.magnification == 1.4, "Reset preserves the 2D bathymetry view")
	check(panel_state == [app.left_panel.visible, app.right_panel.visible, app.bottom_panel.visible, app.physiology_panel_height], "Reset preserves panel layout")
	var history_count: int = app.undo_stack.size()
	reset.pressed.emit()
	check(app.undo_stack.size() == history_count, "Reset on an empty plan does not add an undo step")
	app.undo()
	await settle(app)
	check(JSON.stringify(app.plan) == plan_before, "one undo restores tanks and route together")
	app.show_3d()
	var default_target: Vector3 = app.lake.target
	var default_distance: float = app.lake.distance
	app.lake.pan_pixels(Vector2(30, 40))
	app.lake.zoom_by(1.4)
	var current_target: Vector3 = app.lake.target
	var current_distance: float = app.lake.distance
	app.redo()
	await settle(app)
	check(app.plan == expected and app.view_3d and app.lake.target == current_target and app.lake.distance == current_distance, "redo clears the plan while preserving the 3D camera")
	app.home_view()
	check(app.lake.target == default_target and app.lake.distance == default_distance and app.plan == expected, "Home resets the active camera")
	print("PANEL_WORKFLOW failures=", failures)
	app.queue_free()
	await process_frame
	quit(0 if failures == 0 else 1)

func check_counterdiffusion_rules() -> void:
	var before := {"n2": 0.35, "he": 0.45}
	var after := {"n2": 0.45, "he": 0.0}
	var boundary: Dictionary = BathysCounterdiffusion.evaluate(before, after, 5.0)
	check(boundary["burton_exceeded"] and not boundary["bsac_exceeded"], "at exactly 0.50 bar only Burton flags a 10-point rise over a 9-point allowance")
	check(BathysCounterdiffusion.evaluate(before, after, 6.0)["bsac_exceeded"], "the same switch deeper exceeds the BSAC pressure step")
	var equal: Dictionary = BathysCounterdiffusion.evaluate(before, {"n2": 0.44, "he": 0.0}, 5.0)
	check(equal["burton_applies"] and not equal["burton_exceeded"], "a nitrogen rise exactly one fifth of the helium drop meets Burton's boundary")
	var reverse: Dictionary = BathysCounterdiffusion.evaluate(after, before, 6.0)
	check(not reverse["burton_applies"] and reverse["bsac_exceeded"], "the reverse switch is outside Burton's scope and still has the absolute BSAC step")
