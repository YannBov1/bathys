class_name BathysCounterdiffusion
extends RefCounted

const BSAC_BAR := 0.5
const EPSILON := 1e-9

static func evaluate(before: Dictionary, after: Dictionary, ambient_bar: float) -> Dictionary:
	var n2_rise: float = float(after.get("n2", 0.79)) - float(before.get("n2", 0.79))
	var he_drop: float = float(before.get("he", 0.0)) - float(after.get("he", 0.0))
	var nitrogen_step: float = absf(n2_rise) * ambient_bar
	var burton_applies: bool = n2_rise > EPSILON and he_drop > EPSILON
	return {
		"n2_rise": n2_rise,
		"burton_limit": he_drop / 5.0,
		"burton_applies": burton_applies,
		"burton_exceeded": burton_applies and n2_rise > he_drop / 5.0 + EPSILON,
		"nitrogen_step": nitrogen_step,
		"bsac_exceeded": nitrogen_step > BSAC_BAR + EPSILON,
	}

static func burton_label(check: Dictionary) -> String:
	if not check["burton_applies"]: return BathysI18n.text("Burton 1:5 · outside this rule’s scope")
	return BathysI18n.text("Burton 1:5 · +%.1f pp N₂ / %.1f pp") % [check["n2_rise"] * 100, check["burton_limit"] * 100]

static func bsac_label(check: Dictionary) -> String:
	return BathysI18n.text("BSAC · ΔpN₂ %.2f / %.2f bar") % [check["nitrogen_step"], BSAC_BAR]
