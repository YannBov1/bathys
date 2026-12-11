class_name BathysSimulation
extends RefCounted

static func tank_by_id(tanks: Array[Dictionary], tank_id: String) -> Dictionary:
	for tank: Dictionary in tanks:
		if str((tank["spec"] as Dictionary).get("id", "")) == tank_id:
			return tank
	return {}

static func capture(frames: Array[Dictionary], tanks: Array[Dictionary], model: BathysTissue,
		env: Dictionary, time_s: float, lat: float, lon: float, depth: float, tank_id: String,
		gf: float, ndl: Variant, tts: Variant, first_stop: Variant, cns: float, otu: float, used: float) -> void:
	var tank: Dictionary = tank_by_id(tanks, tank_id)
	var gas: Dictionary = tank["spec"] as Dictionary
	var surface: float = BathysPhysics.surface_bar(env)
	var ambient: float = BathysPhysics.ambient_bar(env, depth)
	var ceiling: PackedFloat64Array = model.ceiling(gf)
	var gauges: Array[float] = []
	for state: Dictionary in tanks:
		gauges.append(float(state["absoluteBar"]) - surface)
	frames.append({"timeS": time_s, "latitudeDeg": lat, "longitudeDeg": lon, "depthM": depth,
		"ambientBar": ambient, "tankId": tank_id, "tankGaugeBar": gauges,
		"ceilingM": BathysPhysics.depth_at_bar(env, ceiling[0]), "controllingCompartment": int(ceiling[1]),
		"leadingGf": model.leading_gf(), "currentGf": gf, "ndlS": ndl, "ttsS": tts,
		"firstStopM": first_stop, "cnsPercent": cns, "otu": otu,
		"ppO2Bar": float(gas.get("o2", 0.21)) * ambient,
		"densityGPerL": BathysPhysics.gas_density(gas, ambient, BathysPhysics.water_temp(env, depth)),
		"endM": BathysPhysics.end_m(gas, ambient), "waterTempC": BathysPhysics.water_temp(env, depth),
		"usedSurfaceL": used, "tissueN2Bar": model.n2.duplicate(), "tissueHeBar": model.he.duplicate()})

static func warn_once(warnings: Dictionary, code: String, message: String, event_index: int) -> void:
	if not warnings.has(code):
		warnings[code] = {"message": message, "eventIndex": event_index}

static func check_limits(frame: Dictionary, limits: Dictionary, warnings: Dictionary, event_index: int) -> void:
	var pp: float = frame["ppO2Bar"]
	var depth: float = frame["depthM"]
	if pp < float(limits["ppO2Min"]) and not warnings.has("oxygen_low"):
		warn_once(warnings, "oxygen_low", BathysI18n.text("ppO₂ %.2f bar at %.1f m is below the %.2f bar minimum.") % [pp, depth, limits["ppO2Min"]], event_index)
	if pp > float(limits["ppO2WorkingMax"]) and not warnings.has("mod"):
		warn_once(warnings, "mod", BathysI18n.text("Working MOD exceeded: ppO₂ %.2f bar at %.1f m (working limit %.2f bar).") % [pp, depth, limits["ppO2WorkingMax"]], event_index)
	if pp > float(limits["ppO2Max"]) and not warnings.has("oxygen_high"):
		warn_once(warnings, "oxygen_high", BathysI18n.text("ppO₂ %.2f bar at %.1f m exceeds the %.2f bar maximum.") % [pp, depth, limits["ppO2Max"]], event_index)
	if float(frame["densityGPerL"]) > float(limits["densityMax"]) and not warnings.has("density"):
		warn_once(warnings, "density", BathysI18n.text("Gas density %.1f g/L at %.1f m exceeds the %.1f g/L maximum.") % [frame["densityGPerL"], depth, limits["densityMax"]], event_index)
	if float(frame["endM"]) > float(limits["endMax"]) and not warnings.has("end"):
		warn_once(warnings, "end", BathysI18n.text("END %.1f m exceeds the %.1f m maximum.") % [frame["endM"], limits["endMax"]], event_index)

static func check_reserve(tank: Dictionary, surface: float, warnings: Dictionary, event_index: int) -> void:
	var gas: Dictionary = tank["spec"]
	var reserve: float = gas.get("reserveGaugeBar", 0.0)
	var code: String = "reserve:" + str(gas["id"])
	if reserve > 0 and float(tank["absoluteBar"]) - surface <= reserve and not warnings.has(code):
		warn_once(warnings, code, BathysI18n.text("%s has reached its reserve.") % gas.get("name", ""), event_index)

static func run(site: BathysSite, plan: Dictionary, yield_tree: SceneTree = null, cancelled: Callable = Callable()) -> Dictionary:
	var batch_started: int = Time.get_ticks_usec()
	var validation: String = BathysPlan.validate(plan)
	if not validation.is_empty():
		return {"error": validation, "frames": [], "legs": []}
	var limits: Dictionary = BathysPlan.limits_for(plan)
	var warnings: Dictionary = {}
	var gas_shortage: bool = false
	var env: Dictionary = plan["environment"] as Dictionary
	var surface: float = BathysPhysics.surface_bar(env)
	var tanks: Array[Dictionary] = []
	for entry: Variant in plan["tanks"]:
		var spec: Dictionary = entry as Dictionary
		tanks.append({"spec": spec, "absoluteBar": float(spec.get("startGaugeBar", 200.0)) + surface})
	var frames: Array[Dictionary] = []
	var legs: Array[Dictionary] = []
	var model := BathysTissue.new(surface)
	var time_s: float = 0.0
	var depth: float = 0.0
	var cns: float = 0.0
	var otu: float = 0.0
	var used: float = 0.0
	var lat: float = float(site.pois[0].get("latitudeDeg", site.origin_lat))
	var lon: float = float(site.pois[0].get("longitudeDeg", site.origin_lon))
	var ndl: Variant = null
	var tts: Variant = 0.0
	var first_stop: Variant = null
	var gf: float = float(plan.get("gfHigh", 0.85))
	var tank_id: String = str(plan.get("initialTankId", ""))
	capture(frames, tanks, model, env, time_s, lat, lon, depth, tank_id, gf, ndl, tts, first_stop, cns, otu, used)
	check_limits(frames[-1], limits, warnings, 0)
	var projection_counter: int = 0
	for event_index: int in (plan["waypoints"] as Array).size():
		var item: Variant = plan["waypoints"][event_index]
		if cancelled.is_valid() and bool(cancelled.call()):
			return {"cancelled": true}
		var waypoint: Dictionary = item as Dictionary
		var kind: String = str(waypoint.get("kind", "travel"))
		if kind == "switch":
			var next_tank: Dictionary = tank_by_id(tanks, str(waypoint.get("tankId", "")))
			var next_spec: Dictionary = next_tank["spec"] as Dictionary
			var prior_spec: Dictionary = tank_by_id(tanks, tank_id)["spec"]
			var icd: Dictionary = BathysCounterdiffusion.evaluate(prior_spec, next_spec, BathysPhysics.ambient_bar(env, depth))
			if icd["burton_exceeded"]:
				warn_once(warnings, "icd_burton_%d" % event_index, BathysCounterdiffusion.burton_label(icd) + " · " + BathysI18n.text("Guideline exceeded"), event_index)
			if icd["bsac_exceeded"]:
				warn_once(warnings, "icd_bsac_%d" % event_index, BathysCounterdiffusion.bsac_label(icd) + " · " + BathysI18n.text("Guideline exceeded"), event_index)
			check_reserve(next_tank, surface, warnings, event_index)
			tank_id = str(waypoint["tankId"])
			legs.append({"name": waypoint.get("name", "Gas switch"), "kind": "switch", "distanceM": 0.0,
				"bearingTrueDeg": 0.0, "startDepthM": depth, "targetDepthM": depth,
				"durationS": 0.0, "tankId": tank_id})
			var switched: Dictionary = BathysDeco.calculate(model, env, next_spec,
				float(plan["gfLow"]), float(plan["gfHigh"]), float(plan["ascentMPerMin"]))
			ndl = switched["ndlS"]
			tts = switched["ttsS"]
			first_stop = switched["firstStopM"]
			gf = float(switched["currentGf"])
			projection_counter = 0
			capture(frames, tanks, model, env, time_s, lat, lon, depth, tank_id, gf, ndl, tts, first_stop, cns, otu, used)
			check_limits(frames[-1], limits, warnings, event_index)
			if yield_tree != null and Time.get_ticks_usec() - batch_started >= 8000:
				await yield_tree.process_frame
				if cancelled.is_valid() and bool(cancelled.call()):
					return {"cancelled": true}
				batch_started = Time.get_ticks_usec()
			continue
		var target_lat: float = float(waypoint.get("latitudeDeg", lat))
		var target_lon: float = float(waypoint.get("longitudeDeg", lon))
		var target_depth: float = float(waypoint.get("targetDepthM", depth))
		var leg: PackedFloat64Array = BathysSite.leg(lat, lon, target_lat, target_lon)
		if kind == "hold" and (absf(target_depth - depth) > 0.01 or leg[0] > 0.5):
			return {"error": "A hold must stay at the preceding position and depth.", "frames": frames, "legs": legs, "eventIndex": event_index}
		var start_lat: float = lat
		var start_lon: float = lon
		var start_depth: float = depth
		var vertical_rate: float = float(plan["descentMPerMin"]) if target_depth >= depth else float(plan["ascentMPerMin"])
		var duration: float = float(waypoint.get("holdSeconds", 180.0)) if kind == "hold" else maxf(
			leg[0] / float(waypoint.get("speedMPerMin", 12.0)) * 60.0,
			absf(target_depth - depth) / vertical_rate * 60.0)
		if kind == "travel" and duration < 1.0:
			duration = 1.0
		if time_s + duration > 14400.0:
			return {"error": "Plan exceeds four hours.", "frames": frames, "legs": legs, "eventIndex": event_index}
		legs.append({"name": waypoint.get("name", "Waypoint"), "kind": kind, "distanceM": leg[0],
			"bearingTrueDeg": leg[1], "startDepthM": start_depth, "targetDepthM": target_depth,
			"durationS": duration, "tankId": tank_id})
		var tank: Dictionary = tank_by_id(tanks, tank_id)
		var gas: Dictionary = tank["spec"] as Dictionary
		var steps: int = ceili(duration)
		for k: int in range(1, steps + 1):
			var elapsed: float = minf(duration, k)
			var prior: float = minf(duration, k - 1)
			var dt: float = elapsed - prior
			if dt <= 0.0:
				continue
			var fraction: float = 1.0 if kind == "hold" else elapsed / duration
			var new_lat: float = start_lat if kind == "hold" else start_lat + (target_lat - start_lat) * fraction
			var new_lon: float = start_lon if kind == "hold" else start_lon + (target_lon - start_lon) * fraction
			var new_depth: float = target_depth if kind == "hold" else start_depth + (target_depth - start_depth) * fraction
			new_depth = clampf(new_depth, 0.0, maxf(start_depth, target_depth))
			var old_ambient: float = BathysPhysics.ambient_bar(env, depth)
			var new_ambient: float = BathysPhysics.ambient_bar(env, new_depth)
			var pp: float = float(gas.get("o2", 0.21)) * new_ambient
			var surface_l: float = float(waypoint.get("sacLPerMin", 18.0)) * (old_ambient + new_ambient) / (2.0 * surface) * dt / 60.0
			if maxf(depth, new_depth) > 0.001:
				var delivery: PackedFloat64Array = BathysPhysics.deliver_tank_gas(gas, float(tank["absoluteBar"]), surface_l,
					new_ambient, surface, float(env.get("surfaceTempC", 18.0)))
				tank["absoluteBar"] = delivery[0]
				used += delivery[1]
				check_reserve(tank, surface, warnings, event_index)
				var shortage_code: String = "gas:" + tank_id
				if delivery[1] < surface_l - 1e-5 and not warnings.has(shortage_code):
					gas_shortage = true
					warn_once(warnings, shortage_code, BathysI18n.text("%s cannot supply the gas needed at %.1f m.") % [gas.get("name", ""), new_depth], event_index)
			model.advance(new_ambient, dt, gas)
			if new_depth > 0.001:
				cns += BathysPhysics.cns_rate(pp) * dt
			else:
				cns *= exp(-log(2.0) * dt / 5400.0)
			otu += BathysPhysics.otu_rate(pp) * dt
			depth = new_depth
			lat = new_lat
			lon = new_lon
			time_s += dt
			projection_counter += 1
			if projection_counter >= 30 or k == steps:
				var projection: Dictionary = BathysDeco.calculate(model, env, gas,
					float(plan["gfLow"]), float(plan["gfHigh"]), float(plan["ascentMPerMin"]))
				ndl = projection["ndlS"]
				tts = projection["ttsS"]
				first_stop = projection["firstStopM"]
				gf = float(projection["currentGf"])
				projection_counter = 0
			capture(frames, tanks, model, env, time_s, lat, lon, depth, tank_id, gf, ndl, tts, first_stop, cns, otu, used)
			check_limits(frames[-1], limits, warnings, event_index)
			if yield_tree != null and Time.get_ticks_usec() - batch_started >= 8000:
				await yield_tree.process_frame
				if cancelled.is_valid() and bool(cancelled.call()):
					return {"cancelled": true}
				batch_started = Time.get_ticks_usec()
	if float(frames[-1]["depthM"]) < 0.01 and float(frames[-1]["ceilingM"]) > 0.01:
		warn_once(warnings, "ceiling", BathysI18n.text("The route surfaces with a decompression ceiling."), legs.size() - 1)
	return {"error": "", "frames": frames, "legs": legs, "durationS": time_s, "warnings": warnings.values(), "gasShortage": gas_shortage}

static func frame_index_at(frames: Array[Dictionary], time_s: float) -> int:
	var target: float = clampf(time_s, 0.0, float(frames[-1]["timeS"]))
	var lo: int = 0
	var hi: int = frames.size() - 1
	while lo < hi:
		var mid: int = (lo + hi + 1) / 2
		if float(frames[mid]["timeS"]) <= target:
			lo = mid
		else:
			hi = mid - 1
	return lo
