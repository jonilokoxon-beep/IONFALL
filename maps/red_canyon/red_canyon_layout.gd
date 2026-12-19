class_name RedCanyonLayout
extends RefCounted
## RED CANYON: connected multi-sector desert battlefield, 280 x 220 m.
## Shared collision/presentation source. No new movement mechanics required.

enum Kind { FLOOR, WALL, COVER, PLATFORM, RAMP, STRUCTURE }

static func boxes() -> Array:
	var out: Array = [
		[Kind.FLOOR, Vector3(0, -0.5, 0), Vector3(280, 1, 220), Vector3.ZERO],
		# Distant canyon rim and invisible safety bounds.
		[Kind.WALL, Vector3(0, 11, -109), Vector3(280, 22, 2), Vector3.ZERO],
		[Kind.WALL, Vector3(0, 11, 109), Vector3(280, 22, 2), Vector3.ZERO],
		[Kind.WALL, Vector3(-139, 11, 0), Vector3(2, 22, 220), Vector3.ZERO],
		[Kind.WALL, Vector3(139, 11, 0), Vector3(2, 22, 220), Vector3.ZERO],
		# Low ridges create broken sightlines without blocking the whole map.
		[Kind.COVER, Vector3(-92, 2.0, -38), Vector3(28, 4, 9), Vector3(0, 18, 0)],
		[Kind.COVER, Vector3(88, 2.2, 43), Vector3(30, 4.4, 10), Vector3(0, -24, 0)],
		[Kind.COVER, Vector3(-42, 1.8, 82), Vector3(25, 3.6, 8), Vector3(0, -12, 0)],
		[Kind.COVER, Vector3(48, 1.8, -82), Vector3(25, 3.6, 8), Vector3(0, 12, 0)],
		# Four climbable natural mesas around the central route.
		[Kind.PLATFORM, Vector3(-38, 0.65, -28), Vector3(16, 1.3, 13), Vector3(0, 12, 0)],
		[Kind.PLATFORM, Vector3(38, 0.65, 28), Vector3(16, 1.3, 13), Vector3(0, -12, 0)],
		[Kind.PLATFORM, Vector3(-38, 0.65, 28), Vector3(14, 1.3, 12), Vector3(0, -10, 0)],
		[Kind.PLATFORM, Vector3(38, 0.65, -28), Vector3(14, 1.3, 12), Vector3(0, 10, 0)],
		# Outpost / west sector.
	]
	_add_building(out, Vector3(-101, 0, 0), 25.0, 20.0, 5.2)
	_add_building(out, Vector3(-91, 0, -42), 15.0, 13.0, 4.2)
	_add_building(out, Vector3(-91, 0, 43), 15.0, 13.0, 4.2)
	# Relay station / east sector.
	_add_building(out, Vector3(101, 0, 0), 25.0, 20.0, 5.2)
	_add_building(out, Vector3(91, 0, 42), 15.0, 13.0, 4.2)
	_add_building(out, Vector3(91, 0, -43), 15.0, 13.0, 4.2)
	# Central refinery: multiple connected sightline breaks, doors remain open.
	_add_building(out, Vector3(0, 0, 0), 26.0, 20.0, 5.8)
	_add_building(out, Vector3(-23, 0, -3), 12.0, 12.0, 4.0)
	_add_building(out, Vector3(23, 0, 3), 12.0, 12.0, 4.0)
	# North quarry and south dry river settlement.
	_add_building(out, Vector3(-24, 0, -76), 19.0, 16.0, 4.8)
	_add_building(out, Vector3(27, 0, -76), 19.0, 16.0, 4.8)
	_add_building(out, Vector3(-27, 0, 76), 19.0, 16.0, 4.8)
	_add_building(out, Vector3(24, 0, 76), 19.0, 16.0, 4.8)
	# Scatter hard cover near (not on) the main routes.
	for p in [
		Vector3(-72, 1.0, -12), Vector3(-72, 1.0, 15), Vector3(72, 1.0, -15),
		Vector3(72, 1.0, 12), Vector3(-15, 1.0, -48), Vector3(15, 1.0, 48),
		Vector3(-15, 1.0, 48), Vector3(15, 1.0, -48), Vector3(-112, 1.0, 66),
		Vector3(112, 1.0, -66)
	]:
		out.append([Kind.COVER, p, Vector3(7, 2, 4), Vector3(0, 22, 0)])
	# Low boundary berms prevent accidental edge exits; no enclosed arena walls.
	out.append([Kind.WALL, Vector3(0, -10, -112), Vector3(280, 20, 2), Vector3.ZERO])
	out.append([Kind.WALL, Vector3(0, -10, 112), Vector3(280, 20, 2), Vector3.ZERO])
	out.append([Kind.WALL, Vector3(-142, -10, 0), Vector3(2, 20, 220), Vector3.ZERO])
	out.append([Kind.WALL, Vector3(142, -10, 0), Vector3(2, 20, 220), Vector3.ZERO])
	return out


static func _add_building(out: Array, center: Vector3, width: float, depth: float, height: float) -> void:
	# Four wall runs with a broad 4 m entrance on the south face.
	var t := 1.2
	var y := height * 0.5
	out.append([Kind.STRUCTURE, center + Vector3(-width * 0.5, y, 0), Vector3(t, height, depth), Vector3.ZERO])
	out.append([Kind.STRUCTURE, center + Vector3(width * 0.5, y, 0), Vector3(t, height, depth), Vector3.ZERO])
	out.append([Kind.STRUCTURE, center + Vector3(0, y, -depth * 0.5), Vector3(width, height, t), Vector3.ZERO])
	var side_len := maxf(2.0, (width - 4.5) * 0.5)
	out.append([Kind.STRUCTURE, center + Vector3(-(width * 0.5 - side_len * 0.5), y, depth * 0.5), Vector3(side_len, height, t), Vector3.ZERO])
	out.append([Kind.STRUCTURE, center + Vector3(width * 0.5 - side_len * 0.5, y, depth * 0.5), Vector3(side_len, height, t), Vector3.ZERO])
	# Interior divider stops short of the doorway, retaining bot traversal.
	out.append([Kind.COVER, center + Vector3(0, 1.35, 0), Vector3(1.0, 2.7, depth * 0.38), Vector3.ZERO])


## [position, scale, rotation_degrees, material_variant]
static func rocks() -> Array:
	return [
		[Vector3(-126, 2.2, -28), Vector3(9, 4.2, 7), Vector3(4, 18, -6), 0],
		[Vector3(-124, 1.8, 34), Vector3(7, 3.4, 10), Vector3(-5, -22, 8), 1],
		[Vector3(126, 2.2, 28), Vector3(9, 4.2, 7), Vector3(-4, -18, 6), 0],
		[Vector3(124, 1.8, -34), Vector3(7, 3.4, 10), Vector3(5, 22, -8), 1],
		[Vector3(-60, 1.5, -98), Vector3(12, 2.8, 5), Vector3(0, 15, 5), 2],
		[Vector3(60, 1.5, 98), Vector3(12, 2.8, 5), Vector3(0, -15, -5), 2],
		[Vector3(-128, 1.3, 0), Vector3(6, 2.6, 8), Vector3(0, 28, 0), 1],
		[Vector3(128, 1.3, 0), Vector3(6, 2.6, 8), Vector3(0, -28, 0), 1],
		[Vector3(-48, 1.8, -42), Vector3(7, 3.2, 5), Vector3(0, 32, 0), 0],
		[Vector3(48, 1.8, 42), Vector3(7, 3.2, 5), Vector3(0, -32, 0), 0],
		[Vector3(-48, 1.4, 42), Vector3(8, 2.8, 6), Vector3(0, 12, 0), 2],
		[Vector3(48, 1.4, -42), Vector3(8, 2.8, 6), Vector3(0, -12, 0), 2]
	]


static func spawn_points() -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	for p in [
		Vector3(-118,0.1,-82), Vector3(118,0.1,82), Vector3(-118,0.1,82), Vector3(118,0.1,-82),
		Vector3(-82,0.1,0), Vector3(82,0.1,0), Vector3(0,0.1,-94), Vector3(0,0.1,94),
		Vector3(-62,0.1,-58), Vector3(62,0.1,58), Vector3(-62,0.1,58), Vector3(62,0.1,-58)
	]:
		out.append(Transform3D(Basis(Vector3.UP, atan2(-p.x, -p.z)), p))
	return out


static func pickup_spots() -> Array:
	return [
		{"weapon": &"rail_sniper", "position": Vector3(0, 0, 0), "respawn_ticks": 7200},
		{"weapon": &"arc_launcher", "position": Vector3(-104, 0, 0), "respawn_ticks": 5400},
		{"weapon": &"arc_launcher", "position": Vector3(104, 0, 0), "respawn_ticks": 5400},
		{"weapon": &"grenade", "position": Vector3(0, 0, -78), "respawn_ticks": 1200},
		{"weapon": &"grenade", "position": Vector3(0, 0, 78), "respawn_ticks": 1200},
	]


static func flag_bases() -> Array:
	return [Vector3(-112, 0, 0), Vector3(112, 0, 0)]


static func jump_pads() -> Array:
	return []
