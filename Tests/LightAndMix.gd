extends "res://Tests/MapNavigation.gd"

func capture(path: String) -> void:
	await create_timer(0.25).timeout
	await super.capture(path)

func statistics(field: PackedFloat64Array) -> Vector2:
	var mean: float = 0
	for value: float in field: mean += value / field.size()
	var variance: float = 0
	for value: float in field: variance += pow(value - mean, 2) / field.size()
	return Vector2(mean, sqrt(variance) / mean)

func run() -> void:
	var p: Dictionary = {"amplitude": 0.0, "wavelength": 1.5, "depth": 2.0, "sun": 25.0, "phase": 0.0}
	var ray: Dictionary = BathysCausticsModel.trace(0, 0, p)
	near(ray["direction"].length(), 1, 1e-10, "refracted ray is normalized")
	near(ray["direction"].x, sin(deg_to_rad(25)) / 1.333, 1e-7, "flat-surface caustics model obeys Snell refraction")
	near(ray["floor"].y, -2, 1e-10, "ray reaches the chosen bed depth")
	p["sun"] = 0
	var flat: Vector2 = statistics(BathysCausticsModel.irradiance(p))
	p["amplitude"] = 0.06
	var waves: Vector2 = statistics(BathysCausticsModel.irradiance(p))
	print("CAUSTIC flat ", flat, " waves ", waves)
	check(flat.y < 0.08 and waves.y > flat.y + 0.1, "ripples concentrate rays while a flat surface stays nearly uniform")
	near(waves.x, 1, 0.06, "interior receiving area retains mean incident power")
	var optics := BathysUnderwaterOptics.new()
	var op: Dictionary = {"water": 2, "depth": 3.0, "range": 2.0, "torch": false}
	var red: Dictionary = optics.scene_rays(op, 2)
	var white: Dictionary = optics.scene_rays(op, 1)
	var image: Dictionary = optics.evaluate(op)
	near((red["reflected"][-1] - image["direct"][2]).length(), 0, 1e-6, "reflected ray endpoint agrees with the spectral image model")
	check(red["reflected"][0].x / maxf(1e-9, red["reflected"][0].y) > white["reflected"][0].x / maxf(1e-9, white["reflected"][0].y), "red fish changes the outgoing ray spectrum")
	check(red["reflected"][-1].length() < red["reflected"][0].length(), "object-to-eye light fades over the water path")
	op["torch"] = true
	op["power"] = 0.0
	var zero_torch: Dictionary = optics.scene_rays(op, 2)
	near(zero_torch["torch"][0].length(), 0, 1e-10, "zero torch power removes the visible torch beam")
	var mix: Dictionary = {"o2": 0.18, "n2": 0.37, "he": 0.45}
	var tissue: BathysTissue = BathysBuhlmannLessonModel.loaded_tissues(30, 12, mix)
	near(tissue.n2[0], 3.9373 * 0.37 + (0.9373 * 0.79 - 3.9373 * 0.37) * pow(0.5, 12.0 / 4), 1e-9, "nitrogen follows selected fraction and its half-time")
	near(tissue.he[0], 3.9373 * 0.45 * (1 - pow(0.5, 12.0 / 1.51)), 1e-9, "helium starts at zero and loads with helium half-time")
	var washed: BathysTissue = BathysBuhlmannLessonModel.loaded_tissues(0, 12, {"o2": 1.0, "n2": 0.0, "he": 0.0})
	check(washed.n2[0] > 0 and washed.n2[0] < 0.9373 * 0.79 and washed.he[0] == 0, "oxygen-only exposure washes out initial nitrogen rather than erasing it")
	root.size = Vector2i(1440, 1050)
	root.get_node("I18n").set_language("en", false)
	var app: Control = load("res://Main.tscn").instantiate()
	root.add_child(app)
	app.acknowledge_educational_use()
	await settle(app)
	var before: String = JSON.stringify(app.plan)
	var history: int = app.undo_stack.size()
	app.set_learning_mode(true)
	var view: BathysLearningView = app.learning_view
	view.presentation.note_button.button_pressed = false
	view.select_lesson("caustics")
	await layout()
	var caustics: BathysCausticsLesson = view.caustics_view
	check(caustics.visible and view.presentation.chart_button.button_pressed and caustics.diagram.comparison_visible, "caustics opens in Physics with its linked floor view")
	caustics.play_button.pressed.emit()
	var start: Vector2 = caustics.diagram.global_position + caustics.diagram.ripple_handle()
	await drag(start, start + Vector2(25, -12))
	check(caustics.params["amplitude"] > 0.08 and caustics.params["wavelength"] > 1.4, "dragging a ripple changes height and spacing")
	caustics.diagram.grab_focus()
	var depth_before: float = caustics.params["depth"]
	for code: int in [KEY_D, KEY_DOWN]:
		var key := InputEventKey.new()
		key.keycode = code
		key.pressed = true
		Input.parse_input_event(key)
		await layout()
	near(caustics.params["depth"], depth_before + 0.1, 1e-6, "keyboard selects and moves the receiving bed")
	var sun_before: float = caustics.params["sun"]
	start = caustics.diagram.global_position + caustics.diagram.sun_handle()
	await touch(0, true, start)
	await move_touch(0, start + Vector2(12, 0))
	await touch(0, false, start + Vector2(12, 0))
	check(caustics.params["sun"] < sun_before and not caustics.diagram.dragging, "touch adjusts sunlight and releases cleanly")
	caustics.change_parameter("depth", 2.5)
	caustics.change_parameter("sun", 0)
	caustics.flat_button.pressed.emit()
	near(caustics.params["amplitude"], 0, 1e-10, "flat-surface comparison removes wave focusing")
	await capture("res://Screenshots/caustics-flat-en.png")
	caustics.flat_button.pressed.emit()
	await capture("res://Screenshots/caustics-ripples-en.png")
	view.select_lesson("colour")
	await layout()
	var colour: BathysOpticsLesson = view.optics_view
	colour.fish_buttons[4].pressed.emit()
	colour.params["torch"] = true
	colour.params["depth"] = 3
	colour.params["range"] = 6
	colour.flush_update()
	colour.plots.adapt()
	check(colour.params["material"] == 7 and colour.result.has("scene_rays"), "fish swatches update the ray demonstration")
	await capture("res://Screenshots/colour-blue-rays-en.png")
	colour.fish_buttons[1].pressed.emit()
	colour.flush_update()
	await capture("res://Screenshots/colour-red-rays-en.png")
	view.select_lesson("buhlmann")
	await layout()
	var lesson: BathysBuhlmannLesson = view.buhlmann_view
	lesson.inputs["oxygen"].value = 18
	lesson.inputs["helium"].value = 45
	await layout()
	check(view.presentation.widgets["mixture"] is BathysLessonGasMixture, "Bühlmann exposes a segmented gas instrument")
	view.lesson_scroll.ensure_control_visible(view.presentation.widgets["mixture"])
	await layout()
	var tank: BathysLessonGasMixture = view.presentation.widgets["mixture"]
	start = tank.global_position + Vector2(tank.size.x - 19, tank.divider(1))
	await drag(start, start - Vector2(0, 10))
	check(lesson.helium_percent > 45 and absf(lesson.gas()["o2"] + lesson.gas()["n2"] + lesson.gas()["he"] - 1) < 1e-9, "dragging the helium divider normalizes the mixture")
	lesson.inputs["helium"].value = 45
	view.lesson_scroll.scroll_vertical = 0
	await layout()
	check(lesson.state["model"].he[0] > 0 and lesson.state["inspired_n2"] < lesson.state["inspired_he"], "selected mixture drives both tissue gases")
	lesson.seek_profile(5)
	var early_he: float = lesson.state["model"].he[0]
	lesson.seek_profile(15)
	check(lesson.state["model"].he[0] > early_he, "profile scrubbing recomputes helium loading")
	await capture("res://Screenshots/buhlmann-trimix-loading-en.png")
	lesson.set_stage(true)
	lesson.inputs["wait"].value = 10
	await layout()
	check(lesson.state["model"].he[0] > 0 and lesson.state["ceiling_m"] >= 0, "ascent preview includes helium in the mixed-gas ceiling")
	await capture("res://Screenshots/buhlmann-trimix-ascent-en.png")
	root.get_node("I18n").set_language("fr", false)
	root.size = Vector2i(390, 900)
	for topic: String in ["caustics", "colour", "buhlmann"]:
		view.select_lesson(topic)
		await layout()
		check(view.get_combined_minimum_size().x <= 390, "French phone layout fits: " + topic)
		await capture("res://Screenshots/new-light-" + topic + "-fr-phone.png")
	view.lesson_scroll.ensure_control_visible(view.presentation.widgets["mixture"])
	await layout()
	await capture("res://Screenshots/buhlmann-mixture-fr-phone.png")
	check(JSON.stringify(app.plan) == before and app.undo_stack.size() == history, "new teaching interactions preserve the dive scenario and history")
	root.get_node("I18n").set_language("en", false)
	app.queue_free()
	await layout()
	print("LIGHT AND MIX failures=", failures)
	quit(1 if failures else 0)
