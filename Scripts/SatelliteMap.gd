class_name BathysSatelliteMap
extends Control

signal poi_clicked(poi: Dictionary)
signal terrain_clicked(lat: float, lon: float, depth: float, interpolated: bool)
signal pick_rejected(message: String)

const INK := Color("f5fbf7")
const AQUA := Color("72e9dd")
const AMBER := Color("ffb96f")
const BG := Color("071c29")

var site: BathysSite
var route: Array[Dictionary] = []
var route_traces: Array[Dictionary] = []
var poi_subset: Array[Dictionary] = []
var inspection_enabled: bool = true
var gpx_geometry: Array[Dictionary] = []
var show_bathymetry: bool = false:
	set(value):
		show_bathymetry = value
		queue_redraw()
var image: Texture2D
var overlay: Texture2D
var zoom: int = 18
var tile_x: int = 0
var tile_y: int = 0
var crop_left: int = 0
var crop_top: int = 0
var magnification: float = 1.0
var pan: Vector2 = Vector2.ZERO
var press: Vector2 = Vector2.ZERO
var last: Vector2 = Vector2.ZERO
var dragging: bool = false
var moved: bool = false
var diver_lat: float = NAN
var diver_lon: float = NAN
var navigation := BathysMapGesture.new()
var bearing_annotations: Array[Dictionary] = []
var poi_label_rects: Array[Rect2] = []

func set_survey(value: BathysSite, texture: Texture2D, elevation: float) -> void:
	site = value
	overlay = texture
	set_waterline(elevation)
	queue_redraw()

func set_waterline(elevation: float) -> void:
	if site == null or absf(site.waterline - elevation) < 1e-6:
		return
	site.waterline = elevation
	var pixels := PackedByteArray()
	pixels.resize(site.width * site.height * 4)
	var stops: Array[Color] = [Color("45b4a8"), Color("258a90"), Color("125d74"), Color("0a3e5c"), Color("06253e")]
	var limits: Array[float] = [0.0, 10.0, 20.0, 30.0, 45.0]
	for y: int in site.height:
		for x: int in site.width:
			var elevation_cell: float = site.cell_elevation(x, y)
			if is_nan(elevation_cell):
				continue
			var depth: float = maxf(0.0, elevation - elevation_cell)
			var band: int = 3
			for i: int in 4:
				if depth < limits[i + 1]:
					band = i
					break
			var fraction: float = clampf((depth - limits[band]) / (limits[band + 1] - limits[band]), 0.0, 1.0)
			var color: Color = stops[band].lerp(stops[band + 1], fraction)
			var phase: float = fposmod(depth, 5.0)
			var contour: float = 0.83 if minf(phase, 5.0 - phase) < 0.18 else 1.0
			var offset: int = (y * site.width + x) * 4
			pixels[offset] = roundi(color.r * contour * 255.0)
			pixels[offset + 1] = roundi(color.g * contour * 255.0)
			pixels[offset + 2] = roundi(color.b * contour * 255.0)
			pixels[offset + 3] = 248
	var raster: Image = Image.create_from_data(site.width, site.height, false, Image.FORMAT_RGBA8, pixels)
	overlay = ImageTexture.create_from_image(raster)
	queue_redraw()

func _ready() -> void:
	name = "Offline satellite map"
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	navigation.single_drag.connect(pan_pixels)
	navigation.pan.connect(pan_pixels)
	navigation.magnify.connect(zoom_at)
	navigation.tap.connect(click_map)
	resized.connect(queue_redraw)
	var meta: Dictionary = BathysSite.read_json("res://Data/site_satellite.json")
	zoom = int(meta.get("zoom", 18))
	tile_x = int(meta.get("tileXMin", 0))
	tile_y = int(meta.get("tileYMin", 0))
	crop_left = int(meta.get("cropLeftPx", 0))
	crop_top = int(meta.get("cropTopPx", 0))
	image = load("res://Data/site_satellite.jpg") as Texture2D

func image_size() -> Vector2:
	return image.get_size() if image != null else Vector2(2560, 1280)

func map_scale() -> float:
	var dimensions: Vector2 = image_size()
	return maxf(0.01, minf((size.x - 22.0) / dimensions.x, (size.y - 22.0) / dimensions.y)) * magnification

func map_origin() -> Vector2:
	return (size - image_size() * map_scale()) / 2.0 + pan

func project(lat: float, lon: float) -> Vector2:
	var tiles: float = pow(2.0, zoom)
	var radians: float = deg_to_rad(lat)
	var px: float = ((lon + 180.0) / 360.0 * tiles - tile_x) * 256.0 - crop_left
	var py: float = ((1.0 - asinh(tan(radians)) / PI) / 2.0 * tiles - tile_y) * 256.0 - crop_top
	return map_origin() + Vector2(px, py) * map_scale()

func unproject(screen: Vector2) -> PackedFloat64Array:
	var p: Vector2 = (screen - map_origin()) / map_scale()
	var tiles: float = pow(2.0, zoom)
	var x: float = tile_x + (p.x + crop_left) / 256.0
	var y: float = tile_y + (p.y + crop_top) / 256.0
	return PackedFloat64Array([rad_to_deg(atan(sinh(PI * (1.0 - 2.0 * y / tiles)))), x / tiles * 360.0 - 180.0])

func reset_view() -> void:
	navigation.clear()
	dragging = false
	magnification = 1.0
	pan = Vector2.ZERO
	queue_redraw()

func set_route(value: Array[Dictionary]) -> void:
	route = value
	queue_redraw()

func fit_pois(points: Array[Dictionary]) -> void:
	if points.is_empty() or size.x < 100 or size.y < 100: return
	reset_view()
	var bounds := Rect2(project(float(points[0]["latitudeDeg"]), float(points[0]["longitudeDeg"])), Vector2.ZERO)
	for point: Dictionary in points:
		bounds = bounds.expand(project(float(point["latitudeDeg"]), float(point["longitudeDeg"])))
	magnification = clampf(minf((size.x - 102) / maxf(1, bounds.size.x), (size.y - 84) / maxf(1, bounds.size.y)), 0.6, 8)
	pan = (size * 0.5 - bounds.get_center()) * magnification
	queue_redraw()

func set_route_traces(traces: Array[Dictionary]) -> void:
	route_traces = traces
	queue_redraw()

func draw_route_traces() -> void:
	for trace: Dictionary in route_traces:
		var points := PackedVector2Array()
		for point: Dictionary in trace["points"]:
			points.append(project(float(point["latitudeDeg"]), float(point["longitudeDeg"])))
		for i: int in range(1, points.size()):
			var color: Color = trace["color"]
			var width: float = trace.get("width", 3.0)
			if trace.get("dashed", false):
				draw_dashed_line(points[i - 1], points[i], BG, width + 3, 8, true, true)
				draw_dashed_line(points[i - 1], points[i], color, width, 8, true, true)
			else:
				draw_line(points[i - 1], points[i], BG, width + 3, true)
				draw_line(points[i - 1], points[i], color, width, true)

func set_gpx_overlays(overlays: Array[Dictionary]) -> void:
	gpx_geometry.clear()
	for item: Dictionary in overlays:
		if not item["visible"]: continue
		var paths: Array[PackedVector2Array] = []
		for source: PackedFloat64Array in item["data"]["segments"]:
			var points := PackedVector2Array()
			for i: int in range(0, source.size(), 2): points.append((project(source[i], source[i + 1]) - map_origin()) / map_scale())
			paths.append(points)
		var markers := PackedVector2Array()
		var source: PackedFloat64Array = item["data"]["points"]
		for i: int in range(0, source.size(), 2): markers.append((project(source[i], source[i + 1]) - map_origin()) / map_scale())
		gpx_geometry.append({"paths": paths, "markers": markers, "color": item["color"]})
	queue_redraw()

func draw_gpx_overlays() -> void:
	for item: Dictionary in gpx_geometry:
		var markers := PackedVector2Array()
		for point: Vector2 in item["markers"]: markers.append(point * map_scale())
		for raw: PackedVector2Array in item["paths"]:
			var points := PackedVector2Array()
			for point: Vector2 in raw: points.append(map_origin() + point * map_scale())
			if points.size() == 1: markers.append(raw[0] * map_scale())
			elif points.size() > 1:
				draw_polyline(points, BG, 5, true)
				draw_polyline(points, item["color"], 2.5, true)
		for point: Vector2 in markers:
			draw_circle(map_origin() + point, 5, BG)
			draw_circle(map_origin() + point, 3, item["color"])

func set_diver(lat: float, lon: float) -> void:
	diver_lat = lat
	diver_lon = lon
	queue_redraw()

func label(value: String, at: Vector2, font_size: int = 12, color: Color = INK) -> void:
	var font: Font = ThemeDB.fallback_font
	draw_string_outline(font, at, value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 4, BG)
	draw_string(font, at, value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("123844"))
	if image != null:
		draw_texture_rect(image, Rect2(map_origin(), image_size() * map_scale()), false)
	if site == null:
		return
	if show_bathymetry and overlay != null:
		var half: float = site.spacing / 2.0
		var nw: PackedFloat64Array = BathysSite.lv95_to_wgs84(site.min_e - half, site.max_n + half)
		var ne: PackedFloat64Array = BathysSite.lv95_to_wgs84(site.min_e + half, site.max_n + half)
		var sw: PackedFloat64Array = BathysSite.lv95_to_wgs84(site.min_e - half, site.max_n - half)
		var corner: Vector2 = project(nw[0], nw[1])
		var east: Vector2 = project(ne[0], ne[1])
		var south: Vector2 = project(sw[0], sw[1])
		draw_set_transform_matrix(Transform2D(east - corner, south - corner, corner))
		draw_texture_rect(overlay, Rect2(Vector2.ZERO, overlay.get_size()), false)
		draw_set_transform_matrix(Transform2D.IDENTITY)
	draw_gpx_overlays()
	draw_route_traces()
	bearing_annotations.clear()
	var previous_lat: float = float(site.pois[0].get("latitudeDeg", site.origin_lat))
	var previous_lon: float = float(site.pois[0].get("longitudeDeg", site.origin_lon))
	for waypoint: Dictionary in route:
		if str(waypoint.get("kind", "travel")) == "switch":
			continue
		var lat: float = float(waypoint.get("latitudeDeg", previous_lat))
		var lon: float = float(waypoint.get("longitudeDeg", previous_lon))
		var a: Vector2 = project(previous_lat, previous_lon)
		var b: Vector2 = project(lat, lon)
		draw_line(a, b, BG, 5.0, true)
		draw_line(a, b, AMBER, 2.5, true)
		var leg: PackedFloat64Array = BathysSite.leg(previous_lat, previous_lon, lat, lon)
		if leg[0] > 3.0 and a.distance_to(b) > 85.0:
			var mid: Vector2 = (a + b) / 2.0
			var direction: Vector2 = (b - a).normalized()
			draw_line(mid - direction * 6, mid + direction * 8, AMBER, 2.5, true)
			draw_line(mid + direction * 8, mid - direction.rotated(0.65) * 5, AMBER, 2.5, true)
			draw_line(mid + direction * 8, mid - direction.rotated(-0.65) * 5, AMBER, 2.5, true)
			var caption: String = "%03.0f° · %.0f m" % [leg[1], leg[0]]
			var text_width: float = ThemeDB.fallback_font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
			var at: Vector2 = mid + Vector2(5, -9)
			var dimensions := Vector2(text_width + 8, 18)
			for offset: Vector2 in [Vector2(5, -9), Vector2(5, 14), Vector2(5, -31), Vector2(5, 36), Vector2(-text_width - 5, -9), Vector2(-text_width - 5, 14)]:
				var candidate := Rect2(mid + offset - Vector2(4, 13), dimensions)
				var overlaps: bool = false
				for existing: Dictionary in bearing_annotations:
					if candidate.grow(2).intersects(existing["rect"]): overlaps = true; break
				if not overlaps:
					at = mid + offset
					break
			bearing_annotations.append({"text": caption, "at": at, "mid": mid, "rect": Rect2(at - Vector2(4, 13), dimensions)})
		draw_circle(b, 6.0, BG)
		draw_circle(b, 4.0, AMBER)
		previous_lat = lat
		previous_lon = lon
	draw_poi_labels()
	# Bearings have their own reserved rectangles and are drawn after POI
	# leaders/labels, so dense labels can never cover navigation text.
	for annotation: Dictionary in bearing_annotations:
		var rectangle: Rect2 = annotation["rect"]
		var midpoint: Vector2 = annotation["mid"]
		var nearest := Vector2(clampf(midpoint.x, rectangle.position.x, rectangle.end.x), clampf(midpoint.y, rectangle.position.y, rectangle.end.y))
		if midpoint.distance_to(nearest) > 12:
			draw_line(midpoint, nearest, BG, 3, true)
			draw_line(midpoint, nearest, AMBER, 1, true)
		draw_style_box(BathysUiStyle.box(Color("09232d"), AMBER, 3, 0), annotation["rect"])
		label(annotation["text"], annotation["at"], 11, AMBER)
	if not is_nan(diver_lat):
		var diver: Vector2 = project(diver_lat, diver_lon)
		draw_arc(diver, 10.0, 0.0, TAU, 30, Color("ff6676"), 2.5)
		draw_circle(diver, 3.0, Color("ff6676"))
	label("N", Vector2(size.x - 38.0, 38.0), 12, AMBER)
	draw_colored_polygon(PackedVector2Array([Vector2(size.x-34,10),Vector2(size.x-40,23),Vector2(size.x-28,23)]),AMBER)
	var metres_per_pixel: float = cos(deg_to_rad(site.origin_lat)) * 2.0 * PI * 6378137.0 / (256.0 * pow(2.0, zoom))
	var bar_length: float = 25.0 / metres_per_pixel * map_scale()
	var anchor: Vector2 = Vector2(16.0, size.y - 27.0)
	draw_line(anchor, anchor + Vector2(bar_length, 0.0), BG, 7.0)
	draw_line(anchor, anchor + Vector2(bar_length, 0.0), INK, 4.0)
	label("25 m", anchor + Vector2(bar_length / 2.0 - 13.0, -8.0), 11)
	var credits: String = "© swisstopo SWISSIMAGE"
	if show_bathymetry:
		credits = site.bathymetry_source + " · " + credits
	label(credits, Vector2(12.0, size.y - 7.0), 10)

func draw_poi_labels() -> void:
	poi_label_rects.clear()
	var visible_pois: Array[Dictionary] = site.pois if poi_subset.is_empty() else poi_subset
	var points := PackedVector2Array()
	for poi: Dictionary in visible_pois:
		points.append(project(float(poi["latitudeDeg"]), float(poi["longitudeDeg"])))
	var occupied: Array[Rect2] = []
	var captions: Array[Dictionary] = []
	var angles: Array[float] = [0, PI, -PI/2, PI/2, -PI/4, -3*PI/4, PI/4, 3*PI/4]
	var radii: Array[float] = [14,34,56,80,108,140,175]
	for i: int in visible_pois.size():
		var poi: Dictionary = visible_pois[i]
		var marker: Vector2 = points[i]
		var title: String = tr(str(poi["name"])) + ("" if i==0 else " · %.1f m" % float(poi["depthM"]))
		var width: float = ThemeDB.fallback_font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,12).x+9
		var dimensions := Vector2(width,20)
		var best := Rect2(marker+Vector2(12,-11),dimensions)
		var best_score: float = INF
		var found: bool = false
		for radius: float in radii:
			for angle: float in angles:
				var direction := Vector2(cos(angle),sin(angle))
				var anchor: Vector2 = marker+direction*radius
				var x: float = anchor.x if direction.x>0.25 else (anchor.x-width if direction.x < -0.25 else anchor.x-width/2)
				var candidate := Rect2(Vector2(x,anchor.y-10),dimensions)
				var covers_bearing: bool = false
				for annotation: Dictionary in bearing_annotations:
					if candidate.intersects((annotation["rect"] as Rect2).grow(3)):
						covers_bearing = true
						break
				if covers_bearing: continue
				var score: float = radius
				if candidate.position.x<5 or candidate.position.y<5 or candidate.end.x>size.x-5 or candidate.end.y>size.y-24:
					score+=100000
				for used: Rect2 in occupied:
					if candidate.intersects(used):
						score+=candidate.intersection(used).get_area()*50
				for j: int in points.size():
					if j!=i and candidate.grow(5).has_point(points[j]):
						score+=30000
				if score<best_score:
					found = true
					best_score=score
					best=candidate
		if found:
			occupied.append(best.grow(3))
			poi_label_rects.append(best)
		captions.append({"rect":best,"title":title,"visible":found})
	for i: int in captions.size():
		if not captions[i]["visible"]: continue
		var bounds: Rect2 = captions[i]["rect"] as Rect2
		var marker: Vector2 = points[i]
		var nearest := Vector2(clampf(marker.x,bounds.position.x,bounds.end.x),clampf(marker.y,bounds.position.y,bounds.end.y))
		if marker.distance_to(nearest)>14:
			draw_line(marker,nearest,BG,3,true)
			draw_line(marker,nearest,AMBER if i==0 else AQUA,1.2,true)
		draw_rect(bounds,Color(0.018,0.09,0.13,0.86))
		label(str(captions[i]["title"]),bounds.position+Vector2(4,14),12,AMBER if i==0 else INK)
	for i: int in points.size():
		draw_circle(points[i],9 if i==0 else 7,BG)
		draw_circle(points[i],6 if i==0 else 4,AMBER if i==0 else AQUA)

func _gui_input(event: InputEvent) -> void:
	if navigation.handle(event):
		dragging = false
		accept_event()
		return
	if event is InputEventMagnifyGesture:
		if navigation.accept_native_gesture(event) and navigation.touches.is_empty(): zoom_at(event.factor, event.position)
		accept_event()
		return
	if event is InputEventPanGesture:
		if navigation.accept_native_gesture(event) and navigation.touches.is_empty(): pan_pixels(-event.delta * 12)
		accept_event()
		return
	# Touch is handled above; ignore its synthetic mouse copy.
	if (event is InputEventMouseButton or event is InputEventMouseMotion) and event.device == -1:
		accept_event()
		return
	if event is InputEventMouseButton:
		var mouse: InputEventMouseButton = event as InputEventMouseButton
		if mouse.pressed and mouse.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_LEFT, MOUSE_BUTTON_WHEEL_RIGHT]:
			var amount: float = clampf(absf(mouse.factor), 0.01, 8)
			if mouse.shift_pressed or mouse.button_index in [MOUSE_BUTTON_WHEEL_LEFT, MOUSE_BUTTON_WHEEL_RIGHT]:
				pan_pixels(BathysMapGesture.wheel_pan(mouse))
			else: zoom_at(pow(1.16, amount * (1 if mouse.button_index == MOUSE_BUTTON_WHEEL_UP else -1)), mouse.position)
			accept_event()
			return
		if mouse.button_index == MOUSE_BUTTON_LEFT or mouse.button_index == MOUSE_BUTTON_RIGHT or mouse.button_index == MOUSE_BUTTON_MIDDLE:
			if mouse.pressed:
				dragging = true
				moved = false
				press = mouse.position
				last = mouse.position
			elif dragging:
				dragging = false
				if not moved and mouse.button_index == MOUSE_BUTTON_LEFT:
					click_map(mouse.position)
			accept_event()
	elif event is InputEventMouseMotion and dragging:
		var motion: InputEventMouseMotion = event as InputEventMouseMotion
		if motion.position.distance_to(press) > 4.0:
			moved = true
		if moved:
			pan += motion.position - last
			queue_redraw()
		last = motion.position
		accept_event()

func pan_pixels(delta: Vector2) -> void:
	pan += delta
	queue_redraw()

func zoom_at(factor: float, at: Vector2) -> void:
	if not is_finite(factor) or factor <= 0: return
	var before: Vector2 = (at - map_origin()) / map_scale()
	magnification = clampf(magnification * factor, 0.6, 8)
	pan = at - (size - image_size() * map_scale()) / 2 - before * map_scale()
	queue_redraw()

func click_map(point: Vector2) -> void:
	if not inspection_enabled or site == null: return
	for poi: Dictionary in site.pois:
		if project(float(poi.get("latitudeDeg", 0.0)), float(poi.get("longitudeDeg", 0.0))).distance_to(point) < 13.0:
			poi_clicked.emit(poi)
			return
	var geo: PackedFloat64Array = unproject(point)
	var sample: Dictionary = site.sample_near(geo[0], geo[1])
	if sample.is_empty():
		pick_rejected.emit("No measured or interpolated lakebed at this position.")
	else:
		terrain_clicked.emit(geo[0], geo[1], float(sample["depthM"]), bool(sample["isInterpolated"]))


func _notification(what: int) -> void:
	if what in [NOTIFICATION_VISIBILITY_CHANGED, NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
		navigation.clear()
		dragging = false
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		queue_redraw()
