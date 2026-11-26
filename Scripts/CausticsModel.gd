class_name BathysCausticsModel
extends RefCounted

const INDEX: float = 1.333

static func height(x: float, z: float, amplitude: float, wavelength: float, phase: float) -> float:
	var k: float = TAU / wavelength
	return amplitude * (sin(k * x - phase) + 0.6 * sin(0.73 * k * z + 0.7 * phase) + 0.2 * sin(1.7 * k * x + 0.9 * k * z - 0.9 * phase))

static func trace(x: float, z: float, parameters: Dictionary) -> Dictionary:
	var a: float = parameters["amplitude"]
	var wavelength: float = parameters["wavelength"]
	var phase: float = parameters["phase"]
	var angle: float = deg_to_rad(parameters["sun"])
	var incident := Vector3(sin(angle), -cos(angle), 0)
	var y: float = height(x, z, a, wavelength, phase)
	# Intersect parallel rays launched from an air plane; equal launch cells carry
	# equal incident power. Parameter bounds keep this fixed-point solve contractive.
	for iteration: int in (0 if absf(angle) < 1e-10 else 12):
		y = height(x + (0.5 - y) * tan(angle), z, a, wavelength, phase)
	var surface_x: float = x + (0.5 - y) * tan(angle)
	var k: float = TAU / wavelength
	var dx: float = a * k * (cos(k * surface_x - phase) + 0.34 * cos(1.7 * k * surface_x + 0.9 * k * z - 0.9 * phase))
	var dz: float = a * k * (0.438 * cos(0.73 * k * z + 0.7 * phase) + 0.18 * cos(1.7 * k * surface_x + 0.9 * k * z - 0.9 * phase))
	var normal := Vector3(-dx, 1, -dz).normalized()
	var cosine: float = -incident.dot(normal)
	var eta: float = 1 / INDEX
	var discriminant: float = 1 - eta * eta * (1 - cosine * cosine)
	var direction: Vector3 = eta * incident + (eta * cosine - sqrt(maxf(0, discriminant))) * normal
	var origin := Vector3(surface_x, y, z)
	var travel: float = (-float(parameters["depth"]) - y) / direction.y
	var floor_point: Vector3 = origin + direction * travel
	return {"surface": origin, "direction": direction, "floor": floor_point, "incident": incident, "normal": normal}

static func irradiance(parameters: Dictionary, resolution: int = 72, samples: int = 128) -> PackedFloat64Array:
	var field := PackedFloat64Array()
	field.resize(resolution * resolution)
	if absf(float(parameters["amplitude"])) < 1e-10:
		field.fill(1.0)
		return field
	var source_step: float = 10.0 / samples
	var pixel_step: float = 4.0 / resolution
	var sunlight: float = deg_to_rad(parameters["sun"])
	var source_centre: float = -0.5 * tan(sunlight) - float(parameters["depth"]) * tan(asin(sin(sunlight) / INDEX))
	var weight: float = source_step * source_step / (pixel_step * pixel_step)
	for row: int in samples:
		for column: int in samples:
			var ray: Dictionary = trace(source_centre - 5 + (column + 0.5) * source_step, -5 + (row + 0.5) * source_step, parameters)
			var floor_point: Vector3 = ray["floor"]
			var pixel := Vector2((floor_point.x + 2) / 4 * resolution - 0.5, (floor_point.z + 2) / 4 * resolution - 0.5)
			var ix: int = floori(pixel.x)
			var iz: int = floori(pixel.y)
			for oz: int in 2:
				for ox: int in 2:
					var xx: int = ix + ox
					var zz: int = iz + oz
					if xx < 0 or zz < 0 or xx >= resolution or zz >= resolution: continue
					field[zz * resolution + xx] += weight * (1 - absf(pixel.x - xx)) * (1 - absf(pixel.y - zz))
	# A fixed footprint regularizes finite sampling / ideal geometrical singularities.
	for pass_index: int in 2:
		var blurred: PackedFloat64Array = field.duplicate()
		for row: int in resolution:
			for column: int in resolution:
				var sum: float = 0
				for oz: int in range(-1, 2):
					for ox: int in range(-1, 2): sum += field[clampi(row + oz, 0, resolution - 1) * resolution + clampi(column + ox, 0, resolution - 1)] * (2 if ox == 0 else 1) * (2 if oz == 0 else 1)
				blurred[row * resolution + column] = sum / 16
		field = blurred
	return field
