extends "res://Tests/MapNavigation.gd"

func capture(path: String) -> void:
	await create_timer(0.25).timeout
	await super.capture(path)

func pattern_stats(diagram: BathysCausticsDiagram) -> Vector3:
	var field: Image = diagram.floor_view.get_texture().get_image()
	var sum: float = 0
	var sum_squares: float = 0
	var colour_spread: float = 0
	var count: int = 0
	for y: int in range(10, field.get_height() - 10, 3):
		for x: int in range(10, field.get_width() - 10, 3):
			var pixel: Color = field.get_pixel(x, y)
			sum += pixel.g
			sum_squares += pixel.g * pixel.g
			colour_spread += absf(pixel.r - pixel.b)
			count += 1
	var mean: float = sum / count
	return Vector3(mean, sqrt(maxf(0, sum_squares / count - mean * mean)), colour_spread / count)

func run() -> void:
	var p: Dictionary = {"amplitude": 0.0, "wavelength": 1.5, "depth": 2.0, "sun": 25.0, "phase": 0.0}
	var ray: Dictionary = BathysCausticsModel.trace(0, 0, p)
	near(ray["direction"].length(), 1, 1e-10, "refracted ray is normalized")
	near(ray["direction"].x, sin(deg_to_rad(25)) / 1.333, 1e-7, "flat-surface caustics model obeys Snell refraction")
	near(ray["floor"].y, -2, 1e-10, "ray reaches the chosen bed depth")
	var red_ray: Dictionary = BathysCausticsModel.trace(0, 0, p, BathysCausticsModel.water_index(7, 1))
	var blue_ray: Dictionary = BathysCausticsModel.trace(0, 0, p, BathysCausticsModel.water_index(1, 1))
	check(blue_ray["direction"].x < red_ray["direction"].x, "shorter wavelengths bend more towards the normal")
	check(BathysCausticsModel.water_index(2, 0) == BathysCausticsModel.water_index(0, 0), "white-light mode traces one refractive index")
	var spectrum: PackedFloat32Array = BathysCausticsModel.spectrum_bed_x(ray, p["depth"], 1)
	var enhanced: PackedFloat32Array = BathysCausticsModel.spectrum_bed_x(ray, p["depth"], 8)
	check(spectrum.size() == BathysCausticsDiagram.SPECTRUM.size(), "every displayed spectral colour has a traced wavelength")
	for i: int in range(1, spectrum.size()):
		check(spectrum[i] > spectrum[i - 1], "oblique flat-water hits are ordered violet to red")
	check(enhanced[-1] - enhanced[0] > spectrum[-1] - spectrum[0], "enhanced dispersion widens the fan")
	p["sun"] = 0
	var normal_ray: Dictionary = BathysCausticsModel.trace(0, 0, p)
	for hit: float in BathysCausticsModel.spectrum_bed_x(normal_ray, p["depth"], 8):
		near(hit, 0, 1e-8, "colours coincide at normal incidence")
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
	if "--visual" in OS.get_cmdline_user_args():
		var white_stats: Vector3 = pattern_stats(caustics.diagram)
		check(white_stats.y > 0.04 and white_stats.z < 0.001, "floor renderer concentrates white light into neutral filaments")
		caustics.dispersion_picker.select(1)
		caustics.dispersion_picker.item_selected.emit(1)
		await capture("res://Screenshots/caustics-natural-en.png")
		var natural_stats: Vector3 = pattern_stats(caustics.diagram)
		caustics.dispersion_picker.select(2)
		caustics.dispersion_picker.item_selected.emit(2)
		await capture("res://Screenshots/caustics-fringes-en.png")
		var enhanced_stats: Vector3 = pattern_stats(caustics.diagram)
		var active_spectral_passes: int = 0
		var white_balance := Vector3.ZERO
		for i: int in caustics.diagram.spectral_weights.size():
			white_balance += caustics.diagram.spectral_weights[i]
			if caustics.diagram.projections[i].visible: active_spectral_passes += 1
		check(active_spectral_passes == spectrum.size() and white_balance.is_equal_approx(Vector3.ONE), "overhead projects each wavelength with neutral summed light")
		check(natural_stats.z > white_stats.z + 0.002 and enhanced_stats.z > natural_stats.z, "dispersion separates the rendered colour bands, with stronger demonstration fringes")
		caustics.flat_button.pressed.emit()
		await capture("res://Screenshots/caustics-flat-fringes-en.png")
		var flat_stats: Vector3 = pattern_stats(caustics.diagram)
		check(flat_stats.x > 0.06 and flat_stats.y < 0.005 and flat_stats.z < 0.005, "flat water stays uniformly lit even with dispersion enabled")
		caustics.flat_button.pressed.emit()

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
	view.select_lesson("venturi")
	await layout()
	var venturi: BathysVenturiDiagram = view.venturi_diagram
	var original: float = venturi.throat_ratio
	var original_pressure: float = BathysVenturiDiagram.static_pressure(BathysVenturiDiagram.flow_speed(original))
	check(venturi.is_visible_in_tree() and venturi.comparison_visible, "equipment lesson opens with its linked chart")
	start = venturi.global_position + venturi.handle()
	await touch(0, true, start)
	await move_touch(0, start - Vector2(0, 4))
	await touch(0, false, start - Vector2(0, 4))
	check(venturi.throat_ratio < original and not venturi.dragging, "touch narrows the Venturi throat and releases")
	check(BathysVenturiDiagram.static_pressure(BathysVenturiDiagram.flow_speed(venturi.throat_ratio)) < original_pressure, "narrower throat has lower static pressure")
	venturi.grab_focus()
	var down := InputEventKey.new()
	down.keycode = KEY_DOWN
	down.pressed = true
	var narrow: float = venturi.throat_ratio
	Input.parse_input_event(down)
	await layout()
	check(venturi.throat_ratio > narrow, "keyboard opens the Venturi throat")
	view.presentation.chart_button.button_pressed = false
	await layout()
	check(not venturi.comparison_visible, "chart toggle leaves the flow scene operable")
	view.presentation.chart_button.button_pressed = true
	await capture("res://Screenshots/venturi-en.png")
	root.get_node("I18n").set_language("fr", false)
	root.size = Vector2i(390, 900)
	check(TranslationServer.translate("Turtle") == "Tortue", "Turtle has a French map label")
	for topic: String in ["caustics", "colour", "buhlmann"]:
		view.select_lesson(topic)
		await layout()
		check(view.get_combined_minimum_size().x <= 390, "French phone layout fits: " + topic)
		if topic == "caustics":
			caustics.dispersion_picker.select(1)
			caustics.dispersion_picker.item_selected.emit(1)
			await layout()
			check(caustics.diagram.panel(0).end.y <= caustics.diagram.panel(1).position.y, "phone stacks the spectrum detail above the floor view")
			check(TranslationServer.translate("Wavelength split (magnified)") == "Dispersion (agrandie)", "spectrum detail label is translated")
		await capture("res://Screenshots/new-light-" + topic + "-fr-phone.png")
	view.lesson_scroll.ensure_control_visible(view.presentation.widgets["mixture"])
	await layout()
	await capture("res://Screenshots/buhlmann-mixture-fr-phone.png")
	view.select_lesson("venturi")
	await layout()
	check(view.get_combined_minimum_size().x <= 390 and TranslationServer.translate("Scuba equipment") == "Matériel de plongée", "French equipment lesson fits a phone")
	await capture("res://Screenshots/venturi-fr-phone.png")
	check(JSON.stringify(app.plan) == before and app.undo_stack.size() == history, "new teaching interactions preserve the dive scenario and history")
	root.get_node("I18n").set_language("en", false)
	app.queue_free()
	await layout()
	print("LIGHT AND MIX failures=", failures)
	quit(1 if failures else 0)
