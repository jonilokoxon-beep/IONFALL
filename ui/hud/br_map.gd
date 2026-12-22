class_name BrMap
extends Control
## Battle royale map: a corner minimap that expands to a full map (M key or a
## tap on it). Fixed north up. Shows the play area, named places, the safe
## circle (white) and the next one (blue), the poison outside, the helicopter
## route while deploying, and our position and heading. Also draws a compass
## strip along the top of the screen.

const NORTH_COMPASS := ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]

var bounds := Rect2()  ## world x/z rectangle; empty: derived from the zone
var landmarks: Array = []
var expanded: bool = false

var _pos := Vector3.ZERO
var _yaw: float = 0.0
var _zone: Dictionary = {}
var _heli: BattleRoyaleDeployment
var _heli_tick: float = 0.0
var _scale_radius: float = 0.0
var _compass: Control


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	_compass = _Compass.new()
	_compass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_sibling.call_deferred(_compass)  # not a child: this control clips its drawing
	_layout()
	get_viewport().size_changed.connect(_layout)


func _layout() -> void:
	var vp := get_viewport_rect().size
	if expanded:
		var side := minf(vp.x, vp.y) * 0.86
		position = (vp - Vector2(side, side)) * 0.5
		size = Vector2(side, side)
	else:
		var side := clampf(minf(vp.x, vp.y) * 0.26, 120.0, 220.0)
		position = Vector2(12, 56)
		size = Vector2(side, side)
	if _compass != null:
		_compass.position = Vector2(vp.x * 0.5 - 220.0, 4.0)
		_compass.size = Vector2(440, 34)
	queue_redraw()


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_M:
		toggle()


func _gui_input(event: InputEvent) -> void:
	if (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT) \
			or (event is InputEventScreenTouch and event.pressed):
		toggle()
		accept_event()


func _exit_tree() -> void:
	if _compass != null and is_instance_valid(_compass):
		_compass.queue_free()


func toggle() -> void:
	expanded = not expanded
	_layout()


## Called every frame by the match.
func update_state(pos: Vector3, yaw: float, zone: Dictionary, tick: float) -> void:
	_pos = pos
	_yaw = yaw
	_zone = zone
	var heli: Dictionary = zone.get("heli", {})
	if heli.is_empty():
		_heli = null
	elif _heli == null or _heli.start_tick != int(heli.t0):
		_heli = BattleRoyaleDeployment.from_dict(heli)
	_heli_tick = tick
	if not zone.is_empty():
		_scale_radius = maxf(_scale_radius, float(zone.r))
	if _compass != null:
		_compass.set("heading", -yaw)
		_compass.set("zone_bearing", _zone_bearing())
		_compass.queue_redraw()
	queue_redraw()


func _zone_bearing() -> float:
	if _zone.is_empty():
		return NAN
	var to := Vector2(float(_zone.cx) - _pos.x, float(_zone.cz) - _pos.z)
	return atan2(to.x, -to.y)


func _area() -> Rect2:
	if bounds.size != Vector2.ZERO:
		return bounds
	var r := maxf(_scale_radius, 50.0)
	var c := Vector2(float(_zone.get("cx", 0.0)), float(_zone.get("cz", 0.0)))
	return Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0)


func _to_map(x: float, z: float) -> Vector2:
	var a := _area()
	var k := minf(size.x / a.size.x, size.y / a.size.y)
	var origin := (size - a.size * k) * 0.5
	return origin + (Vector2(x, z) - a.position) * k


func _px_per_m() -> float:
	var a := _area()
	return minf(size.x / a.size.x, size.y / a.size.y)


func _draw() -> void:
	var font := ThemeDB.fallback_font
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.04, 0.06, 0.08, 0.82))
	var a := _area()
	var tl := _to_map(a.position.x, a.position.y)
	var br := _to_map(a.end.x, a.end.y)
	draw_rect(Rect2(tl, br - tl), Color(0.14, 0.15, 0.17, 0.9))
	# Grid every 50 m.
	var gx := ceilf(a.position.x / 50.0) * 50.0
	while gx < a.end.x:
		draw_line(_to_map(gx, a.position.y), _to_map(gx, a.end.y), Color(1, 1, 1, 0.06))
		gx += 50.0
	var gz := ceilf(a.position.y / 50.0) * 50.0
	while gz < a.end.y:
		draw_line(_to_map(a.position.x, gz), _to_map(a.end.x, gz), Color(1, 1, 1, 0.06))
		gz += 50.0
	if not _zone.is_empty():
		var k := _px_per_m()
		var c := _to_map(float(_zone.cx), float(_zone.cz))
		draw_arc(c, float(_zone.r) * k, 0.0, TAU, 72, Color(1, 1, 1, 0.9), 2.0, true)
		if float(_zone.tr) > 0.0 and (float(_zone.tr) < float(_zone.r) - 0.5 or Vector2(_zone.tcx - _zone.cx, _zone.tcz - _zone.cz).length() > 0.5):
			draw_arc(_to_map(float(_zone.tcx), float(_zone.tcz)), float(_zone.tr) * k, 0.0, TAU, 72, Color(0.3, 0.7, 1.0, 0.95), 2.0, true)
	if expanded:
		for lm: Array in landmarks:
			var p := _to_map(lm[1], lm[2])
			draw_circle(p, 3.0, Color(0.9, 0.9, 0.9, 0.8))
			var label := tr(lm[0])
			var w := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
			draw_string(font, p + Vector2(-w * 0.5, -7), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1, 1, 1, 0.9))
	if _heli != null:
		var p0 := _to_map(_heli.from.x, _heli.from.y)
		var p1 := _to_map(_heli.to.x, _heli.to.y)
		draw_dashed_line(p0, p1, Color(0.35, 0.9, 1.0, 0.8), 2.0, 8.0)
		var hp := _heli.position_at(_heli_tick)
		var hm := _to_map(hp.x, hp.z)
		draw_circle(hm, 5.0, Color(0.35, 0.9, 1.0))
		var win := _heli.window_radius * _px_per_m()
		draw_arc(_to_map(_heli.centre.x, _heli.centre.y), win, 0.0, TAU, 48, Color(0.35, 0.9, 1.0, 0.35), 1.5, true)
	# Us: an arrow pointing where we look.
	var me := _to_map(_pos.x, _pos.z)
	var f := Vector2(-sin(_yaw), -cos(_yaw))
	var s := Vector2(-f.y, f.x)
	draw_colored_polygon(PackedVector2Array([me + f * 9.0, me - f * 5.0 + s * 5.5, me - f * 2.0, me - f * 5.0 - s * 5.5]), UiStyle.ACCENT)
	draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1, 0.35), false, 1.5)
	if expanded:
		draw_string(font, Vector2(8, size.y - 8), tr("MAP_TOGGLE_HINT"), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 1, 1, 0.7))


## Heading strip: letters and ticks sliding past a centre mark, with a
## marker for the direction of the safe zone.
class _Compass extends Control:
	var heading: float = 0.0
	var zone_bearing: float = NAN
	const SPAN := PI * 0.9  ## visible angle

	func _draw() -> void:
		var font := ThemeDB.fallback_font
		draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.35))
		for i in 72:
			var b := TAU * i / 72.0
			var d := wrapf(b - heading, -PI, PI)
			if absf(d) > SPAN * 0.5:
				continue
			var x := size.x * 0.5 + d / SPAN * size.x
			var major := i % 9 == 0
			draw_line(Vector2(x, size.y - 4.0), Vector2(x, size.y - (14.0 if major else 8.0)), Color(1, 1, 1, 0.8 if major else 0.4), 1.5)
			if major:
				var label: String = BrMap.NORTH_COMPASS[i / 9]
				var w := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
				draw_string(font, Vector2(x - w * 0.5, 15), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)
		if not is_nan(zone_bearing):
			var dz := wrapf(zone_bearing - heading, -PI, PI)
			var x := size.x * 0.5 + clampf(dz / SPAN, -0.5, 0.5) * size.x
			draw_colored_polygon(PackedVector2Array([Vector2(x, size.y - 2), Vector2(x - 6, size.y - 12), Vector2(x + 6, size.y - 12)]), Color(1, 1, 1))
		draw_line(Vector2(size.x * 0.5, 0), Vector2(size.x * 0.5, 6), UiStyle.ACCENT, 2.0)
		var deg := roundi(fposmod(rad_to_deg(heading), 360.0))
		var t := "%03d" % deg
		draw_string(font, Vector2(size.x * 0.5 + 6, 12), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, UiStyle.ACCENT)
