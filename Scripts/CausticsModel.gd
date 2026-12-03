class_name BathysCausticsModel
extends RefCounted

const INDEX: float = 1.333
# xy: direction and spatial frequency, z: amplitude share, w: phase speed.
const WAVES := [
	Vector4(1.0, 0.16, 0.48, -1.0),
	Vector4(-0.38, 0.94, 0.40, 0.83),
	Vector4(0.80, -0.75, 0.33, 1.12),
	Vector4(1.57, 0.86, 0.17, -1.43),
	Vector4(-0.77, 1.66, 0.13, 1.35),
	Vector4(1.85, -0.64, 0.10, -1.54),
]
# 400, 450, 500, 550, 575, 600, 650 and 700 nm in fresh water near 20 °C (IAPWS).
const VISIBLE_INDICES := [1.3436, 1.3396, 1.3368, 1.3347, 1.3338, 1.3330, 1.3317, 1.3305]

static func water_index(sample: int, dispersion: float) -> float:
	return INDEX + (VISIBLE_INDICES[sample] - INDEX) * dispersion

static func height(x: float, z: float, amplitude: float, wavelength: float, phase: float) -> float:
	var k: float = TAU / wavelength
	var result: float = 0
	for wave: Vector4 in WAVES:
		result += wave.z * sin(k * (wave.x * x + wave.y * z) + wave.w * phase)
	return amplitude * result

static func trace(x: float, z: float, parameters: Dictionary, index: float = INDEX) -> Dictionary:
	var a: float = parameters["amplitude"]
	var wavelength: float = parameters["wavelength"]
	var phase: float = parameters["phase"]
	var angle: float = deg_to_rad(parameters["sun"])
	var incident := Vector3(sin(angle), -cos(angle), 0)
	var y: float = height(x, z, a, wavelength, phase)
	for iteration: int in (0 if is_zero_approx(angle) else 16):
		y = height(x + (0.5 - y) * tan(angle), z, a, wavelength, phase)
	var surface_x: float = x + (0.5 - y) * tan(angle)
	var k: float = TAU / wavelength
	var gradient := Vector2.ZERO
	for wave: Vector4 in WAVES:
		var argument: float = k * (wave.x * surface_x + wave.y * z) + wave.w * phase
		gradient += Vector2(wave.x, wave.y) * wave.z * cos(argument)
	gradient *= a * k
	var normal := Vector3(-gradient.x, 1, -gradient.y).normalized()
	var origin := Vector3(surface_x, y, z)
	var direction: Vector3 = refract(incident, normal, index)
	var floor_point: Vector3 = bed_hit(origin, direction, parameters["depth"])
	return {"surface": origin, "direction": direction, "floor": floor_point, "incident": incident, "normal": normal}

static func spectrum_bed_x(ray: Dictionary, depth: float, dispersion: float) -> PackedFloat32Array:
	var hits := PackedFloat32Array()
	for sample: int in VISIBLE_INDICES.size():
		var direction: Vector3 = refract(ray["incident"], ray["normal"], water_index(sample, dispersion))
		hits.append(bed_hit(ray["surface"], direction, depth).x)
	return hits

static func refract(incident: Vector3, normal: Vector3, index: float) -> Vector3:
	var cosine: float = -incident.dot(normal)
	var eta: float = 1 / index
	return eta * incident + (eta * cosine - sqrt(1 - eta * eta * (1 - cosine * cosine))) * normal

static func bed_hit(origin: Vector3, direction: Vector3, depth: float) -> Vector3:
	return origin + direction * ((-depth - origin.y) / direction.y)
