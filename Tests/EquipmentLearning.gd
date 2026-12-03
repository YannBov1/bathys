extends "res://Tests/MapNavigation.gd"

func run() -> void:
	root.size = Vector2i(1440, 1050)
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
	view.select_lesson("diaphragm")
	await layout()
	var diaphragm: BathysDiaphragmDiagram = view.equipment_views["diaphragm"]["diagram"]
	check(diaphragm.is_visible_in_tree() and diaphragm.comparison_visible, "diaphragm opens with its chart")
	near(diaphragm.pressure_force(), 15, 0.001, "pressure difference times area gives the force")
	near(diaphragm.displacement(), 7.5, 0.001, "spring balances the pressure force")
	var start: Vector2 = diaphragm.global_position + diaphragm.handle(1)
	await touch(0, true, start)
	await move_touch(0, start - Vector2(0, 36))
	await touch(0, false, start - Vector2(0, 36))
	check(diaphragm.displacement() < 0 and not diaphragm.dragging, "raising opposite pressure reverses travel and touch releases")
	diaphragm.set_setting(0, 1)
	diaphragm.set_setting(1, 0)
	diaphragm.set_setting(2, 0)
	near(diaphragm.displacement(), 24, 0.001, "diaphragm stops at the end of its travel")
	diaphragm.grab_focus()
	await press(KEY_3)
	await press(KEY_RIGHT)
	check(diaphragm.stiffness() > 1.2 and diaphragm.active_grip == 2, "keyboard can select and stiffen the spring")
	diaphragm.set_setting(0, 0.75)
	diaphragm.set_setting(1, 0.375)
	diaphragm.set_setting(2, 0.4)
	await capture("res://Screenshots/equipment-diaphragm-en.png")

	view.select_lesson("restriction")
	await layout()
	var restriction: BathysRestrictionDiagram = view.equipment_views["restriction"]["diagram"]
	check(restriction.is_visible_in_tree() and restriction.comparison_visible, "restriction opens with its chart")
	check(restriction.flow_l_min(18, 110, true) > 0, "forward flow opens the check valve above cracking pressure")
	near(restriction.flow_l_min(18, 119, true), 0, 0.00001, "check valve stays shut below cracking pressure")
	near(restriction.flow_l_min(18, 130, true), 0, 0.00001, "check valve blocks reverse flow")
	start = restriction.global_position + restriction.handle(1)
	await touch(0, true, start)
	await move_touch(0, start - Vector2(0, 40))
	await touch(0, false, start - Vector2(0, 40))
	check(restriction.backpressure() > restriction.SUPPLY and not restriction.dragging, "touch can raise backpressure above supply")
	restriction.valve_button.button_pressed = false
	check(restriction.flow_l_min(restriction.opening_mm2(), restriction.backpressure(), restriction.valve_enabled) < 0, "bypassing the valve allows reverse flow")
	near(restriction.flow_l_min(0, 95, false), 0, 0.00001, "closing the restriction stops flow")
	await capture("res://Screenshots/equipment-restriction-en.png")
	restriction.valve_button.button_pressed = true
	restriction.set_setting(1, 0.34)

	view.select_lesson("compression")
	await layout()
	var compression: BathysCompressionDiagram = view.equipment_views["compression"]["diagram"]
	check(compression.is_visible_in_tree() and compression.comparison_visible, "compression opens with its chart")
	start = compression.global_position + compression.handle(0)
	var compressed_at: Vector2 = start + (compression.travel(0)[0] - compression.travel(0)[1]) * 0.8
	await touch(0, true, start)
	await move_touch(0, compressed_at)
	var volume: float = compression.volume
	var hot_pressure: float = compression.pressure_bar()
	check(volume < 0.6 and compression.temperature > compression.ROOM_K, "pushing the piston heats the gas")
	near(hot_pressure, pow(volume, -compression.GAMMA), 0.0001, "fast compression follows the adiabatic pressure curve")
	await touch(0, false, compressed_at)
	await create_timer(0.6).timeout
	check(compression.pressure_bar() < hot_pressure and compression.volume == volume, "released piston cools at fixed volume")
	compression.cool(30)
	near(compression.pressure_bar(), 1 / volume, 0.00001, "cooled pressure follows the room-temperature curve")
	view.presentation.chart_button.button_pressed = false
	await layout()
	check(not compression.comparison_visible and compression.is_visible_in_tree(), "chart toggle preserves the apparatus")
	view.presentation.chart_button.button_pressed = true
	await capture("res://Screenshots/equipment-compression-en.png")

	view.select_lesson("first_stage")
	await layout()
	var first: BathysFirstStageDiagram = view.equipment_views["first_stage"]["diagram"]
	check(first.is_visible_in_tree() and first.comparison_visible, "first stage opens with its chart")
	near(first.pressure_margin(0), first.SET_POINT, 0.00001, "first stage holds its set point at rest")
	start = first.global_position + first.handle(0)
	var inhale_at: Vector2 = first.global_position + first.wave_point(0.215)
	await touch(0, true, start)
	await move_touch(0, inhale_at)
	await touch(0, false, inhale_at)
	check(first.pressure_margin(first.breath) < first.SET_POINT and not first.dragging, "scrubbing to inhalation lowers hose pressure")
	await capture("res://Screenshots/equipment-first-stage-inhale-en.png")
	check(first.handle(0).y < first.wave_point(0).y, "the scrub marker follows the inhalation peak")
	var depth_widget: BathysLessonInstrument = view.presentation.widgets["depth"]
	var cylinder_widget: BathysLessonInstrument = view.presentation.widgets["cylinder_pressure"]
	check(depth_widget.kind == "depth" and cylinder_widget.kind == "gauge", "first stage reuses the diver and pressure instruments")
	depth_widget.grab_focus()
	var prior_ambient: float = first.ambient()
	await press(KEY_UP)
	check(first.ambient() > prior_ambient, "changing depth raises the ambient reference")
	var margin: float = first.pressure_margin(first.breath)
	cylinder_widget.grab_focus()
	await press(KEY_HOME)
	near(first.cylinder, 30, 0.00001, "pressure dial sets cylinder pressure")
	near(first.pressure_margin(first.breath), margin, 0.00001, "balanced first stage keeps its margin as cylinder pressure varies")
	near(first.pressure_margin(0.68), first.SET_POINT, 0.00001, "first stage recovers when demand ends")

	view.select_lesson("second_stage")
	await layout()
	var second: BathysSecondStageDiagram = view.equipment_views["second_stage"]["diagram"]
	check(second.is_visible_in_tree() and second.comparison_visible, "second stage opens with its chart")
	depth_widget = view.presentation.widgets["depth"]
	check(depth_widget.kind == "depth", "second stage reuses the diver instrument")
	depth_widget.grab_focus()
	await press(KEY_END)
	near(second.ambient(), 5, 0.00001, "second-stage depth instrument updates the ambient reference")
	check(second.inlet_opening(0.215) > 0.9 and second.exhaust_opening(0.215) == 0, "inhaling opens only the demand valve")
	check(second.inlet_opening(0.675) == 0 and second.exhaust_opening(0.675) > 0.9, "exhaling opens only the exhaust flap")
	check(second.inlet_opening(0.95) == 0 and second.exhaust_opening(0.95) == 0, "both valves close at rest")
	second.play_button.button_pressed = true
	await create_timer(0.15).timeout
	check(second.breath > 0, "play advances the breath cycle")
	var peak: Vector2 = second.global_position + second.wave_point(0.215)
	await touch(0, true, peak)
	await touch(0, false, peak)
	check(not second.play_button.button_pressed, "scrubbing pauses playback")
	near(second.breath, 0.215, 0.001, "tapping the breathing wave seeks directly")
	await capture("res://Screenshots/equipment-second-stage-inhale-en.png")
	second.set_setting(0, 0.675)
	await capture("res://Screenshots/equipment-second-stage-exhale-en.png")
	second.flood_button.pressed.emit()
	var initial_water: float = second.water
	var purge_at: Vector2 = second.purge_button.get_global_rect().get_center()
	await touch(0, true, purge_at)
	await create_timer(0.30).timeout
	check(second.purge_travel > 0.9 and second.demand_position() > 0.9 and second.exhaust_position() > 0.9, "purge mechanically opens demand and exhaust at rest")
	check(second.flushing and second.water < initial_water and second.breath == 0, "purge flushes water without advancing the breath")
	await capture("res://Screenshots/equipment-regulator-purge-en.png")
	await touch(0, false, purge_at)
	await create_timer(0.15).timeout
	check(second.purge_travel == 0 and not second.flushing and second.demand_position() == 0, "releasing purge lets the valve close")

	view.select_lesson("spg")
	await layout()
	var spg: BathysSpgDiagram = view.equipment_views["spg"]["diagram"]
	cylinder_widget = view.presentation.widgets["cylinder_pressure"]
	check(spg.is_visible_in_tree() and spg.comparison_visible and cylinder_widget.kind == "gauge", "SPG opens with its pressure dial and tube inset")
	cylinder_widget.grab_focus()
	await press(KEY_HOME)
	near(spg.pressure_input.value, 0, 0.001, "pressure dial reaches zero")
	await press(KEY_END)
	near(spg.pressure_input.value, 300, 0.001, "pressure dial reaches full scale")
	var root_point: Vector2 = spg.tube_point(0, 0)
	var initial_tip: Vector2 = spg.tube_point(1, 0)
	var previous_needle: float = spg.needle_angle(0)
	for i: int in range(1, 11):
		var pressure_fraction: float = i / 10.0
		check(spg.tube_point(0, pressure_fraction).is_equal_approx(root_point), "Bourdon inlet remains fixed")
		near(spg.tube_point(1, pressure_fraction).distance_to(spg.link_joint(pressure_fraction)), spg.LINK, 0.001, "gear linkage retains its length")
		var angle: float = spg.needle_angle(pressure_fraction)
		check(angle > previous_needle, "needle advances as the pressure rises")
		previous_needle = angle
	check(spg.tube_point(1, 1).distance_to(initial_tip) > 20, "tube tip motion is visible")
	await capture("res://Screenshots/equipment-spg-high-en.png")
	view.presentation.chart_button.button_pressed = false
	await layout()
	check(not spg.comparison_visible and cylinder_widget.is_visible_in_tree(), "closing the cross-section preserves the cutaway and dial")
	view.presentation.chart_button.button_pressed = true
	spg.pressure_input.value = 180

	view.select_lesson("bcd_inflator")
	await layout()
	var bcd: BathysBcdInflatorDiagram = view.equipment_views["bcd_inflator"]["diagram"]
	check(bcd.is_visible_in_tree() and bcd.buttons[0].is_visible_in_tree() and bcd.buttons[1].is_visible_in_tree(), "BCD opens with both valve buttons")
	var before_fill: float = bcd.volume_l
	var inflate_at: Vector2 = bcd.buttons[0].get_global_rect().get_center()
	await touch(0, true, inflate_at)
	await create_timer(0.32).timeout
	check(bcd.openings.x > 0.8 and bcd.openings.y == 0 and bcd.flowing and bcd.volume_l > before_fill, "holding inflate on touch opens only the supply valve and expands the bladder")
	await capture("res://Screenshots/equipment-bcd-inflate-en.png")
	await touch(0, false, inflate_at)
	var held_volume: float = bcd.volume_l
	await create_timer(0.15).timeout
	check(bcd.held_valve == -1 and not bcd.flowing and bcd.openings == Vector2.ZERO, "release reseats the valve and stops the airflow")
	near(bcd.volume_l, held_volume, 0.00001, "the bladder retains its volume after release")
	bcd.buttons[1].grab_focus()
	var space := InputEventKey.new()
	space.keycode = KEY_SPACE
	space.pressed = true
	Input.parse_input_event(space)
	await create_timer(0.32).timeout
	check(bcd.openings.y > 0.8 and bcd.openings.x == 0 and bcd.flowing and bcd.volume_l < held_volume, "holding Space on deflate opens only the vent and shrinks the bladder")
	await capture("res://Screenshots/equipment-bcd-deflate-en.png")
	space.pressed = false
	Input.parse_input_event(space)
	await layout()
	check(bcd.held_valve == -1 and not bcd.flowing, "keyboard release stops venting")
	bcd.air_load = (bcd.CAPACITY_L - 0.05) * (bcd.ambient_bar() + bcd.FABRIC_BAR)
	bcd.begin_hold(0)
	await create_timer(0.55).timeout
	near(bcd.volume_l, bcd.CAPACITY_L, 0.001, "the illustrative bladder capacity caps inflation")
	check(bcd.relief_pulse > 0, "continuing to inflate a full bladder opens the relief valve")
	await capture("res://Screenshots/equipment-bcd-relief-en.png")
	bcd.end_hold(0)
	bcd.air_load = 0.05 * (bcd.ambient_bar() + bcd.FABRIC_BAR)
	bcd.begin_hold(1)
	await create_timer(0.2).timeout
	near(bcd.volume_l, 0, 0.001, "bladder cannot deflate below zero")
	bcd.end_hold(1)
	bcd.air_load = 6.0 * (bcd.ambient_bar() + bcd.FABRIC_BAR)
	var surface_volume: float = bcd.volume_l
	depth_widget = view.presentation.widgets["depth"]
	check(depth_widget.kind == "depth", "BCD uses the diver depth instrument")
	bcd.depth_input.value = 20
	check(bcd.volume_l < surface_volume and bcd.bladder_bar() > 3 and bcd.ambient_bar() == 3, "descent compresses the closed bladder and raises both pressures")
	bcd.air_load = bcd.CAPACITY_L * (bcd.ambient_bar() + bcd.FABRIC_BAR)
	bcd.depth_input.value = 0
	near(bcd.bladder_bar() - bcd.ambient_bar(), bcd.RELIEF_BAR, 0.00001, "ascent vents excess gas at the relief differential")
	check(bcd.relief_pulse > 0, "the relief valve opens on ascent without pressing either button")
	bcd.air_load = 6.0 * (1 + bcd.FABRIC_BAR)

	view.select_lesson("compressor")
	await layout()
	var compressor: BathysCompressorDiagram = view.equipment_views["compressor"]["diagram"]
	check(compressor.is_visible_in_tree() and compressor.cooling_button.button_pressed, "compressor opens with intercooling enabled")
	var intake: Dictionary = compressor.stroke(0.25, 1, compressor.ROOM_K)
	var compression_stroke: Dictionary = compressor.stroke(0.68, 1, compressor.ROOM_K)
	var discharge: Dictionary = compressor.stroke(0.94, 1, compressor.ROOM_K)
	check(intake["intake"] and not intake["exhaust"], "downstroke opens the intake")
	check(not compression_stroke["intake"] and not compression_stroke["exhaust"] and compression_stroke["temperature"] > compressor.ROOM_K, "closed compression stroke heats trapped air")
	check(discharge["exhaust"] and not discharge["intake"], "high-pressure stroke opens the discharge valve")
	var cooled_temperature: float = compressor.second_inlet_k()
	compressor.cooling_button.button_pressed = false
	check(compressor.second_inlet_k() > cooled_temperature, "switching off cooling raises next-stage inlet temperature")
	compressor.cooling_button.button_pressed = true
	compressor.play_button.button_pressed = true
	var cycle_start: float = compressor.cycle
	await create_timer(0.15).timeout
	check(compressor.cycle != cycle_start, "play advances both compressor pistons")
	var compression_track: PackedVector2Array = compressor.travel(0)
	var transfer: Vector2 = compressor.global_position + compression_track[0].lerp(compression_track[1], 0.94)
	await touch(0, true, transfer)
	await touch(0, false, transfer)
	near(compressor.cycle, 0.94, 0.001, "touch seeks directly to compressor discharge")
	check(not compressor.play_button.button_pressed, "scrubbing pauses the compressor")
	await capture("res://Screenshots/equipment-compressor-discharge-en.png")

	view.select_lesson("repeat_dives")
	await layout()
	var repeat: BathysRepeatDivesDiagram = view.repeat_view["diagram"]
	check(repeat.is_visible_in_tree() and repeat.comparison_visible, "repeat dive opens with both comparison charts")
	check(repeat.dive_two[0].y > repeat.fresh[0].y and repeat.dive_two[0].z > 0, "Dive 2 starts with residual nitrogen and CNS carryover")
	check(repeat.dive_two[-1].w > repeat.fresh[-1].w and repeat.dive_two[-1].z > repeat.fresh[-1].z, "identical second exposure produces a greater modeled ceiling and CNS index")
	var carryover: Vector4 = repeat.dive_two[0]
	repeat.interval_input.value = 120
	check(repeat.dive_two[0].y < carryover.y and repeat.dive_two[0].z < carryover.z, "a longer surface interval reduces both carryovers")
	near(repeat.dive_two[0].z, carryover.z * 0.5, 0.001, "CNS recovery uses a 90 minute half-life")
	repeat.interval_input.value = 30
	var repeat_start: Vector2 = repeat.global_position + repeat.travel(2)[0]
	await touch(0, true, repeat_start)
	await touch(0, false, repeat_start)
	near(repeat.scrub, 0, 0.001, "touch can inspect the start of the second dive")
	repeat.set_setting(2, 1)
	var initial_fresh: PackedVector4Array = repeat.fresh.duplicate()
	var dive_1_corner: Vector2 = repeat.global_position + repeat.handle(0)
	await touch(0, true, dive_1_corner)
	await move_touch(0, dive_1_corner + Vector2(14, 7))
	await touch(0, false, dive_1_corner + Vector2(14, 7))
	check(repeat.depths.x > 30 and repeat.bottoms.x > 20 and repeat.depths.y == 30 and repeat.bottoms.y == 20, "dragging the first profile edits its depth and bottom time independently")
	check(repeat.dive_two[0].z > carryover.z and repeat.fresh == initial_fresh, "Dive 1 profile affects carryover while the fresh Dive 2 stays unchanged")
	var edited_start: Vector4 = repeat.dive_two[0]
	repeat.grab_focus()
	await press(KEY_2)
	await press(KEY_UP)
	await press(KEY_LEFT)
	check(repeat.depths.y == 29 and repeat.bottoms.y == 19 and repeat.dive_two[0] == edited_start and repeat.fresh != initial_fresh, "keyboard edits only Dive 2 and updates its fresh comparison")
	var first_before_mix: Vector4 = repeat.dive_one[-1]
	var fresh_before_mix: Vector4 = repeat.fresh[-1]
	repeat.oxygen[1].value = 26
	repeat.helium[1].value = 30
	check(repeat.gas_mix(1)["he"] == 0.3 and repeat.dive_one[-1] == first_before_mix and repeat.fresh[-1].z < fresh_before_mix.z, "Dive 2 gas changes its CNS result independently of Dive 1")
	repeat.oxygen[0].value = 28
	check(repeat.dive_one[-1].z < first_before_mix.z and repeat.dive_two[0].z < edited_start.z, "Dive 1 gas changes the CNS carried into Dive 2")
	await capture("res://Screenshots/repeat-dives-en.png")

	i18n.set_language("fr", false)
	root.size = Vector2i(390, 900)
	await layout()
	check(repeat.is_visible_in_tree() and view.get_combined_minimum_size().x <= 390, "French repeat dive lesson fits a phone")
	await capture("res://Screenshots/repeat-dives-fr-phone.png")
	for key: String in BathysLearningView.EQUIPMENT:
		view.select_lesson(key)
		await layout()
		check(view.get_combined_minimum_size().x <= 390, "phone lesson fits: " + key)
		check(view.presentation.hint.text != tr(view.presentation.hint.text), "interaction hint is translated: " + key)
		await capture("res://Screenshots/equipment-" + key + "-fr-phone.png")
		view.presentation.note_button.button_pressed = true
		await layout()
		var notes: Array[Control] = view.equipment_views[key]["notes"]
		check(notes[0].visible and notes[1].visible and view.source_button.visible, "information toggle reveals equations, explanation and references")
		view.presentation.note_button.button_pressed = false
	check(JSON.stringify(app.plan) == scenario, "equipment experiments leave the dive scenario untouched")
	i18n.set_language("en", false)
	app.queue_free()
	await layout()
	print("EQUIPMENT LEARNING failures=", failures)
	quit(1 if failures else 0)

func press(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	Input.parse_input_event(event)
	await layout()
