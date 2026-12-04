extends RefCounted

const POI_IDS := ["entrance", "fairy", "computer", "metal_grid"]
const DECISION_S := 720.0
const COLORS := [Color("71e5d9"), Color("ffb96f")]

var pois: Array[Dictionary] = []
var outbound: Array[Dictionary] = []
var returns: Array = []

func setup(site: BathysSite) -> bool:
	for id: String in POI_IDS:
		var found: bool = false
		for point: Dictionary in site.pois:
			if point.get("id") == id:
				pois.append(point)
				found = true
				break
		if not found: return false
	# Authored clocks and relative gas readings for the story. Map coordinates
	# come from the site, independently of the editable plan and simulator.
	outbound = [
		frame(0, 0, Vector2(100, 100)),
		frame(230, 1, Vector2(86, 89)),
		frame(DECISION_S, 2, Vector2(62, 73)),
	]
	rebuild_returns(false)
	return true

func frame(time_s: float, poi: int, gas: Vector2) -> Dictionary:
	return {"timeS": time_s, "latitudeDeg": pois[poi]["latitudeDeg"], "longitudeDeg": pois[poi]["longitudeDeg"], "gas": gas}

func rebuild_returns(slower: bool) -> void:
	var turn: Dictionary = outbound[-1]
	var direct: Array[Dictionary] = [
		turn,
		frame(1050 if slower else 1000, 1, Vector2(44, 59) if slower else Vector2(48, 62)),
		frame(1380 if slower else 1260, 0, Vector2(30, 49) if slower else Vector2(37, 53)),
	]
	var detour: Array[Dictionary] = [
		turn,
		frame(960, 3, Vector2(46, 62)),
		frame(1180 if slower else 1060, 3, Vector2(34, 52) if slower else Vector2(42, 59)),
		frame(1500 if slower else 1330, 1, Vector2(23, 45) if slower else Vector2(32, 51)),
		frame(1820 if slower else 1590, 0, Vector2(12, 37) if slower else Vector2(23, 44)),
	]
	returns = [direct, detour]

func sample(at: float, route_index: int) -> Dictionary:
	var track: Array[Dictionary] = outbound if at <= DECISION_S else returns[route_index]
	return sample_track(track, at)

static func sample_track(track: Array[Dictionary], at: float) -> Dictionary:
	for i: int in range(1, track.size()):
		var until: Dictionary = track[i]
		if at > float(until["timeS"]): continue
		var since: Dictionary = track[i - 1]
		var f: float = clampf(inverse_lerp(float(since["timeS"]), float(until["timeS"]), at), 0, 1)
		return {"latitudeDeg": lerpf(since["latitudeDeg"], until["latitudeDeg"], f),
			"longitudeDeg": lerpf(since["longitudeDeg"], until["longitudeDeg"], f),
			"gas": (since["gas"] as Vector2).lerp(until["gas"], f)}
	return track[-1]
