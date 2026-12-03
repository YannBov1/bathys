class_name BathysCompressionDiagram
extends BathysEquipmentDiagram

const ROOM_K := 293.15
const GAMMA := 1.4
const MIN_VOLUME := 0.4
const COOLING_S := 2.4
const WALL_X := 26.0
const CYLINDER_Y := 105.0
const CYLINDER_H := 62.0
var volume: float = 1.0
var temperature: float = ROOM_K
var settling_delay: float = 0.0
var reset_button: Button

func _ready() -> void:
	super._ready()
	reset_button = Button.new()
	reset_button.icon = preload("res://Assets/Icons/undo.svg")
	reset_button.tooltip_text = "Reset the gas sample"
	reset_button.custom_minimum_size = Vector2(40, 36)
	reset_button.pressed.connect(func() -> void:
		volume = 1
		temperature = ROOM_K
		queue_redraw())
	add_child(reset_button)
	adapt()

func adapt() -> void:
	super.adapt()
	if is_instance_valid(reset_button):
		reset_button.position = Vector2(size.x - 51, 14)
		reset_button.size = reset_button.custom_minimum_size

func shaft_end() -> float: return size.x - 52

func travel(_index: int) -> PackedVector2Array:
	var length: float = shaft_end() - WALL_X
	return PackedVector2Array([Vector2(WALL_X + MIN_VOLUME * length, 190), Vector2(shaft_end(), 190)])

func setting(_index: int) -> float: return inverse_lerp(MIN_VOLUME, 1.0, volume)

func set_setting(_index: int, value: float) -> void:
	var next_volume: float = lerpf(MIN_VOLUME, 1.0, value)
	temperature *= pow(volume / next_volume, GAMMA - 1.0)
	volume = next_volume
	settling_delay = 0.25
	queue_redraw()

func pressure_bar() -> float: return temperature / (ROOM_K * volume)

func cool(delta: float) -> void:
	temperature = ROOM_K + (temperature - ROOM_K) * exp(-delta / COOLING_S)

func _process(delta: float) -> void:
	if not is_visible_in_tree() or dragging: return
	settling_delay = maxf(0.0, settling_delay - delta)
	if settling_delay > 0 or is_equal_approx(temperature, ROOM_K): return
	cool(delta)
	queue_redraw()

func draw_compression_chart() -> void:
	var graph: Rect2 = plot()
	var fast := PackedVector2Array()
	var room := PackedVector2Array()
	for i: int in 81:
		var x: float = i / 80.0
		var v: float = lerpf(MIN_VOLUME, 1.0, x)
		fast.append(plot_point(graph, x, pow(v, -GAMMA) / 4.0))
		room.append(plot_point(graph, x, 1.0 / (4.0 * v)))
	draw_polyline(fast, AMBER, 2.0, true)
	draw_polyline(room, AQUA, 2.0, true)
	var marker: Vector2 = plot_point(graph, setting(0), pressure_bar() / 4.0)
	draw_line(Vector2(marker.x, graph.end.y), marker, MUTED, 1, true)
	draw_circle(marker, 5, INK, true, -1, true)
	centered(Vector2(size.x * 0.28, 266), "Fast compression", AMBER)
	centered(Vector2(size.x * 0.74, 266), "At room temperature", AQUA)
	centered(Vector2(size.x / 2, 391), "Volume (L)", MUTED)
	words(Vector2(graph.position.x + 5, graph.end.y - 5), "bar", MUTED, 11)

func _draw() -> void:
	draw_panel()
	if size.x < 220: return
	var piston_x: float = handle(0).x
	var warmth: float = clampf((temperature - ROOM_K) / 130, -1, 1)
	var tint: Color = AQUA.lerp(AMBER, maxf(warmth, 0)).lerp(Color("98b8ff"), maxf(-warmth, 0))
	centered(Vector2(size.x * 0.2, 24), "Temperature", MUTED)
	centered(Vector2(size.x * 0.2, 53), number("%.0f °C", temperature - 273.15), tint, 19)
	centered(Vector2(size.x * 0.48, 24), "Pressure", MUTED)
	centered(Vector2(size.x * 0.48, 53), number("%.2f bar", pressure_bar()), AQUA, 19)
	var cylinder := Rect2(WALL_X, CYLINDER_Y, size.x - 45 - WALL_X, CYLINDER_H)
	draw_rect(cylinder, FRAME)
	draw_rect(Rect2(WALL_X, CYLINDER_Y, piston_x - WALL_X, CYLINDER_H), Color("124757").lerp(tint.darkened(0.51), absf(warmth)))
	draw_rect(cylinder, STEEL, false, 2)
	for i: int in 27:
		var x: float = lerpf(WALL_X + 7, piston_x - 6, fposmod(i * 0.61803, 1))
		var y: float = CYLINDER_Y + lerpf(7, CYLINDER_H - 7, fposmod(i * 0.41421, 1))
		draw_circle(Vector2(x, y), 2, tint, true, -1, true)
	var piston := Rect2(piston_x - 4, CYLINDER_Y + 2, 8, CYLINDER_H - 4)
	draw_rect(piston, INK)
	var mid: float = CYLINDER_Y + CYLINDER_H * 0.5
	draw_line(Vector2(piston_x + 4, mid), Vector2(cylinder.end.x + 12, mid), STEEL, 5, true)
	draw_line(Vector2(piston_x, cylinder.end.y), handle(0), STEEL, 1, true)
	if not dragging and absf(temperature - ROOM_K) > 1:
		var moving_out: bool = temperature > ROOM_K
		for i: int in 3:
			var x: float = lerpf(WALL_X + 10, piston_x - 9, (i + 1) / 4.0)
			var near_wall := Vector2(x, CYLINDER_Y - 4)
			var outside: Vector2 = near_wall - Vector2(0, lerpf(9, 27, clampf(absf(warmth), 0, 1)))
			arrow(near_wall if moving_out else outside, outside if moving_out else near_wall, tint, 1.8)
	centered(Vector2(size.x / 2, 224), number("%.2f L", volume), INK, 14)
	draw_grips()
	if comparison_visible: draw_compression_chart()
