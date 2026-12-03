class_name BathysSpgDiagram
extends BathysEquipmentDiagram

const MAX_BAR := 300.0
const ROOT := Vector2(-44, 80)
const PIVOT := Vector2(28, 33)
const PINION := Vector2(-10, -25)
const REST_RADIUS := 85.0
const SWEEP := TAU * 245.0 / 360.0
const START_ANGLE := TAU * 115.0 / 360.0
const ARM := 38.0
const LINK := 56.0
const GEAR_RATIO := 5.0
const COPPER := Color("e49a66")
const BRASS := Color("bdc7ae")
var pressure_input: HSlider

func _ready() -> void:
	super._ready()
	focus_mode = Control.FOCUS_NONE
	tooltip_text = ""
	pressure_input = instrument_source(0, MAX_BAR, 1, 120)
	pressure_input.value_changed.connect(func(_value: float) -> void: queue_redraw())

func _gui_input(_event: InputEvent) -> void:
	pass

func adapt() -> void:
	custom_minimum_size.y = 460 if comparison_visible and size.x < 620 else 330
	queue_redraw()

static func tube_point(fraction: float, pressure_fraction: float) -> Vector2:
	# The inlet and its tangent stay fixed. Increasing radius unwinds
	# the curved tube while its centreline length stays constant.
	var radius: float = REST_RADIUS + 6.0 * pressure_fraction
	var angle: float = START_ANGLE + fraction * SWEEP * REST_RADIUS / radius
	return ROOT + (Vector2.from_angle(angle) - Vector2.from_angle(START_ANGLE)) * radius

static func rocker_angle(fraction: float) -> float:
	var reach: Vector2 = tube_point(1, fraction) - PIVOT
	var distance: float = reach.length()
	# Pick the same branch of the triangle throughout the pressure range.
	var cosine: float = (distance * distance + ARM * ARM - LINK * LINK) / (2.0 * ARM * distance)
	return reach.angle() + acos(clampf(cosine, -1, 1))

static func link_joint(fraction: float) -> Vector2:
	return PIVOT + Vector2.from_angle(rocker_angle(fraction)) * ARM

static func needle_angle(fraction: float) -> float:
	return deg_to_rad(150) + GEAR_RATIO * (rocker_angle(0) - rocker_angle(fraction))

func draw_gear(center: Vector2, radius: float, pitch: float, teeth: int, angle: float, sector: bool) -> void:
	var points := PackedVector2Array()
	if sector: points.append(center)
	for tooth: int in teeth:
		for flank: int in 4:
			var offset: float = [0.0, 0.24, 0.58, 0.82][flank]
			var height: float = 2.4 if flank in [1, 2] else -2.4
			points.append(center + Vector2.from_angle(angle + pitch * (tooth + offset)) * (radius + height))
	draw_colored_polygon(points, BRASS if sector else Color("8ebfc5"))
	points.append(points[0])
	draw_polyline(points, INK, 1, true)

func draw_cutaway(fraction: float) -> void:
	draw_circle(PINION, 127, Color("091b25"), true, -1, true)
	draw_circle(PINION, 122, FRAME, true, -1, true)
	draw_arc(PINION, 126, 0, TAU, 96, STEEL, 2, true)
	for i: int in 31:
		var normal := Vector2.from_angle(needle_angle(i / 30.0))
		draw_line(PINION + normal * 118, PINION + normal * (112 if i % 5 == 0 else 115), MUTED, 1.5, true)
	centered(PINION + Vector2(0, -75), "bar", MUTED, 10)
	draw_line(ROOT + Vector2(0, 43), ROOT, STEEL, 13, true)
	draw_line(ROOT + Vector2(0, 43), ROOT, COPPER.darkened(0.3), 5, true)
	var tube := PackedVector2Array()
	for i: int in 81: tube.append(tube_point(i / 80.0, fraction))
	draw_polyline(tube, Color("683e34"), 14, true)
	draw_polyline(tube, COPPER, 9, true)
	draw_polyline(tube, COPPER.lightened(0.25), 2, true)
	var shift: float = rocker_angle(fraction) - rocker_angle(0)
	var sector_radius: float = PIVOT.distance_to(PINION) * GEAR_RATIO / (GEAR_RATIO + 1.0)
	var sector_pitch: float = TAU / 50
	var mesh_direction: float = (PINION - PIVOT).angle()
	draw_gear(PIVOT, sector_radius, sector_pitch, 11, mesh_direction - 5.5 * sector_pitch + 0.42 + shift, true)
	draw_gear(PINION, sector_radius / GEAR_RATIO, TAU / 10, 10, mesh_direction + PI + 0.35 * TAU / 10 - GEAR_RATIO * shift, false)
	draw_circle(PIVOT, 4, FRAME, true, -1, true)
	var joint: Vector2 = link_joint(fraction)
	var tip: Vector2 = tube[-1]
	draw_line(PIVOT, joint, BRASS, 5, true)
	draw_line(joint, tip, INK, 3, true)
	draw_circle(joint, 4, STEEL, true, -1, true)
	draw_circle(tip, 5, INK, true, -1, true)
	var direction := Vector2.from_angle(needle_angle(fraction))
	draw_line(PINION - direction * 13, PINION + direction * 96, Color("0a2630"), 6, true)
	draw_line(PINION - direction * 13, PINION + direction * 96, AQUA, 2.7, true)
	draw_circle(PINION, 5, AQUA, true, -1, true)
	for i: int in 4:
		var normal := Vector2.from_angle(needle_angle(i / 3.0))
		centered(PINION + normal * 105 + Vector2(0, 4), str(i * 100), INK, 11)

func draw_section(at: Vector2, fraction: float) -> void:
	var section := PackedVector2Array()
	var zero := PackedVector2Array()
	for i: int in 48:
		var direction := Vector2.from_angle(i * TAU / 48)
		zero.append(at + direction * Vector2(39, 13))
		section.append(at + direction * Vector2(lerpf(39, 35, fraction), lerpf(13, 30, fraction)))
	draw_colored_polygon(section, Color("674638"))
	section.append(section[0])
	zero.append(zero[0])
	draw_polyline(section, COPPER, 3, true)
	draw_polyline(zero, Color(COPPER, 0.48), 1, true)
	centered(at + Vector2(0, 54), "Tube cross-section", INK)

func _draw() -> void:
	draw_panel()
	if not is_instance_valid(pressure_input): return
	var fraction: float = pressure_input.value / MAX_BAR
	var side_by_side: bool = comparison_visible and size.x >= 620
	var zoom: float = clampf((size.x - 18) / 280.0, 0.5, 1.08)
	var at := Vector2(size.x * (0.42 if side_by_side else 0.5), 170)
	draw_set_transform(at - Vector2(PINION.x * zoom, 0), 0, Vector2.ONE * zoom)
	draw_cutaway(fraction)
	draw_set_transform(Vector2.ZERO)
	centered(Vector2(at.x - 72, 319), "Bourdon tube", COPPER)
	centered(Vector2(at.x + 72, 319), "Link & gears", BRASS)
	if comparison_visible:
		draw_section(Vector2(size.x * 0.78, 151) if side_by_side else Vector2(size.x / 2, 384), fraction)
