class_name RedCanyonLayout
extends RefCounted
## RED CANYON: a large open desert battlefield, 192 x 128 m of play space.
## Collision (gameplay.gd) and presentation (presentation.gd) are both built
## from this single layout source.
##
## Top view (west team 0 on the left, east team 1 on the right, mirrored):
##
##   cliffs ############################################ cliffs
##   FORT | north canyon lane  (ridge with breaches)      | FORT
##   FORT |   plateau   ANVIL mesa (rail sniper)  plateau | FORT
##   FORT | south canyon lane  (ridge with breaches)      | FORT
##
## Every collision piece is an axis-aligned or yawed box, except the ramps:
## those are boxes tilted RAMP_PITCH_DEG whose top surface starts exactly on
## the floor and ends flush with their platform (tests/unit/test_ramps.gd).

enum Kind { FLOOR, WALL, COVER, PLATFORM, RAMP, FORT, ROCK }

const HALF_X := 96.0  ## the play space spans x in [-96, 96]
const HALF_Z := 64.0  ## and z in [-64, 64]
const MESA_TOP := 6.0
const PLATEAU_TOP := 4.5
const BARRACKS_TOP := 4.5
const RAMP_PITCH_DEG := 20.0
const FLAG_X := 84.0
const FLOOR_THICKNESS := 4.0


## Kit props (CC0 Quaternius sci-fi kit, art/environment/scifi). `size` is the
## collision box (metres, before yaw); the model origin sits at the base centre.
const PROP_PATH := {
	&"crate_l": "res://art/environment/scifi/Prop_Crate_Large.gltf",
	&"tarp_l": "res://art/environment/scifi/Prop_Crate_Tarp_Large.gltf",
	&"crate": "res://art/environment/scifi/Prop_Crate.gltf",
	&"barrel": "res://art/environment/scifi/Prop_Barrel_Large.gltf",
	&"locker": "res://art/environment/scifi/Prop_Locker.gltf",
	&"dish": "res://art/environment/scifi/Prop_SatelliteDish.gltf",
	&"column": "res://art/environment/scifi/Column_Round.gltf",
}
const PROP_SIZE := {
	&"crate_l": Vector3(3.47, 1.5, 1.5), &"tarp_l": Vector3(3.22, 1.57, 1.72), &"crate": Vector3(1.57, 1.5, 1.5),
	&"barrel": Vector3(0.6, 1.1, 0.6), &"locker": Vector3(0.98, 2.67, 0.5), &"dish": Vector3(1.9, 5.8, 2.8),
	&"column": Vector3(1.0, 5.0, 1.0),
}


static func _box(kind: int, center: Vector3, size: Vector3, rot_deg: Vector3 = Vector3.ZERO) -> Array:
	return [kind, center, size, rot_deg]


## A ramp whose top surface runs from `foot` (on the floor) up to `rise`
## metres, heading along the horizontal direction `dir`. Returns the tilted
## box ([kind, center, size, euler degrees]); its top end is flush with a
## platform edge `run` metres from the foot.
static func ramp(foot: Vector3, dir: Vector3, rise: float, width: float, thickness: float = -1.0) -> Array:
	var pitch := deg_to_rad(RAMP_PITCH_DEG)
	if thickness <= 0.0:
		# Deep enough that the underside is below the floor at the platform
		# end too: a solid wedge, not a plank with a gap (and a tunnel) under it.
		thickness = rise * cos(pitch) + 0.2
	var run := rise / tan(pitch)
	var length := rise / sin(pitch)
	var flat := Vector3(dir.x, 0.0, dir.z).normalized()
	var up_slope := (flat * run + Vector3.UP * rise).normalized()
	var right := Vector3.UP.cross(flat).normalized()
	var normal := up_slope.cross(right).normalized()
	var basis := Basis(right, normal, up_slope)
	var center := foot + up_slope * (length * 0.5) - normal * (thickness * 0.5)
	return [Kind.RAMP, center, Vector3(width, thickness, length), basis.get_euler() * (180.0 / PI)]


## Horizontal run of a ramp that climbs `rise`.
static func ramp_run(rise: float) -> float:
	return rise / tan(deg_to_rad(RAMP_PITCH_DEG))


## Deterministic 0..1 noise from an integer (the same on every platform).
static func _noise(i: int) -> float:
	var h: int = (i * 73856093) ^ (i * 19349663 + 83492791)
	h = absi(h ^ (h >> 13)) % 1000
	return float(h) / 1000.0


## Every prop as [id, base position, yaw degrees]. Each one also gets a
## matching cover collision box in boxes(), so what you see is what stops you.
static func props() -> Array:
	var out: Array = []
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var f: float = sx * sz
			# Fort courtyard: crates by the flag, barrels, lockers on the flank wall, gate columns.
			out.append([&"crate_l", Vector3(sx * 79.5, 0, sz * 3.5), 90.0])
			out.append([&"tarp_l", Vector3(sx * 92.0, 0, sz * 5.0), 90.0])
			out.append([&"barrel", Vector3(sx * 88.5, 0, sz * 2.6), 0.0])
			out.append([&"barrel", Vector3(sx * 89.4, 0, sz * 3.1), 30.0])
			for k in 3:
				out.append([&"locker", Vector3(sx * (74.0 + 1.1 * k), 0, sz * 23.3), 0.0])
			out.append([&"column", Vector3(sx * 60.0, 0, sz * 10.2), 0.0])
			# Barracks roof: a satellite dish and a crate.
			out.append([&"dish", Vector3(sx * 93.2, BARRACKS_TOP, sz * 20.2), 0.0])
			out.append([&"crate", Vector3(sx * 92.0, BARRACKS_TOP, sz * 14.5), 12.0 * f])
			# Open field and flank lanes.
			out.append([&"crate_l", Vector3(sx * 34.0, 0, sz * 14.0), 90.0])
			out.append([&"tarp_l", Vector3(sx * 14.0, 0, sz * 18.0), 8.0 * f])
			out.append([&"crate", Vector3(sx * 52.0, 0, sz * 6.0), 20.0 * f])
			out.append([&"barrel", Vector3(sx * 51.0, 0, sz * 8.2), 0.0])
			out.append([&"crate_l", Vector3(sx * 12.0, 0, sz * 58.0), 4.0 * f])
			out.append([&"tarp_l", Vector3(sx * 30.0, 0, sz * 52.0), 90.0])
			out.append([&"barrel", Vector3(sx * 58.0, 0, sz * 47.0), 0.0])
			out.append([&"barrel", Vector3(sx * 58.9, 0, sz * 47.5), 0.0])
			out.append([&"crate", Vector3(sx * 76.0, 0, sz * 33.0), 25.0 * f])
	# The Anvil mesa: supplies and a dish on top.
	out.append([&"tarp_l", Vector3(-10.0, MESA_TOP, 7.0), 0.0])
	out.append([&"tarp_l", Vector3(10.0, MESA_TOP, -7.0), 0.0])
	out.append([&"dish", Vector3(12.5, MESA_TOP, 7.5), 90.0])
	out.append([&"crate", Vector3(-12.5, MESA_TOP, -7.5), 15.0])
	return out


## Collision boxes: the terrain plus a cover box under every prop.
static func boxes() -> Array:
	var out := terrain_boxes()
	for p: Array in props():
		var size: Vector3 = PROP_SIZE[p[0]]
		out.append(_box(Kind.COVER, (p[1] as Vector3) + Vector3(0, size.y * 0.5, 0), size, Vector3(0, p[2], 0)))
	return out


## Terrain only (what the presentation draws as rock; props draw their own models).
static func terrain_boxes() -> Array:
	var out: Array = []
	# Ground: a slab whose top face is y = 0, under everything.
	out.append(_box(Kind.FLOOR, Vector3(0, -FLOOR_THICKNESS * 0.5, 0),
			Vector3(2.0 * HALF_X + 40.0, FLOOR_THICKNESS, 2.0 * HALF_Z + 40.0)))
	out.append_array(_perimeter())
	out.append_array(_anvil())
	out.append_array(_ridges())
	for sx in [-1.0, 1.0]:
		out.append_array(_fort(sx))
		out.append_array(_plateau(sx))
		out.append_array(_field_rocks(sx))
	return out


## Canyon cliffs all round: a solid backing wall, plus terraced faces of
## varying height and depth so the rim reads as rock, not as a room.
static func _perimeter() -> Array:
	var out: Array = []
	out.append(_box(Kind.WALL, Vector3(0, 15, -(HALF_Z + 4.0)), Vector3(2.0 * HALF_X + 16.0, 30, 8)))
	out.append(_box(Kind.WALL, Vector3(0, 15, HALF_Z + 4.0), Vector3(2.0 * HALF_X + 16.0, 30, 8)))
	out.append(_box(Kind.WALL, Vector3(-(HALF_X + 4.0), 15, 0), Vector3(8, 30, 2.0 * HALF_Z)))
	out.append(_box(Kind.WALL, Vector3(HALF_X + 4.0, 15, 0), Vector3(8, 30, 2.0 * HALF_Z)))
	var seed_i := 1
	for sz in [-1.0, 1.0]:
		for k in 13:
			seed_i += 1
			var h := 14.0 + 15.0 * _noise(seed_i)
			var depth := 1.5 + 3.0 * _noise(seed_i + 101)
			var x := -91.0 + 14.0 * k
			out.append(_box(Kind.WALL, Vector3(x, h * 0.5, sz * (HALF_Z - depth * 0.5)), Vector3(14, h, depth)))
	for sx in [-1.0, 1.0]:
		for k in 9:
			seed_i += 1
			var h := 14.0 + 15.0 * _noise(seed_i)
			var depth := 1.5 + 1.5 * _noise(seed_i + 101)
			var z := -56.0 + 14.0 * k
			out.append(_box(Kind.WALL, Vector3(sx * (HALF_X - depth * 0.5), h * 0.5, z), Vector3(depth, h, 14)))
	return out


## ANVIL: the central mesa (rail sniper on top), reached by a broad ramp from
## the north and the south; its east and west faces are sheer.
static func _anvil() -> Array:
	var out: Array = []
	out.append(_box(Kind.PLATFORM, Vector3(0, MESA_TOP * 0.5, 0), Vector3(30, MESA_TOP, 24)))
	var run := ramp_run(MESA_TOP)
	out.append(ramp(Vector3(0, 0, -(12.0 + run)), Vector3(0, 0, 1), MESA_TOP, 8.0))
	out.append(ramp(Vector3(0, 0, 12.0 + run), Vector3(0, 0, -1), MESA_TOP, 8.0))
	# Low walls on top, and rubble at the foot of the cliffs.
	for sx in [-1.0, 1.0]:
		out.append(_box(Kind.COVER, Vector3(sx * 8.0, MESA_TOP + 0.6, 0), Vector3(1, 1.2, 9)))
		out.append(_box(Kind.ROCK, Vector3(sx * 21.0, 1.5, 0), Vector3(5, 3, 7), Vector3(0, sx * 15.0, 0)))
	return out


## The two canyon ridges (north z < 0, south z > 0): tall rock walls that
## split each flank lane from the centre, broken by breaches that open onto
## the Anvil's ramps and halfway to each fort. Rocks and the Arc Launcher
## sit inside the lanes.
static func _ridges() -> Array:
	var out: Array = []
	for sz in [-1.0, 1.0]:
		var segments := [[-62.0, -37.0, 11.0], [-31.0, -5.0, 12.5], [5.0, 31.0, 12.5], [37.0, 62.0, 11.0]]
		for s: Array in segments:
			var width: float = s[1] - s[0]
			out.append(_box(Kind.WALL, Vector3((s[0] + s[1]) * 0.5, s[2] * 0.5, sz * 40.5), Vector3(width, s[2], 7)))
		# Lane furniture.
		out.append(_box(Kind.COVER, Vector3(0, 0.7, sz * 51.0), Vector3(10, 1.4, 1.6)))
		for sx in [-1.0, 1.0]:
			out.append(_box(Kind.ROCK, Vector3(sx * 18.0, 1.6, sz * 54.0), Vector3(7, 3.2, 5), Vector3(0, 12.0 * sx * sz, 0)))
			out.append(_box(Kind.ROCK, Vector3(sx * 44.0, 2.1, sz * 51.0), Vector3(8, 4.2, 6), Vector3(0, -18.0 * sx * sz, 0)))
	return out


## One team's fort (side sx: -1 west, +1 east): a walled courtyard with a
## wide front gate and a side gate on each flank, the flag in the middle,
## low walls and two raised barracks roofs reached by ramps.
static func _fort(sx: float) -> Array:
	var out: Array = []
	for sz in [-1.0, 1.0]:
		# Front wall either side of the gate (the gate is |z| < 9).
		out.append(_box(Kind.FORT, Vector3(sx * 63.0, 3.5, sz * 17.5), Vector3(3, 7, 17)))
		# Flank walls with a side gate between x = 80 and 88.
		out.append(_box(Kind.FORT, Vector3(sx * 72.25, 3.5, sz * 26.0), Vector3(15.5, 7, 3)))
		out.append(_box(Kind.FORT, Vector3(sx * 92.0, 3.5, sz * 26.0), Vector3(8, 7, 3)))
		# Barracks: a roof at BARRACKS_TOP with a ramp up from the courtyard.
		out.append(_box(Kind.PLATFORM, Vector3(sx * 90.0, BARRACKS_TOP * 0.5, sz * 17.0), Vector3(10, BARRACKS_TOP, 10)))
		out.append(ramp(Vector3(sx * (85.0 - ramp_run(BARRACKS_TOP)), 0, sz * 17.0), Vector3(sx, 0, 0), BARRACKS_TOP, 5.0))
		# Courtyard cover in front of the flag, and a parapet on each roof.
		out.append(_box(Kind.COVER, Vector3(sx * 75.0, 0.65, sz * 8.0), Vector3(1.2, 1.3, 6)))
		out.append(_box(Kind.COVER, Vector3(sx * 86.0, BARRACKS_TOP + 0.55, sz * 12.6), Vector3(6, 1.1, 0.8)))
		# Rocks outside the gate and in the flank corridors.
		out.append(_box(Kind.ROCK, Vector3(sx * 56.0, 1.2, sz * 14.0), Vector3(5, 2.4, 5), Vector3(0, 15.0 * sx * sz, 0)))
		out.append(_box(Kind.ROCK, Vector3(sx * 70.0, 1.5, sz * 40.0), Vector3(6, 3, 6), Vector3(0, 10.0 * sx * sz, 0)))
		out.append(_box(Kind.ROCK, Vector3(sx * 82.0, 1.4, sz * 38.0), Vector3(8, 2.8, 4)))
		out.append(_box(Kind.ROCK, Vector3(sx * 88.0, 2.0, sz * 50.0), Vector3(6, 4, 6), Vector3(0, 30.0 * sx * sz, 0)))
	return out


## Overwatch plateau on the open field in front of each fort gate.
static func _plateau(sx: float) -> Array:
	var out: Array = []
	out.append(_box(Kind.PLATFORM, Vector3(sx * 40.0, PLATEAU_TOP * 0.5, 0), Vector3(16, PLATEAU_TOP, 14)))
	var run := ramp_run(PLATEAU_TOP)
	for sz in [-1.0, 1.0]:
		out.append(ramp(Vector3(sx * 40.0, 0, sz * (7.0 + run)), Vector3(0, 0, -sz), PLATEAU_TOP, 5.0))
	out.append(_box(Kind.COVER, Vector3(sx * 46.5, PLATEAU_TOP + 0.55, 0), Vector3(1, 1.1, 8)))
	return out


## Boulders and low walls scattered over the open field.
static func _field_rocks(sx: float) -> Array:
	var out: Array = []
	for sz in [-1.0, 1.0]:
		out.append(_box(Kind.ROCK, Vector3(sx * 26.0, 1.5, sz * 22.0), Vector3(6, 3, 5), Vector3(0, 25.0 * sx * sz, 0)))
	out.append(_box(Kind.COVER, Vector3(sx * 24.0, 0.7, -6.0), Vector3(2, 1.4, 8)))
	out.append(_box(Kind.COVER, Vector3(sx * 24.0, 0.7, 6.0), Vector3(2, 1.4, 8)))
	return out


## Dry shrubs for the open ground: deterministic spots clear of every solid
## box (visual only, knee height, so walking through them is fine).
static func shrub_spots(count: int) -> Array[Vector3]:
	var solids := boxes()  # props included, so shrubs never sit on crates
	var out: Array[Vector3] = []
	var i := 0
	while out.size() < count and i < count * 12:
		i += 1
		var x := (_noise(i * 3 + 1) * 2.0 - 1.0) * (HALF_X - 5.0)
		var z := (_noise(i * 3 + 2) * 2.0 - 1.0) * (HALF_Z - 5.0)
		var free := true
		for b: Array in solids:
			if int(b[0]) == Kind.FLOOR:
				continue
			var c: Vector3 = b[1]
			var sz: Vector3 = b[2]
			var r := maxf(sz.x, sz.z) * 0.5 + 2.0
			if absf(x - c.x) < r and absf(z - c.z) < r:
				free = false
				break
		if free:
			out.append(Vector3(x, 0.0, z))
	return out


static func has_collision(_kind: int) -> bool:
	return true


## Visual-only pieces (no collision): distant mesas beyond the cliffs, fort
## pylons and trim. Each is [kind, center, size, euler degrees, tag].
static func decor() -> Array:
	var out: Array = []
	for k in 14:
		var a := TAU * (float(k) + _noise(k + 7) * 0.6) / 14.0
		var dist := 170.0 + 70.0 * _noise(k + 31)
		var w := 30.0 + 40.0 * _noise(k + 53)
		var h := 45.0 + 45.0 * _noise(k + 71)
		out.append([Kind.WALL, Vector3(cos(a) * dist * 1.25, h * 0.5 - 6.0, sin(a) * dist), Vector3(w, h, w * 0.7),
				Vector3(0, rad_to_deg(a) + 20.0, 0), &"mesa"])
	# Dirt roads and fort pads (flat, just above the sand; no collision).
	for sz in [-1.0, 1.0]:
		out.append([Kind.FLOOR, Vector3(0, 0.03, sz * 47.0), Vector3(124, 0.05, 6.0), Vector3.ZERO, &"road"])
	for sx in [-1.0, 1.0]:
		out.append([Kind.FLOOR, Vector3(sx * 56.0, 0.03, 0), Vector3(6.0, 0.05, 94.0), Vector3.ZERO, &"road"])
		out.append([Kind.FLOOR, Vector3(sx * 28.0, 0.03, 0), Vector3(56.0, 0.05, 6.0), Vector3.ZERO, &"road"])
		out.append([Kind.FORT, Vector3(sx * FLAG_X, 0.05, 0), Vector3(12.0, 0.1, 12.0), Vector3.ZERO, &"pad"])
		var tag := &"trim_west" if sx < 0.0 else &"trim_east"
		for e in [-1.0, 1.0]:
			out.append([Kind.FORT, Vector3(sx * FLAG_X + e * 6.0, 0.12, 0), Vector3(0.3, 0.1, 12.3), Vector3.ZERO, tag])
			out.append([Kind.FORT, Vector3(sx * FLAG_X, 0.12, e * 6.0), Vector3(12.3, 0.1, 0.3), Vector3.ZERO, tag])
	# Open desert beyond the cliffs, so the distant mesas stand on ground.
	out.append([Kind.FLOOR, Vector3(0, -6.0, 0), Vector3(1600, 1, 1600), Vector3.ZERO, &"far_ground"])
	for sx in [-1.0, 1.0]:
		var tag := &"trim_west" if sx < 0.0 else &"trim_east"
		# Flag pedestal and two pylons marking the front gate.
		out.append([Kind.FORT, Vector3(sx * FLAG_X, 0.12, 0), Vector3(5, 0.24, 5), Vector3.ZERO, tag])
		for sz in [-1.0, 1.0]:
			out.append([Kind.FORT, Vector3(sx * 60.8, 4.0, sz * 9.6), Vector3(0.6, 8.0, 0.6), Vector3.ZERO, tag])
			out.append([Kind.FORT, Vector3(sx * 62.9, 6.6, sz * 17.5), Vector3(0.2, 0.3, 17.0), Vector3.ZERO, tag])
	return out


static func spawn_points() -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	var spots: Array[Vector3] = []
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			# Inside the fort, forward in the field, and in the flank lanes.
			spots.append(Vector3(sx * 70.0, 0.1, sz * 5.0))
			spots.append(Vector3(sx * 78.0, 0.1, sz * 12.0))
			spots.append(Vector3(sx * 88.0, 0.1, sz * 8.0))
			spots.append(Vector3(sx * 80.0, 0.1, sz * 21.0))
			spots.append(Vector3(sx * 52.0, 0.1, sz * 30.0))
			spots.append(Vector3(sx * 56.0, 0.1, sz * 56.0))
	for p in spots:
		out.append(Transform3D(Basis(Vector3.UP, atan2(-p.x, -p.z)), p))
	return out


static func pickup_spots() -> Array:
	var out: Array = [{"weapon": &"rail_sniper", "position": Vector3(0, MESA_TOP + 0.1, 0), "respawn_ticks": 7200}]
	for sz in [-1.0, 1.0]:
		out.append({"weapon": &"arc_launcher", "position": Vector3(0, 0, sz * 55.0), "respawn_ticks": 5400})
		for sx in [-1.0, 1.0]:
			out.append({"weapon": &"grenade", "position": Vector3(sx * 46.0, 0, sz * 26.0), "respawn_ticks": 1200})
	for sx in [-1.0, 1.0]:
		out.append({"weapon": &"grenade", "position": Vector3(sx * 90.0, 0, 0), "respawn_ticks": 1200})
	return out


static func flag_bases() -> Array:
	return [Vector3(-FLAG_X, 0, 0), Vector3(FLAG_X, 0, 0)]


static func jump_pads() -> Array:
	return []
