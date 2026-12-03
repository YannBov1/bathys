extends "res://Tests/MapNavigation.gd"

func run() -> void:
	root.size = Vector2i(1280, 900)
	var i18n := root.get_node("I18n")
	i18n.set_language("en", false)
	var app: Control = load("res://Main.tscn").instantiate()
	root.add_child(app)
	app.acknowledge_educational_use()
	await settle(app)
	var scenario: String = JSON.stringify(app.plan)
	app.set_learning_mode(true)
	var view: BathysLearningView = app.learning_view
	view.presentation.note_button.button_pressed = false
	view.select_lesson("altitude_dives")
	await layout()
	var altitude = view.risk_views["altitude_dives"]["diagram"]
	check(altitude.is_visible_in_tree() and altitude.comparison_visible, "altitude opens with its linked comparison")
	var start: Vector2 = altitude.global_position + altitude.lake_position()
	await touch(0, true, start)
	await move_touch(0, start - Vector2(0, 31))
	await touch(0, false, start - Vector2(0, 31))
	check(altitude.altitude_m > 2500 and altitude.depth_m == 20 and not altitude.dragging, "touch raises the lake independently of depth")
	var air: float = altitude.surface_pressure(altitude.altitude_m)
	near(altitude.surface_pressure(0), 1.01325, 0.00001, "sea-level reference")
	near(altitude.surface_pressure(2000), 0.79495, 0.001, "standard pressure at 2000 m")
	var water: float = altitude.depth_m * altitude.WATER_BAR_PER_M
	check(air + water < altitude.SEA_LEVEL + water and (air + water) / air > (altitude.SEA_LEVEL + water) / altitude.SEA_LEVEL, "the same depth at elevation has lower absolute pressure and a larger ascent ratio")
	altitude.grab_focus()
	await press(KEY_2)
	await press(KEY_DOWN)
	check(altitude.depth_m > 20 and altitude.surface_pressure(altitude.altitude_m) == air, "keyboard changes the underwater depth independently of elevation")
	await capture("res://Screenshots/altitude-dives-en.png")

	view.select_lesson("gas_redundancy")
	await layout()
	var gas = view.risk_views["gas_redundancy"]["diagram"]
	check(gas.is_visible_in_tree() and gas.comparison_visible, "gas redundancy opens with its exit forecast")
	var ends: PackedVector2Array = gas.travel(0)
	await touch(0, true, gas.global_position + ends[0])
	await move_touch(0, gas.global_position + ends[0].lerp(ends[1], 0.5))
	await touch(0, false, gas.global_position + ends[0].lerp(ends[1], 0.5))
	check(gas.gas_remaining().is_equal_approx(Vector2(60, 60)), "turning uses one third from each diver")
	await click(gas.switches[1].get_global_rect().get_center())
	check(gas.gas_loss and gas.gas_remaining().is_equal_approx(Vector2(60, 0)) and gas.exit_margin() == 0, "sole supply loss consumes the team reserve on a normal exit")
	await click(gas.switches[2].get_global_rect().get_center())
	gas.grab_focus()
	for i: int in 13: await press(KEY_RIGHT)
	check(gas.exit_margin() == -30 and gas.exit_achieved() < 1 and gas.gas_remaining().is_zero_approx(), "slower shared exit stalls at gas exhaustion")
	await capture("res://Screenshots/gas-redundancy-en.png")
	await click(gas.switches[0].get_global_rect().get_center())
	check(gas.redundant and gas.buddy_gas_at_turn() == 30 and gas.exit_achieved() == 1 and gas.exit_margin() == 0, "the independent backup survives and supplies the missing gas")
	gas.set_setting(0, 0.25)
	check(gas.gas_remaining().is_equal_approx(Vector2(75, 75)), "backup configuration retains the same total starting supply")
	gas.set_setting(0, 0.5)

	root.size = Vector2i(390, 844)
	i18n.set_language("fr", false)
	for key: String in view.risk_views:
		view.select_lesson(key)
		await layout()
		var lesson_title: String = view.RISK_LESSONS[key]["title"]
		var scene: Control = view.risk_views[key]["diagram"]
		check(scene.is_visible_in_tree() and scene.size.x <= 390 and scene.size.x >= 290, "phone scene fits: " + key)
		check(tr(lesson_title) != lesson_title and tr(view.presentation.hint.text) != view.presentation.hint.text, "title and hint are translated: " + key)
		await capture("res://Screenshots/" + key + "-fr-phone.png")
		view.presentation.note_button.button_pressed = true
		await layout()
		var notes: Array[Control] = view.risk_views[key]["notes"]
		check(notes[0].is_visible_in_tree() and view.source_button.is_visible_in_tree(), "information and sources are available: " + key)
		view.presentation.note_button.button_pressed = false
	check(JSON.stringify(app.plan) == scenario, "the experiments leave the dive scenario untouched")
	app.queue_free()
	await layout()
	print("RISK LEARNING failures=", failures)
	quit(1 if failures else 0)

func press(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	for down: bool in [true, false]:
		event.pressed = down
		Input.parse_input_event(event)
		await layout()
