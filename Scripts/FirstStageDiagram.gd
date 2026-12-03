class_name BathysFirstStageDiagram
extends BathysRegulatorDiagram

const SET_POINT := 9.5
const MAX_DROOP := 0.85
var cylinder: float = 180.0
var cylinder_input: HSlider

func _ready() -> void:
	super._ready()
	cylinder_input = instrument_source(30, 220, 1, cylinder)
	cylinder_input.value_changed.connect(func(value: float) -> void:
		cylinder = value
		queue_redraw())

static func pressure_margin(phase: float) -> float:
	return SET_POINT - MAX_DROOP * maxf(0, effort(phase))

func draw_chart() -> void:
	var graph: Rect2 = plot(CHART_TOP)
	var water_y: float = ambient() / 16
	draw_line(plot_point(graph, 0, water_y), plot_point(graph, 1, water_y), WATER_INK, 2, true)
	var points := PackedVector2Array()
	for i: int in 81:
		var at: float = i / 80.0
		points.append(plot_point(graph, at, (ambient() + pressure_margin(at)) / 16))
	draw_polyline(points, AQUA, 2, true)
	var marker: Vector2 = plot_point(graph, breath, (ambient() + pressure_margin(breath)) / 16)
	draw_line(Vector2(marker.x, graph.position.y), Vector2(marker.x, graph.end.y), MUTED, 1, true)
	draw_circle(marker, 4.5, INK)
	centered(Vector2(size.x * 0.27, CHART_TOP - 8), "Ambient pressure", WATER_INK)
	centered(Vector2(size.x * 0.73, CHART_TOP - 8), "Hose pressure", AQUA)
	centered(Vector2(size.x / 2, graph.end.y + 20), "Breath cycle", MUTED)
	words(Vector2(graph.position.x + 5, graph.position.y + 13), "bar abs.", MUTED, 11)

func _draw() -> void:
	draw_panel()
	if size.x < 220: return
	var ambient_caption: String = tr("Ambient") + " " + number("%.1f bar", ambient())
	centered(Vector2(size.x * 0.5, 31), ambient_caption, WATER_INK)
	draw_set_transform(Vector2(0, -39))
	var left: float = 19
	var right: float = size.x - 19
	var center: float = size.x / 2
	var shell: float = minf(110.0, size.x * 0.25)
	var demand: float = maxf(0, effort(breath))
	var lift: float = 13 * demand
	var diaphragm := Vector2(center, 130)
	var neck: float = center - 12
	draw_rect(Rect2(center - shell, 89, shell * 2, 42), WATER)
	draw_rect(Rect2(center - shell, 130, shell * 2, 35), GAS)
	draw_rect(Rect2(left, 168, center + shell - left, 24), HIGH)
	draw_rect(Rect2(center + shell, 137, right - center - shell, 21), GAS)
	draw_rect(Rect2(center - shell, 89, shell * 2, 103), STEEL, false, 2)
	draw_rect(Rect2(left, 168, center - shell - left, 24), STEEL, false, 2)
	draw_rect(Rect2(center + shell, 137, right - center - shell, 21), STEEL, false, 2)
	draw_line(Vector2(center + shell, 138), Vector2(center + shell, 157), GAS, 3)
	draw_line(Vector2(center - shell, 170), Vector2(center - shell, 190), HIGH, 3)
	draw_line(Vector2(center - shell, 165), Vector2(neck, 165), STEEL, 4)
	draw_line(Vector2(center + 12, 165), Vector2(center + shell, 165), STEEL, 4)
	coil(Vector2(center, 94), diaphragm + Vector2(0, lift), 8)
	membrane(diaphragm, shell, lift)
	centered(Vector2(center - shell * 0.54, 120), "Diaphragm", INK, 11)
	centered(Vector2(center + shell * 0.53, 111), "Spring", AMBER, 11)
	draw_line(diaphragm + Vector2(0, lift), Vector2(center, 169 + lift), STEEL, 3, true)
	draw_rect(Rect2(center - 14, 166 + lift, 28, 5), AMBER)
	coil(Vector2(center, 172 + lift), Vector2(center, 190), 4)
	gas_path(PackedVector2Array([Vector2(left + 4, 180), Vector2(center - 18, 180),
		Vector2(center - 8, 166), Vector2(center + 16, 148), Vector2(right - 4, 148)]), AQUA, demand)
	words(Vector2(left, 157), "HP inlet", AMBER, 11)
	centered(Vector2(right - maxf(43, (right - center - shell) / 2), 124), "IP hose", AQUA, 11)
	centered(Vector2(size.x * 0.23, 210), "Valve open" if demand > 0.015 else "Valve shut", AMBER)
	centered(Vector2(size.x * 0.77, 210), number("+%.2f bar", pressure_margin(breath)), AQUA)
	draw_set_transform(Vector2.ZERO)
	draw_breath()
	if comparison_visible: draw_chart()
