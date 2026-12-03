class_name BathysRegulatorDiagram
extends BathysEquipmentDiagram

const WATER := Color("153d56")
const GAS := Color("124957")
const HIGH := Color("582f28")
const WATER_INK := Color("a7c8f6")
const BREATH_Y := 196.0
const CHART_TOP := 254.0
var depth: float = 12.0
var depth_input: HSlider
var breath: float = 0.0
var flow_phase: float = 0.0
var play_button: Button

func _ready() -> void:
	super._ready()
	tooltip_text = "Drag along the breathing wave or use the arrow keys."
	depth_input = instrument_source(0, 40, 1, depth)
	depth_input.value_changed.connect(func(value: float) -> void:
		depth = value
		queue_redraw())
	play_button = Button.new()
	play_button.toggle_mode = true
	play_button.custom_minimum_size = Vector2(40, 36)
	play_button.toggled.connect(update_play_icon)
	add_child(play_button)
	update_play_icon(false)
	adapt()

func adapt() -> void:
	custom_minimum_size.y = 382 if comparison_visible else 233
	if is_instance_valid(play_button):
		play_button.position = Vector2(size.x - 52, BREATH_Y - 18)
		play_button.size = play_button.custom_minimum_size
	queue_redraw()

func update_play_icon(playing: bool) -> void:
	play_button.icon = preload("res://Assets/Icons/pause.svg") if playing else preload("res://Assets/Icons/play.svg")
	play_button.tooltip_text = "Pause breathing" if playing else "Animate breathing"
	queue_redraw()

func travel(_index: int) -> PackedVector2Array:
	return PackedVector2Array([Vector2(54, BREATH_Y), Vector2(size.x - 65, BREATH_Y)])

func setting(_index: int) -> float: return breath

func set_setting(_index: int, value: float) -> void:
	breath = value
	play_button.button_pressed = false
	queue_redraw()

func wave_point(phase: float) -> Vector2:
	return Vector2(lerpf(54.0, size.x - 65.0, phase), BREATH_Y - effort(phase) * 13)

func handle(_index: int) -> Vector2:
	return wave_point(breath)

func hit_grip(at: Vector2) -> int:
	var track: PackedVector2Array = travel(0)
	var band := Rect2(track[0] - Vector2(10, 22), Vector2(track[1].x - track[0].x + 20, 44))
	return 0 if band.has_point(at) else -1

func start_drag(index: int, at: Vector2) -> void:
	set_setting(index, clampf(inverse_lerp(travel(index)[0].x, travel(index)[1].x, at.x), 0, 1))
	super.start_drag(index, at)

func _process(delta: float) -> void:
	if not is_visible_in_tree() or not play_button.button_pressed: return
	breath = fposmod(breath + delta / 5.0, 1)
	flow_phase = fposmod(flow_phase + delta * 0.9, 1)
	queue_redraw()

static func effort(phase: float) -> float:
	if phase < 0.43: return sin(PI * phase / 0.43)
	if phase < 0.92: return -sin(PI * (phase - 0.43) / 0.49)
	return 0

func ambient() -> float: return 1.0 + depth / 10.0

func draw_breath(override_caption: String = "") -> void:
	var track: PackedVector2Array = travel(0)
	draw_texture_rect(preload("res://Assets/Icons/lesson-lungs.svg"), Rect2(13, BREATH_Y - 15, 31, 31), false)
	draw_line(track[0], track[1], AXIS, 1, true)
	var inhalation := PackedVector2Array()
	var exhalation := PackedVector2Array()
	for i: int in 33:
		var fraction: float = i / 32.0
		inhalation.append(wave_point(lerpf(0, 0.43, fraction)))
		exhalation.append(wave_point(lerpf(0.43, 0.92, fraction)))
	draw_polyline(inhalation, AQUA, 2, true)
	draw_polyline(exhalation, WATER_INK, 2, true)
	draw_line(wave_point(0.92), track[1], STEEL, 2, true)
	var at: Vector2 = handle(0)
	draw_circle(at, 6, FRAME, true, -1, true)
	draw_arc(at, 6, 0, TAU, 25, INK, 2, true)
	if has_focus(): draw_arc(at, 12, 0, TAU, 25, AQUA, 1.3, true)
	var action: String = "Inhale" if effort(breath) > 0.02 else ("Exhale" if effort(breath) < -0.02 else "Rest")
	centered(Vector2(size.x * 0.5, 225), override_caption if not override_caption.is_empty() else action, INK)

func coil(from: Vector2, to: Vector2, width: float) -> void:
	var line := PackedVector2Array([from])
	var side: Vector2 = (to - from).orthogonal().normalized() * width
	for i: int in range(1, 12):
		line.append(from.lerp(to, i / 12.0) + side * (1 if i % 2 else -1))
	line.append(to)
	draw_polyline(line, AMBER, 2, true)

func membrane(center: Vector2, half_width: float, flex: float) -> void:
	var points := PackedVector2Array()
	for i: int in 25:
		var x: float = i / 12.0 - 1.0
		points.append(center + Vector2(x * half_width, flex * (1 - x * x)))
	draw_polyline(points, INK, 3, true)

func gas_path(path: PackedVector2Array, tint: Color, amount: float) -> void:
	if amount <= 0.005: return
	for i: int in range(1, path.size()):
		var a: Vector2 = path[i - 1]
		var b: Vector2 = path[i]
		draw_line(a, b, Color(tint, 0.25), 2, true)
		var count: int = maxi(1, int(a.distance_to(b) / 18))
		for j: int in count:
			var at: Vector2 = a.lerp(b, fposmod((j + flow_phase) / count, 1))
			draw_circle(at, 1.7 + amount * 0.7, tint, true, -1, true)
		if a.distance_to(b) > 35: arrow(a.lerp(b, 0.61), a.lerp(b, 0.9), tint, 1.5)
