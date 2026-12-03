extends BathysEquipmentDiagram

const MAX_ALTITUDE := 3500.0
const MAX_DEPTH := 40.0
const SEA_LEVEL := 1.01325
const WATER_BAR_PER_M := 0.0980665
const DIVER := preload("res://Assets/Icons/buoyancy-diver.svg")
const WATER := Color("145365")
var altitude_m: float = 2000

static func surface_pressure(altitude: float) -> float:
	return SEA_LEVEL * pow(1 - 0.0065 * altitude / 288.15, 5.2559)

func adapt() -> void:
	custom_minimum_size.y = 438 if comparison_visible else 294
	queue_redraw()

func _ready() -> void:
	super._ready()
	depth_m = 20
	tooltip_text = "Keys 1 and 2 select the lake and diver. Use up and down to move them."

func grip_count() -> int: return 2

func travel(index: int) -> PackedVector2Array:
	var x: float = size.x * (0.16 if index == 0 else 0.59)
	return PackedVector2Array([Vector2(x, 175), Vector2(x, 61)]) if index == 0 else PackedVector2Array([Vector2(x, 64), Vector2(x, 178)])

func setting(index: int) -> float:
	return altitude_m / MAX_ALTITUDE if index == 0 else depth_m / MAX_DEPTH

func set_setting(index: int, value: float) -> void:
	if index == 0: altitude_m = roundf(value * MAX_ALTITUDE / 50) * 50
	else: depth_m = roundf(value * MAX_DEPTH)
	queue_redraw()

func lake_position() -> Vector2: return Vector2(size.x * 0.48 * 0.62, handle(0).y)

func diver_position() -> Vector2: return Vector2(size.x * 0.51 + (size.x * 0.49 - 12) * 0.65, handle(1).y)

func hit_grip(at: Vector2) -> int:
	if at.distance_to(lake_position()) <= 23: return 0
	if at.distance_to(diver_position()) <= 23: return 1
	return super.hit_grip(at)

func draw_mountain() -> void:
	var width: float = size.x * 0.48
	var left := Vector2(12, 190)
	var ridge := PackedVector2Array([left, Vector2(width * 0.29, 109), Vector2(width * 0.58, 41), Vector2(width * 0.77, 92), Vector2(width - 4, 171), Vector2(width, 190)])
	draw_colored_polygon(ridge, Color("234754"))
	draw_polyline(ridge, STEEL, 1.2, true)
	draw_colored_polygon(PackedVector2Array([Vector2(width * 0.46, 70), ridge[2], Vector2(width * 0.70, 73), Vector2(width * 0.59, 63), Vector2(width * 0.54, 70)]), Color("bbd3d7"))
	var lake: Vector2 = lake_position()
	draw_dashed_line(handle(0) + Vector2(15, 0), lake - Vector2(13, 0), AQUA, 1, 4)
	draw_set_transform(lake, 0, Vector2(1, 0.25))
	draw_circle(Vector2.ZERO, 20, WATER, true, -1, true)
	draw_arc(Vector2.ZERO, 20, 0, TAU, 42, AQUA, 1.4, true)
	draw_set_transform(Vector2.ZERO)
	draw_line(Vector2(14, 176), Vector2(width - 3, 176), AXIS, 1, true)
	centered(Vector2(width * 0.5, 27), "Lake elevation", INK)
	centered(Vector2(width * 0.5, 219), number("%.0f m", altitude_m), AQUA, 18)

func draw_water() -> void:
	var left: float = size.x * 0.51
	var width: float = size.x * 0.49 - 12
	draw_rect(Rect2(left, 63, width, 128), WATER)
	draw_line(Vector2(left, 63), Vector2(left + width, 63), AQUA, 2, true)
	for depth: float in [0, 10, 20, 30, 40]:
		var y: float = lerpf(64, 178, depth / MAX_DEPTH)
		draw_line(Vector2(left + width - 17, y), Vector2(left + width - 6, y), STEEL, 1)
	var diver: Vector2 = diver_position()
	draw_dashed_line(handle(1) + Vector2(14, 0), diver - Vector2(17, 0), STEEL, 1, 4)
	draw_texture_rect(DIVER, Rect2(diver - Vector2(17, 17), Vector2(34, 34)), false)
	centered(Vector2(left + width * 0.5, 27), "Dive depth", INK)
	centered(Vector2(left + width * 0.5, 219), number("%.0f m", depth_m), AQUA, 18)

func draw_pressure_bars(surface: float, water: float) -> void:
	var right: float = size.x - 18
	var span: float = size.x - 36
	var scale: float = span / (SEA_LEVEL + WATER_BAR_PER_M * MAX_DEPTH)
	centered(Vector2(size.x / 2, 309), "Air + water pressure at depth", INK)
	for i: int in 2:
		var air: float = SEA_LEVEL if i == 0 else surface
		var y: float = 340 + i * 48
		words(Vector2(18, y - 5), "Sea level" if i == 0 else "Mountain lake", INK, 11)
		var value: String = number("%.2f bar", air + water) + "     " + number("%.2f", (air + water) / air) + "×"
		var value_width: float = ThemeDB.fallback_font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
		words(Vector2(right - value_width, y - 5), value, INK, 11)
		draw_rect(Rect2(18, y, span, 12), FRAME)
		draw_rect(Rect2(18, y, air * scale, 12), STEEL)
		draw_rect(Rect2(18 + air * scale, y, water * scale, 12), AQUA)
	centered(Vector2(size.x / 2, 422), "Grey: air    ·    Teal: water", MUTED, 11)

func _draw() -> void:
	draw_panel()
	if size.x < 220: return
	var surface: float = surface_pressure(altitude_m)
	var water: float = WATER_BAR_PER_M * depth_m
	draw_mountain()
	draw_water()
	draw_grips()
	centered(Vector2(size.x * 0.26, 244), "Surface pressure", MUTED)
	centered(Vector2(size.x * 0.75, 244), "Ascent pressure ratio", MUTED)
	centered(Vector2(size.x * 0.26, 269), number("%.2f bar", surface), INK, 16)
	centered(Vector2(size.x * 0.75, 269), number("%.2f", (surface + water) / surface) + "×", INK, 16)
	if comparison_visible: draw_pressure_bars(surface, water)
