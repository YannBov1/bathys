extends BathysEquipmentDiagram

const START_GAS := 90.0
const ONE_THIRD := START_GAS / 3
const TURN_GAS := START_GAS - ONE_THIRD
const DIVER := preload("res://Assets/Icons/buoyancy-diver.svg")
const RED := Color("ff909a")
var progress: float = 0.0
var redundant: bool = false
var gas_loss: bool = false
var slow_exit: bool = false
var switches: Array[Button] = []

func _ready() -> void:
	super._ready()
	tooltip_text = "Use left and right arrows to move the team."
	var icons: Array[Texture2D] = [
		preload("res://Assets/Icons/law-gas_redundancy.svg"),
		preload("res://Assets/Icons/lesson-gas-loss.svg"),
		preload("res://Assets/Icons/event-clock.svg"),
	]
	var captions := ["Independent gas supplies", "Lose Diver B’s primary supply at the turn", "Slower exit"]
	for i: int in icons.size():
		var button := Button.new()
		button.icon = icons[i]
		button.tooltip_text = captions[i]
		button.toggle_mode = true
		button.custom_minimum_size = Vector2(46, 44)
		button.toggled.connect(set_switch.bind(i))
		add_child(button)
		switches.append(button)
	adapt()

func set_switch(enabled: bool, index: int) -> void:
	match index:
		0: redundant = enabled
		1:
			gas_loss = enabled
			if enabled: progress = maxf(progress, 0.5)
		2: slow_exit = enabled
	queue_redraw()

func adapt() -> void:
	custom_minimum_size.y = 507 if comparison_visible else 376
	for i: int in switches.size():
		switches[i].size = switches[i].custom_minimum_size
		switches[i].position = Vector2(switch_x(i) - 23, 12)
	queue_redraw()

func switch_x(index: int) -> float: return size.x * 0.5 + (index - 1) * 84

func travel(_index: int) -> PackedVector2Array:
	return PackedVector2Array([Vector2(24, 157), Vector2(size.x - 24, 157)])

func setting(_index: int) -> float: return progress

func set_setting(_index: int, value: float) -> void:
	progress = value
	queue_redraw()

func hit_grip(at: Vector2) -> int:
	return 0 if Rect2(12, 105, size.x - 24, 75).has_point(at) else -1

func start_drag(index: int, at: Vector2) -> void:
	var ends: PackedVector2Array = travel(index)
	set_setting(index, clampf(inverse_lerp(ends[0].x, ends[1].x, at.x), 0, 1))
	super.start_drag(index, at)

func gas_needed_per_diver() -> float: return ONE_THIRD * (1.5 if slow_exit else 1.0)

func buddy_gas_at_turn() -> float:
	if not gas_loss: return TURN_GAS
	return TURN_GAS / 2 if redundant else 0.0

func exit_margin() -> float:
	return TURN_GAS + buddy_gas_at_turn() - gas_needed_per_diver() * 2

func exit_achieved() -> float:
	return minf(maxf(0, (progress - 0.5) * 2), (TURN_GAS + buddy_gas_at_turn()) / (2 * gas_needed_per_diver()))

# The two amounts are Diver A and Diver B’s remaining usable gas.
func gas_remaining() -> Vector2:
	if progress < 0.5:
		return Vector2.ONE * (START_GAS - ONE_THIRD * progress * 2)
	var used: float = gas_needed_per_diver() * exit_achieved()
	var buddy_gas: float = buddy_gas_at_turn()
	return Vector2(maxf(0, TURN_GAS - used - maxf(0, used - buddy_gas)), maxf(0, buddy_gas - used))

func scrubbing_gas_share() -> bool:
	return gas_loss and progress >= 0.5 and gas_needed_per_diver() * exit_achieved() >= buddy_gas_at_turn()

func draw_route() -> void:
	var middle: float = size.x * 0.5
	var edges: PackedVector2Array = travel(0)
	var tint: Color = RED if exit_achieved() + 0.001 < (progress - 0.5) * 2 else AQUA
	var covered: float = progress if progress <= 0.5 else 0.5 + exit_achieved() * 0.5
	var x: float = lerpf(edges[0].x, edges[1].x, covered)
	centered(Vector2(size.x * 0.23, 111), "Outbound", INK, 11)
	centered(Vector2(middle, 111), "Turn at 1/3", AMBER, 11)
	centered(Vector2(size.x * 0.77, 111), "Return", INK, 11)
	draw_line(edges[0], edges[1], STEEL, 3, true)
	arrow(edges[0], Vector2(middle, 157), AXIS)
	arrow(Vector2(middle, 157), edges[1], AXIS)
	draw_line(Vector2(middle, 146), Vector2(middle, 167), AMBER, 2, true)
	draw_line(edges[0], Vector2(x, 157), AQUA, 2, true)
	for endpoint: Vector2 in edges:
		draw_circle(endpoint, 4, INK, true, -1, true)
	var team_x: float = clampf(x, 32, size.x - 32)
	for i: int in 2:
		var at := Vector2(team_x - 12 + i * 24, 136)
		var diver_tint: Color = AMBER if i == 1 and tint == AQUA else tint
		draw_texture_rect(DIVER, Rect2(at - Vector2(13, 13), Vector2(26, 26)), false, diver_tint)
	grip(handle(0))
	if has_focus(): draw_arc(handle(0), 18, 0, TAU, 30, AQUA, 1.3, true)
	centered(Vector2(edges[0].x + 15, 183), "Entrance", MUTED, 11)
	centered(Vector2(edges[1].x - 10, 183), "Exit", MUTED, 11)

func draw_supply(area: Rect2, gas: float, capacity: float, tint: Color, lost: bool = false) -> void:
	draw_style_box(BathysUiStyle.box(FRAME, STEEL, 6, 0), area)
	if gas > 0:
		var fill_width: float = (area.size.x - 6) * clampf(gas / capacity, 0, 1)
		draw_style_box(BathysUiStyle.box(tint, tint, 3, 0), Rect2(area.position + Vector2(3, 3), Vector2(fill_width, area.size.y - 6)))
	if lost:
		var center: Vector2 = area.get_center()
		draw_line(center - Vector2(5, 5), center + Vector2(5, 5), RED, 2, true)
		draw_line(center + Vector2(-5, 5), center + Vector2(5, -5), RED, 2, true)
	elif not redundant:
		for fraction: float in [1.0 / 3, 2.0 / 3]:
			var at: Vector2 = area.position + Vector2(area.size.x * fraction, 1)
			draw_line(at, at + Vector2(0, area.size.y - 2), STEEL, 1, true)

func draw_team_gas() -> void:
	var remaining: Vector2 = gas_remaining()
	var span: float = size.x * 0.42
	for i: int in 2:
		var x: float = size.x * (0.25 + i * 0.50)
		var tint: Color = AQUA if i == 0 else AMBER
		var amount: float = remaining[i]
		var lost: bool = i == 1 and gas_loss and progress >= 0.5
		centered(Vector2(x, 244), "Diver A" if i == 0 else "Diver B", tint)
		if redundant:
			var primary: float = amount / 2 if not lost else 0.0
			draw_supply(Rect2(x - span / 2, 256, span, 14), primary, START_GAS / 2, tint, lost)
			draw_supply(Rect2(x - span / 2, 274, span, 14), amount - primary, START_GAS / 2, tint)
		else:
			draw_supply(Rect2(x - span / 2, 261, span, 22), amount, START_GAS, tint, lost)
		centered(Vector2(x, 312), number("%.0f", amount), INK, 16)
	var stage: String = "Gas units remaining"
	if remaining.is_zero_approx(): stage = "No usable gas remains"
	elif scrubbing_gas_share(): stage = "Sharing Diver A’s gas"
	elif gas_loss and progress >= 0.5: stage = "Diver B uses their backup"
	centered(Vector2(size.x * 0.5, 331), stage, MUTED, 11)

func draw_exit_forecast() -> void:
	var usable: float = TURN_GAS + buddy_gas_at_turn()
	var needed: float = gas_needed_per_diver() * 2
	var half: float = size.x * 0.5
	var span: float = size.x - 36
	for i: int in 2:
		var value: float = usable if i == 0 else needed
		var y: float = 409 + 45 * i
		words(Vector2(18, y), "Usable at the turn" if i == 0 else "Needed for both to exit", INK, 11)
		centered(Vector2(size.x - 33, y), number("%.0f", value), INK, 11)
		draw_rect(Rect2(18, y + 7, span, 9), FRAME)
		draw_rect(Rect2(18, y + 7, span * value / (2 * TURN_GAS), 9), AQUA if i == 0 else AMBER)
	centered(Vector2(half, 490), "Illustrative gas units", MUTED, 11)

func _draw() -> void:
	draw_panel()
	if size.x < 220: return
	var captions := ["Backup", "Gas loss", "Slower exit"]
	for i: int in captions.size():
		centered(Vector2(switch_x(i), 76), captions[i], AQUA if switches[i].button_pressed else MUTED, 11)
	draw_route()
	var thirds := ["1/3 Outbound", "1/3 Return", "1/3 Reserve"]
	var segment: float = (size.x - 36) / 3
	for i: int in thirds.size():
		var x: float = 18 + i * segment
		draw_style_box(BathysUiStyle.box(FRAME, AXIS, 4, 0), Rect2(x, 193, segment - 3, 25))
		centered(Vector2(x + segment / 2, 210), thirds[i], AMBER if i == 2 else MUTED, 11)
	draw_team_gas()
	var margin: float = exit_margin()
	var outcome: String = "Gas left after exit"
	if margin < 0: outcome = "Gas shortfall"
	elif margin == 0: outcome = "No gas margin"
	var display: String = tr(outcome)
	if margin != 0: display += "  " + number("%.0f", absf(margin))
	centered(Vector2(size.x * 0.5, 358), display, RED if margin < 0 else AMBER if margin == 0 else INK)
	if comparison_visible: draw_exit_forecast()
