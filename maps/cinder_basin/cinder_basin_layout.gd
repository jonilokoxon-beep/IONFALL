class_name CinderBasinLayout
extends RefCounted
## CINDER BASIN: the large map of VANTAFRONT, 360 x 280 m of play space built for
## battle royale and playable in every mode. Collision (gameplay.gd) and visuals
## (presentation.gd) come from this one source.
##
## Top view (west team 0 left, east team 1 right; x east, z south):
##
##   cliffs  ##########################################################
##           BACK LOT      [ BASALT MOUNTAIN + tunnel ]       BACK LOT
##   FORT    DUSTWATER village row (north of the city)        KESSLER
##   VANTA   MERIDIAN ROW: 4 x 4 city blocks, plaza + tower   WORKS
##           ................ river with bridge, ramps .........
##           RUSTPORT harbor (containers, warehouses)
##
## Every building is a hollow box with doors; two-storey ones have a mezzanine
## and an interior ramp. Ramps are 20 degree wedges flush with floor and
## platform (tests/unit/test_ramps.gd).

enum Kind { FLOOR, BED, ROCK, CONCRETE, ROOF, METAL, COVER, RAMP, FORT }

const HALF_X := 180.0
const HALF_Z := 140.0
const RAMP_PITCH_DEG := 20.0
const FLOOR_THICKNESS := 4.0
const FLAG_X := 150.0
const WALL_T := 0.5
const STOREY := 3.2
const DOOR_W := 2.6
const DOOR_H := 2.7
const RIVER_Z0 := 88.0
const RIVER_Z1 := 104.0
const BED_Y := -3.0
const MOUNTAIN_TOP := 8.0
const PLAZA_DECK := 6.0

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


## A box from its footprint corners (x0,z0)-(x1,z1) and its y range.
static func _span(kind: int, x0: float, x1: float, z0: float, z1: float, y0: float, y1: float) -> Array:
	return _box(kind, Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, (z0 + z1) * 0.5),
			Vector3(absf(x1 - x0), absf(y1 - y0), absf(z1 - z0)))


static func ramp_run(rise: float) -> float:
	return rise / tan(deg_to_rad(RAMP_PITCH_DEG))


## A solid 20 degree wedge: its top surface starts on `foot` and climbs `rise`
## metres heading along the horizontal direction `dir`.
static func ramp(foot: Vector3, dir: Vector3, rise: float, width: float) -> Array:
	var pitch := deg_to_rad(RAMP_PITCH_DEG)
	var thickness := rise * cos(pitch) + 0.2
	var run := rise / tan(pitch)
	var length := rise / sin(pitch)
	var flat := Vector3(dir.x, 0.0, dir.z).normalized()
	var up_slope := (flat * run + Vector3.UP * rise).normalized()
	var right := Vector3.UP.cross(flat).normalized()
	var normal := up_slope.cross(right).normalized()
	var basis := Basis(right, normal, up_slope)
	var center := foot + up_slope * (length * 0.5) - normal * (thickness * 0.5)
	return [Kind.RAMP, center, Vector3(width, thickness, length), basis.get_euler() * (180.0 / PI)]


static func _noise(i: int) -> float:
	var h: int = (i * 73856093) ^ (i * 19349663 + 83492791)
	h = absi(h ^ (h >> 13)) % 1000
	return float(h) / 1000.0


## A wall along x (from x0 to x1 at depth z) or along z, with door gaps whose
## centres are in `gates` (positions along the wall). Door gap DOOR_W wide,
## DOOR_H high, with a lintel above.
static func _wall(out: Array, kind: int, along_x: bool, a0: float, a1: float, fixed: float, height: float,
		thick: float, gates: Array, gate_w: float = DOOR_W, gate_h: float = DOOR_H, y0: float = 0.0) -> void:
	var cuts: Array = []
	for g: float in gates:
		cuts.append([g - gate_w * 0.5, g + gate_w * 0.5])
	cuts.sort_custom(func(p: Array, q: Array) -> bool: return p[0] < q[0])
	var cursor := a0
	for c: Array in cuts:
		_seg(out, kind, along_x, cursor, c[0], fixed, y0, y0 + height, thick)
		if gate_h < height:
			_seg(out, kind, along_x, c[0], c[1], fixed, y0 + gate_h, y0 + height, thick)
		cursor = c[1]
	_seg(out, kind, along_x, cursor, a1, fixed, y0, y0 + height, thick)


static func _seg(out: Array, kind: int, along_x: bool, a0: float, a1: float, fixed: float, y0: float, y1: float,
		thick: float) -> void:
	if a1 - a0 < 0.05:
		return
	if along_x:
		out.append(_span(kind, a0, a1, fixed - thick * 0.5, fixed + thick * 0.5, y0, y1))
	else:
		out.append(_span(kind, fixed - thick * 0.5, fixed + thick * 0.5, a0, a1, y0, y1))


## A hollow building centred on (cx, cz): `floors` storeys, doors on the walls
## named in `doors` ("n" -z, "s" +z, "w" -x, "e" +x). Two storeys get a
## mezzanine and an interior ramp along the long axis (on the north or west
## side, so no door opens onto it). `roof_ramp`: an outside ramp onto the roof
## of a one-storey building, on that side, with a parapet on the other three.
static func _building(out: Array, cx: float, cz: float, w: float, d: float, floors: int, doors: String,
		kind: int = Kind.CONCRETE, roof_ramp: String = "") -> void:
	var h := STOREY * floors + (0.2 if floors == 1 else 0.0)
	var x0 := cx - w * 0.5
	var x1 := cx + w * 0.5
	var z0 := cz - d * 0.5
	var z1 := cz + d * 0.5
	var long_x := w >= d
	if floors == 2:
		doors = doors.replace("n" if long_x else "w", "")
		if doors == "":
			doors = "s" if long_x else "e"
	_wall(out, kind, true, x0, x1, z0 + WALL_T * 0.5, h, WALL_T, [cx] if doors.contains("n") else [])
	_wall(out, kind, true, x0, x1, z1 - WALL_T * 0.5, h, WALL_T, [cx] if doors.contains("s") else [])
	_wall(out, kind, false, z0, z1, x0 + WALL_T * 0.5, h, WALL_T, [cz] if doors.contains("w") else [])
	_wall(out, kind, false, z0, z1, x1 - WALL_T * 0.5, h, WALL_T, [cz] if doors.contains("e") else [])
	out.append(_span(Kind.ROOF, x0, x1, z0, z1, h - 0.3, h))
	if floors == 2:
		var run := ramp_run(STOREY)
		if long_x:
			var rx := x0 + WALL_T + 0.3
			out.append(ramp(Vector3(rx, 0, z0 + WALL_T + 2.2), Vector3(1, 0, 0), STOREY, 4.0))
			out.append(_span(Kind.ROOF, rx + run, x1 - WALL_T, z0 + WALL_T, z1 - WALL_T, STOREY - 0.3, STOREY))
		else:
			var rz := z0 + WALL_T + 0.3
			out.append(ramp(Vector3(x0 + WALL_T + 2.2, 0, rz), Vector3(0, 0, 1), STOREY, 4.0))
			out.append(_span(Kind.ROOF, x0 + WALL_T, x1 - WALL_T, rz + run, z1 - WALL_T, STOREY - 0.3, STOREY))
	elif roof_ramp != "":
		var run := ramp_run(h)
		# The ramp climbs towards the building: its top edge meets the roof edge.
		match roof_ramp:
			"e":
				out.append(ramp(Vector3(x1 + run, 0, cz + d * 0.25), Vector3(-1, 0, 0), h, 3.0))
			"w":
				out.append(ramp(Vector3(x0 - run, 0, cz + d * 0.25), Vector3(1, 0, 0), h, 3.0))
			"s":
				out.append(ramp(Vector3(cx + w * 0.25, 0, z1 + run), Vector3(0, 0, -1), h, 3.0))
			"n":
				out.append(ramp(Vector3(cx + w * 0.25, 0, z0 - run), Vector3(0, 0, 1), h, 3.0))
		var lip := 0.9
		if roof_ramp != "n":
			out.append(_span(Kind.COVER, x0, x1, z0, z0 + 0.4, h, h + lip))
		if roof_ramp != "s":
			out.append(_span(Kind.COVER, x0, x1, z1 - 0.4, z1, h, h + lip))
		if roof_ramp != "w":
			out.append(_span(Kind.COVER, x0, x0 + 0.4, z0, z1, h, h + lip))
		if roof_ramp != "e":
			out.append(_span(Kind.COVER, x1 - 0.4, x1, z0, z1, h, h + lip))


## A watchtower: a 9 x 9 deck `deck` metres up with a ramp onto it from the
## side opposite `dir` (the ramp climbs heading `dir`).
static func _tower(out: Array, cx: float, cz: float, dir: Vector3, deck: float = 4.5) -> void:
	var d := Vector3(dir.x, 0, dir.z).normalized()
	out.append(_box(Kind.METAL, Vector3(cx, deck * 0.5, cz), Vector3(9.0, deck, 9.0)))
	out.append(ramp(Vector3(cx, 0, cz) - d * (4.5 + ramp_run(deck)), d, deck, 4.0))
	# Cover on the deck's far edge.
	out.append(_box(Kind.COVER, Vector3(cx, deck + 0.55, cz) + d * 3.8, Vector3(8.0 if absf(d.z) > 0.5 else 0.5, 1.1, 0.5 if absf(d.z) > 0.5 else 8.0)))


static func _rock(out: Array, x: float, z: float, w: float, d: float, h: float, yaw: float = 0.0) -> void:
	out.append(_box(Kind.ROCK, Vector3(x, h * 0.5, z), Vector3(w, h, d), Vector3(0, yaw, 0)))


# --- The map ---

static func boxes() -> Array:
	var out := terrain_boxes()
	for p: Array in props():
		var size: Vector3 = PROP_SIZE[p[0]]
		out.append(_box(Kind.COVER, (p[1] as Vector3) + Vector3(0, size.y * 0.5, 0), size, Vector3(0, p[2], 0)))
	return out


static func terrain_boxes() -> Array:
	var out: Array = []
	_ground(out)
	_perimeter(out)
	_river(out)
	_mountain(out)
	_city(out)
	_village(out)
	_fort(out)
	_hangar_nine(out)
	_command_bunker(out)
	_works(out)
	_harbor(out)
	_outcrops(out)
	return out


static func _ground(out: Array) -> void:
	var x0 := -HALF_X - 20.0
	var x1 := HALF_X + 20.0
	var z0 := -HALF_Z - 20.0
	var z1 := HALF_Z + 20.0
	out.append(_span(Kind.FLOOR, x0, x1, z0, RIVER_Z0, -FLOOR_THICKNESS, 0.0))
	out.append(_span(Kind.FLOOR, x0, x1, RIVER_Z1, z1, -FLOOR_THICKNESS, 0.0))
	out.append(_span(Kind.BED, x0, x1, RIVER_Z0, RIVER_Z1, BED_Y - FLOOR_THICKNESS, BED_Y))


static func _perimeter(out: Array) -> void:
	# Solid backing walls, then terraced faces so the rim reads as rock.
	out.append(_span(Kind.ROCK, -HALF_X - 14, HALF_X + 14, -HALF_Z - 14, -HALF_Z, -4.0, 38.0))
	out.append(_span(Kind.ROCK, -HALF_X - 14, HALF_X + 14, HALF_Z, HALF_Z + 14, -4.0, 38.0))
	out.append(_span(Kind.ROCK, -HALF_X - 14, -HALF_X, -HALF_Z, HALF_Z, -4.0, 38.0))
	out.append(_span(Kind.ROCK, HALF_X, HALF_X + 14, -HALF_Z, HALF_Z, -4.0, 38.0))
	for i in 28:
		var h := 8.0 + 14.0 * _noise(i + 11)
		var depth := 2.0 + 3.0 * _noise(i + 211)
		var x := -HALF_X + 12.0 + (HALF_X * 2.0 - 24.0) * float(i) / 27.0
		out.append(_span(Kind.ROCK, x - 6, x + 6, -HALF_Z, -HALF_Z + depth, -0.5, h))
		out.append(_span(Kind.ROCK, x - 6, x + 6, HALF_Z - depth, HALF_Z, -0.5, h * 0.9))
	for i in 20:
		var h := 8.0 + 12.0 * _noise(i + 411)
		var depth := 2.0 + 3.0 * _noise(i + 611)
		var z := -HALF_Z + 12.0 + (HALF_Z * 2.0 - 24.0) * float(i) / 19.0
		out.append(_span(Kind.ROCK, -HALF_X, -HALF_X + depth, z - 6, z + 6, -0.5, h))
		out.append(_span(Kind.ROCK, HALF_X - depth, HALF_X, z - 6, z + 6, -0.5, h))


## The river bed is 3 m below the banks: ramps down at both ends and in the
## middle, a bridge at x = 0 and another at x = 130; under the bridges there
## is room to walk.
static func _river(out: Array) -> void:
	for bx in [0.0, 130.0]:
		out.append(_span(Kind.CONCRETE, bx - 5.0, bx + 5.0, RIVER_Z0, RIVER_Z1, -0.8, 0.0))
		# Low parapets along the bridge sides, open at both ends.
		out.append(_span(Kind.COVER, bx - 5.0, bx - 4.6, RIVER_Z0 + 2.0, RIVER_Z1 - 2.0, 0.0, 1.0))
		out.append(_span(Kind.COVER, bx + 4.6, bx + 5.0, RIVER_Z0 + 2.0, RIVER_Z1 - 2.0, 0.0, 1.0))
	# Ramps from the banks into the bed (foot on the bed, top flush with the bank).
	var run := ramp_run(-BED_Y)
	for rx in [-150.0, -90.0, -40.0, 40.0, 90.0, 160.0]:
		out.append(ramp(Vector3(rx, BED_Y, RIVER_Z0 + run + 0.0), Vector3(0, 0, -1), -BED_Y, 6.0))
	for rx in [-120.0, -60.0, 60.0, 120.0]:
		out.append(ramp(Vector3(rx, BED_Y, RIVER_Z1 - run), Vector3(0, 0, 1), -BED_Y, 6.0))
	# Boulders in the bed for cover.
	for i in 14:
		var x := -165.0 + 330.0 * float(i) / 13.0 + (_noise(i + 71) - 0.5) * 10.0
		if absf(x) < 12.0 or absf(x - 130.0) < 12.0:
			continue
		var z := RIVER_Z0 + 4.0 + (RIVER_Z1 - RIVER_Z0 - 8.0) * _noise(i + 5)
		out.append(_box(Kind.ROCK, Vector3(x, BED_Y + 0.9, z), Vector3(3.5, 1.8, 3.0), Vector3(0, 40.0 * _noise(i), 0)))


## Basalt Mountain: a 14 m block with a 5 m tunnel through it, and a
## switchback ramp on each side up to a lookout.
static func _mountain(out: Array) -> void:
	var z0 := -128.0
	var z1 := -98.0
	out.append(_span(Kind.ROCK, -34.0, -2.5, z0, z1, 0.0, MOUNTAIN_TOP))
	out.append(_span(Kind.ROCK, 2.5, 34.0, z0, z1, 0.0, MOUNTAIN_TOP))
	out.append(_span(Kind.ROCK, -2.5, 2.5, z0, z1, 4.6, MOUNTAIN_TOP))  # the roof of the tunnel
	# Lookout reached from the open side: ramp up the mountain's flank.
	var run := ramp_run(MOUNTAIN_TOP)
	out.append(ramp(Vector3(-34.0 - run, 0, -113.0), Vector3(1, 0, 0), MOUNTAIN_TOP, 6.0))
	out.append(ramp(Vector3(34.0 + run, 0, -113.0), Vector3(-1, 0, 0), MOUNTAIN_TOP, 6.0))
	# Two lookout bunkers on top give cover at either end of the ridge.
	for sx in [-1.0, 1.0]:
		out.append(_span(Kind.COVER, sx * 28.0 - 3, sx * 28.0 + 3, z0 + 2.0, z0 + 3.0, MOUNTAIN_TOP, MOUNTAIN_TOP + 1.2))
		out.append(_span(Kind.COVER, sx * 20.0 - 3, sx * 20.0 + 3, z1 - 3.0, z1 - 2.0, MOUNTAIN_TOP, MOUNTAIN_TOP + 1.2))


## Meridian Row: a 4 x 4 grid of blocks on a 30 m pitch with 12 m streets, a
## plaza at the middle with a two-level tower.
static func _city(out: Array) -> void:
	var cols := [-45.0, -15.0, 15.0, 45.0]
	var rows := [-45.0, -15.0, 15.0, 45.0]
	var kinds := [Kind.CONCRETE, Kind.CONCRETE, Kind.METAL]
	var n := 0
	for ci in 4:
		for ri in 4:
			var cx: float = cols[ci]
			var cz: float = rows[ri]
			n += 1
			if absf(cx) == 15.0 and absf(cz) == 15.0:
				continue  # the plaza
			var w := 17.0 + 3.0 * _noise(n * 3)
			var d := 17.0 + 3.0 * _noise(n * 3 + 1)
			var floors := 2 if (ci + ri) % 2 == 0 else 1
			var doors := "ns" if ci % 2 == 0 else "ew"
			var roof: String = "" if floors == 2 else ["e", "w", "s", "n"][n % 4]
			_building(out, cx, cz, w, d, floors, doors, kinds[n % 3], roof)
			# Street cover in front of each block.
			if n % 2 == 0:
				out.append(_span(Kind.COVER, cx - 3.0, cx + 3.0, cz + d * 0.5 + 3.0, cz + d * 0.5 + 3.8, 0.0, 1.3))
	# The plaza tower, with its ramps, and four low walls round it.
	_tower(out, 0.0, 0.0, Vector3(0, 0, 1), PLAZA_DECK)
	for a in 4:
		var ang := PI * 0.5 * a + PI * 0.25
		out.append(_box(Kind.COVER, Vector3(cos(ang) * 11.0, 0.6, sin(ang) * 11.0), Vector3(5.0, 1.2, 0.8), Vector3(0, -rad_to_deg(ang), 0)))


## Dustwater: a row of small houses between the city and the mountain.
static func _village(out: Array) -> void:
	var xs := [-66.0, -48.0, -30.0, 30.0, 48.0, 66.0]
	for i in xs.size():
		var w := 10.0 + 2.0 * _noise(i + 301)
		var d := 9.0 + 2.0 * _noise(i + 351)
		_building(out, xs[i], -86.0 + (_noise(i + 401) - 0.5) * 6.0, w, d, 1, "sn" if i % 2 == 0 else "s", Kind.CONCRETE,
				"w" if i % 3 == 0 else "")
	# A well and a wall piece in the square.
	out.append(_box(Kind.COVER, Vector3(0, 0.6, -84.0), Vector3(2.6, 1.2, 2.6)))
	out.append(_span(Kind.COVER, -14.0, -6.0, -76.0, -75.4, 0.0, 1.3))
	out.append(_span(Kind.COVER, 6.0, 14.0, -76.0, -75.4, 0.0, 1.3))


## Fort Vanta (west, team 0): a walled base with a gate on each side, two
## hangars, a two-storey barracks, watchtowers and the flag.
static func _fort(out: Array) -> void:
	var x0 := -170.0
	var x1 := -104.0
	var z0 := -52.0
	var z1 := 52.0
	var t := 1.5
	var h := 5.0
	_wall(out, Kind.FORT, false, z0, z1, x1, h, t, [0.0, -32.0, 32.0], 8.0, 4.0)  # east face: main gate + two side gates
	_wall(out, Kind.FORT, true, x0, x1, z0, h, t, [-137.0], 7.0, 4.0)  # north gate
	_wall(out, Kind.FORT, true, x0, x1, z1, h, t, [-137.0], 7.0, 4.0)  # south gate
	_wall(out, Kind.FORT, false, z0, z1, x0, h, t, [])
	# Corner watchtowers.
	for sz in [-1.0, 1.0]:
		_tower(out, -112.0, sz * 44.0, Vector3(1, 0, 0), 4.5)
	# Hangars: open-fronted sheds (back + sides + roof).
	for hz in [-30.0, 30.0]:
		out.append(_span(Kind.METAL, -166.0, -148.0, hz - 7.0, hz - 6.5, 0.0, 7.0))
		out.append(_span(Kind.METAL, -166.0, -148.0, hz + 6.5, hz + 7.0, 0.0, 7.0))
		out.append(_span(Kind.METAL, -166.0, -165.5, hz - 7.0, hz + 7.0, 0.0, 7.0))
		out.append(_span(Kind.ROOF, -166.0, -148.0, hz - 7.0, hz + 7.0, 6.7, 7.0))
	# Barracks and a command block.
	_building(out, -128.0, -22.0, 24.0, 14.0, 2, "ns", Kind.CONCRETE)
	_building(out, -128.0, 22.0, 24.0, 14.0, 2, "ns", Kind.CONCRETE)
	# Sandbag lines either side of the main gate and in the yard.
	for sz in [-1.0, 1.0]:
		out.append(_span(Kind.COVER, -100.0, -96.0, sz * 9.0 - 0.6, sz * 9.0 + 0.6, 0.0, 1.2))
		out.append(_span(Kind.COVER, -120.0, -116.0, sz * 7.0 - 0.6, sz * 7.0 + 0.6, 0.0, 1.2))
	# A raised pad for the radar dish.
	out.append(_span(Kind.ROOF, -140.0, -132.0, -8.0, 0.0, 0.0, 1.5))


## Kessler Works (east, team 1): a big two-storey factory, three silos, a
## gantry and pipe racks.
static func _works(out: Array) -> void:
	var x0 := 104.0
	var x1 := 170.0
	var z0 := -52.0
	var z1 := 52.0
	var t := 1.5
	var h := 5.0
	_wall(out, Kind.FORT, false, z0, z1, x0, h, t, [0.0, -32.0, 32.0], 8.0, 4.0)
	_wall(out, Kind.FORT, true, x0, x1, z0, h, t, [137.0], 7.0, 4.0)
	_wall(out, Kind.FORT, true, x0, x1, z1, h, t, [137.0], 7.0, 4.0)
	_wall(out, Kind.FORT, false, z0, z1, x1, h, t, [])
	for sz in [-1.0, 1.0]:
		_tower(out, 112.0, sz * 44.0, Vector3(-1, 0, 0), 4.5)
	out.append(_span(Kind.ROOF, 132.0, 140.0, -8.0, 0.0, 0.0, 1.5))  # the dish pad
	_building(out, 134.0, -24.0, 28.0, 16.0, 2, "ns", Kind.METAL)
	_building(out, 134.0, 24.0, 28.0, 16.0, 2, "ns", Kind.METAL)
	# Silos: solid towers with a ladder-ramp onto one.
	for i in 3:
		out.append(_box(Kind.METAL, Vector3(160.0, 7.0, -36.0 + 36.0 * float(i)), Vector3(7.0, 14.0, 7.0)))
	# Gantry: a raised walkway across the yard reached by a ramp.
	out.append(_span(Kind.METAL, 112.0, 122.0, -4.0, 4.0, 0.0, 4.5))
	out.append(ramp(Vector3(112.0 + 5.0, 0, 4.0), Vector3(0, 0, 1), 4.5, 4.0))
	for sz in [-1.0, 1.0]:
		out.append(_span(Kind.COVER, 100.0, 104.0, sz * 9.0 - 0.6, sz * 9.0 + 0.6, 0.0, 1.2))
		out.append(_span(Kind.COVER, 120.0, 124.0, sz * 7.0 - 0.6, sz * 7.0 + 0.6, 0.0, 1.2))


## Hangar Nine (north-west back lot): a 36 x 22 m industrial hangar, 9 m to the
## roof. Cargo containers on the floor, and a loop of catwalks 4.5 m up:
## ramp up at the west end of the north walk, across the bridge, down the east
## end of the south walk. Three doors plus a wide vehicle door on the south.
static func _hangar_nine(out: Array) -> void:
	var x0 := -150.0
	var x1 := -114.0
	var z0 := -107.0
	var z1 := -85.0
	var h := 9.0
	var deck := 4.5
	_wall(out, Kind.METAL, true, x0, x1, z0 + WALL_T * 0.5, h, WALL_T, [-132.0])
	_wall(out, Kind.METAL, true, x0, x1, z1 - WALL_T * 0.5, h, WALL_T, [-141.0, -123.0], 6.0, 5.0)
	_wall(out, Kind.METAL, false, z0, z1, x0 + WALL_T * 0.5, h, WALL_T, [-96.0])
	_wall(out, Kind.METAL, false, z0, z1, x1 - WALL_T * 0.5, h, WALL_T, [-96.0], 4.0, 3.5)
	out.append(_span(Kind.ROOF, x0, x1, z0, z1, h - 0.3, h))
	var run := ramp_run(deck)
	var strip := 4.0
	# North walk: ramp at the west end, walk from there to the east end.
	out.append(ramp(Vector3(x0 + WALL_T, 0, z0 + WALL_T + 2.5), Vector3(1, 0, 0), deck, 3.0))
	out.append(_span(Kind.METAL, x0 + WALL_T + run, x1 - WALL_T, z0 + WALL_T, z0 + WALL_T + strip, deck - 0.3, deck))
	# South walk: mirror image, ramp at the east end.
	out.append(ramp(Vector3(x1 - WALL_T, 0, z1 - WALL_T - 2.5), Vector3(-1, 0, 0), deck, 3.0))
	out.append(_span(Kind.METAL, x0 + WALL_T, x1 - WALL_T - run, z1 - WALL_T - strip, z1 - WALL_T, deck - 0.3, deck))
	# The bridge between the walks, mid-hangar.
	out.append(_span(Kind.METAL, -134.0, -130.0, z0 + WALL_T + strip, z1 - WALL_T - strip, deck - 0.3, deck))
	# Rails (waist-high cover) on the open edges of the walks and the bridge.
	out.append(_span(Kind.COVER, x0 + WALL_T + run, -135.0, z0 + WALL_T + strip - 0.2, z0 + WALL_T + strip, deck, deck + 1.0))
	out.append(_span(Kind.COVER, -129.0, x1 - WALL_T, z0 + WALL_T + strip - 0.2, z0 + WALL_T + strip, deck, deck + 1.0))
	out.append(_span(Kind.COVER, x0 + WALL_T, -135.0, z1 - WALL_T - strip, z1 - WALL_T - strip + 0.2, deck, deck + 1.0))
	out.append(_span(Kind.COVER, -129.0, x1 - WALL_T - run, z1 - WALL_T - strip, z1 - WALL_T - strip + 0.2, deck, deck + 1.0))
	# Cargo containers and crate stacks on the floor.
	out.append(_box(Kind.METAL, Vector3(-143.0, 1.3, -96.0), Vector3(2.6, 2.6, 8.0)))
	out.append(_box(Kind.METAL, Vector3(-121.0, 1.3, -100.0), Vector3(8.0, 2.6, 2.6)))
	out.append(_box(Kind.METAL, Vector3(-121.0, 3.9, -100.0), Vector3(8.0, 2.6, 2.6)))
	out.append(_box(Kind.COVER, Vector3(-132.0, 0.6, -92.0), Vector3(3.0, 1.2, 1.2)))
	out.append(_box(Kind.COVER, Vector3(-126.0, 0.6, -90.0), Vector3(1.4, 1.2, 3.0)))
	# Loading apron in front of the vehicle door.
	out.append(_span(Kind.COVER, -146.0, -139.0, -80.0, -79.4, 0.0, 1.3))
	out.append(_span(Kind.COVER, -126.0, -119.0, -80.0, -79.4, 0.0, 1.3))


## Command Bunker (north-east back lot): a 26 x 18 m reinforced bunker with
## 1.2 m walls, two rooms joined by an inner door, entrances west and south,
## and a roof deck (4 m up) reached by an outside ramp from the north, ringed
## by parapet cover on the other three sides. Sandbags guard the doors.
static func _command_bunker(out: Array) -> void:
	var x0 := 119.0
	var x1 := 145.0
	var z0 := -105.0
	var z1 := -87.0
	var h := 3.9
	var t := 1.2
	_wall(out, Kind.CONCRETE, true, x0, x1, z0 + t * 0.5, h, t, [])
	_wall(out, Kind.CONCRETE, true, x0, x1, z1 - t * 0.5, h, t, [134.0])
	_wall(out, Kind.CONCRETE, false, z0, z1, x0 + t * 0.5, h, t, [-96.0])
	_wall(out, Kind.CONCRETE, false, z0, z1, x1 - t * 0.5, h, t, [])
	# Inner dividing wall with a door.
	_wall(out, Kind.CONCRETE, false, z0 + t, z1 - t, 132.0, h, 0.6, [-96.0])
	out.append(_span(Kind.ROOF, x0, x1, z0, z1, h - 0.4, h))
	# Roof ramp from the north; parapet cover on the west, east and south edges.
	out.append(ramp(Vector3(137.0, 0, z0 - ramp_run(h)), Vector3(0, 0, 1), h, 3.0))
	out.append(_span(Kind.COVER, x0, x0 + 0.4, z0, z1, h, h + 0.9))
	out.append(_span(Kind.COVER, x1 - 0.4, x1, z0, z1, h, h + 0.9))
	out.append(_span(Kind.COVER, x0, x1, z1 - 0.4, z1, h, h + 0.9))
	# A command table and lockers inside; sandbags outside each door.
	out.append(_box(Kind.COVER, Vector3(125.0, 0.5, -96.0), Vector3(3.0, 1.0, 1.4)))
	out.append(_box(Kind.COVER, Vector3(139.0, 0.5, -93.0), Vector3(1.4, 1.0, 3.0)))
	out.append(_span(Kind.COVER, 134.0 - 3.0, 134.0 + 3.0, z1 + 3.0, z1 + 3.6, 0.0, 1.2))
	out.append(_span(Kind.COVER, x0 - 3.6, x0 - 3.0, -96.0 - 3.0, -96.0 + 3.0, 0.0, 1.2))


## Rustport: warehouses and container stacks south of the river.
static func _harbor(out: Array) -> void:
	_building(out, -100.0, 122.0, 30.0, 16.0, 2, "ns", Kind.METAL)
	_building(out, 100.0, 122.0, 30.0, 16.0, 2, "ns", Kind.METAL)
	_building(out, -40.0, 120.0, 16.0, 12.0, 1, "n", Kind.CONCRETE, "e")
	_building(out, 40.0, 120.0, 16.0, 12.0, 1, "n", Kind.CONCRETE, "w")
	# Container stacks (two high where a gap in the row would be a lane).
	var i := 0
	for x in [-150.0, -130.0, -70.0, -10.0, 10.0, 70.0, 130.0, 150.0]:
		i += 1
		out.append(_box(Kind.METAL, Vector3(x, 1.4, 130.0), Vector3(12.0, 2.8, 2.6)))
		if i % 2 == 0:
			out.append(_box(Kind.METAL, Vector3(x, 4.2, 130.0), Vector3(12.0, 2.8, 2.6)))
		out.append(_box(Kind.METAL, Vector3(x + 3.0, 1.4, 112.0), Vector3(2.6, 2.8, 8.0)))


## Rock outcrops and four sniper ridges (a raised, ramped lookout on each
## flank), so the open fields have cover and height.
static func _outcrops(out: Array) -> void:
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var rx: float = sx * 80.0
			var rz: float = sz * 78.0
			out.append(_span(Kind.ROCK, rx - 10.0, rx + 10.0, rz - 5.0, rz + 5.0, 0.0, 8.0))
			var run := ramp_run(8.0)
			# The ramp climbs towards the ridge from the side facing the centre.
			out.append(ramp(Vector3(rx - sx * (10.0 + run), 0, rz), Vector3(sx, 0, 0), 8.0, 5.0))
			out.append(_span(Kind.COVER, rx - 4.0, rx + 4.0, rz - 4.0, rz - 3.4, 8.0, 9.1))
	var fields := [Vector3(-60, 0, -66), Vector3(60, 0, -66), Vector3(-72, 0, 50), Vector3(72, 0, 50), Vector3(-30, 0, -104),
			Vector3(30, 0, -104), Vector3(-110, 0, -70), Vector3(110, 0, -70), Vector3(-110, 0, 72), Vector3(110, 0, 72),
			Vector3(-165, 0, -75), Vector3(165, 0, -75), Vector3(-165, 0, 70), Vector3(165, 0, 70), Vector3(-90, 0, -125),
			Vector3(90, 0, -125), Vector3(-60, 0, 138), Vector3(60, 0, 138)]
	for k in fields.size():
		var v: Vector3 = fields[k]
		_rock(out, v.x, v.z, 3.0 + 4.0 * _noise(k + 3), 3.0 + 4.0 * _noise(k + 9), 1.6 + 2.0 * _noise(k + 13), 90.0 * _noise(k))


## Kit props: [id, base position, yaw degrees]; each gets a cover box.
static func props() -> Array:
	var out: Array = []
	# Fort and works yards.
	for sx in [-1.0, 1.0]:
		out.append([&"crate_l", Vector3(sx * 146.0, 0, 6.5), 90.0])
		out.append([&"tarp_l", Vector3(sx * 140.0, 0, -8.0), 0.0])
		out.append([&"barrel", Vector3(sx * 158.0, 0, 5.0), 0.0])
		out.append([&"barrel", Vector3(sx * 158.9, 0, 5.6), 30.0])
		out.append([&"crate", Vector3(sx * 112.0, 0, 0.0), 20.0])
		out.append([&"dish", Vector3(sx * 136.0, 1.5, -4.0), 90.0])
		for k in 3:
			out.append([&"locker", Vector3(sx * (166.0 - 1.1 * k), 0, 46.0), 0.0])
	# City streets: clusters at the street crossings (not the plaza).
	var n := 0
	for x in [-30.0, 0.0, 30.0]:
		for z in [-60.0, -30.0, 30.0, 60.0]:
			n += 1
			out.append([&"crate" if n % 3 else &"tarp_l", Vector3(x + 3.0, 0, z + 3.0), 25.0 * float(n)])
			if n % 2 == 0:
				out.append([&"barrel", Vector3(x - 3.0, 0, z + 2.5), 0.0])
	return out


# --- Spawns, pickups, flags ---

static func spawn_points() -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	var west: Array[Vector3] = [
		Vector3(-150, 0.1, -8), Vector3(-150, 0.1, 8), Vector3(-140, 0.1, -38), Vector3(-140, 0.1, 38),
		Vector3(-112, 0.1, -16), Vector3(-112, 0.1, 16), Vector3(-160, 0.1, -40), Vector3(-160, 0.1, 40),
		Vector3(-95, 0.1, -26), Vector3(-95, 0.1, 26), Vector3(-75, 0.1, -6), Vector3(-75, 0.1, 6),
		Vector3(-30, 0.1, -30), Vector3(-30, 0.1, 0), Vector3(-30, 0.1, 30), Vector3(-80, 0.1, -66),
		Vector3(-80, 0.1, 66), Vector3(-120, 0.1, 116), Vector3(-60, 0.1, 118), Vector3(-130, 0.1, -108),
	]
	for p in west:
		out.append(Transform3D(Basis(Vector3.UP, atan2(-p.x, -p.z)), p))
	for p in west:
		var q := Vector3(-p.x, p.y, p.z)
		out.append(Transform3D(Basis(Vector3.UP, atan2(-q.x, -q.z)), q))
	return out


static func pickup_spots() -> Array:
	var out: Array = [
		{"weapon": &"rail_sniper", "position": Vector3(0, PLAZA_DECK + 0.1, 0), "respawn_ticks": 7200},
	]
	for sx in [-1.0, 1.0]:
		out.append({"weapon": &"arc_launcher", "position": Vector3(sx * 15.0, 0, -62.0), "respawn_ticks": 5400})
		out.append({"weapon": &"grenade", "position": Vector3(sx * 60.0, 0, 30.0), "respawn_ticks": 1200})
		out.append({"weapon": &"grenade", "position": Vector3(sx * 100.0, 0, 0), "respawn_ticks": 1200})
		out.append({"weapon": &"grenade", "position": Vector3(sx * 80.0, 0, -60.0), "respawn_ticks": 1200})
	return out


static func flag_bases() -> Array:
	return [Vector3(-FLAG_X, 0, 0), Vector3(FLAG_X, 0, 0)]


static func jump_pads() -> Array:
	return []


static func has_collision(_kind: int) -> bool:
	return true


## Non-colliding decoration: [kind, center, size, rot_deg, tag].
static func decor() -> Array:
	var out: Array = []
	# Distant ridges beyond the cliffs.
	for k in 12:
		var a := TAU * (float(k) + _noise(k + 7) * 0.6) / 12.0
		var dist := 330.0 + 80.0 * _noise(k + 31)
		var w := 50.0 + 60.0 * _noise(k + 53)
		var h := 60.0 + 70.0 * _noise(k + 71)
		out.append([Kind.ROCK, Vector3(cos(a) * dist * 1.25, h * 0.5 - 4.0, sin(a) * dist), Vector3(w, h, w),
				Vector3(0, 40.0 * _noise(k + 91), 0), &"ridge"])
	out.append([Kind.FLOOR, Vector3(0, -6.0, 0), Vector3(2200, 4.0, 1800), Vector3.ZERO, &"far_ground"])
	# River water: a translucent sheet in the bed.
	out.append([Kind.BED, Vector3(0, BED_Y + 0.55, (RIVER_Z0 + RIVER_Z1) * 0.5), Vector3(2.0 * HALF_X, 0.04, RIVER_Z1 - RIVER_Z0), Vector3.ZERO, &"water"])
	# Roads: asphalt strips on the city streets, and to each base.
	for z in [-60.0, -30.0, 0.0, 30.0, 60.0]:
		out.append([Kind.FLOOR, Vector3(0, 0.03, z), Vector3(130.0, 0.05, 9.0), Vector3.ZERO, &"road"])
	for x in [-60.0, -30.0, 0.0, 30.0, 60.0]:
		out.append([Kind.FLOOR, Vector3(x, 0.03, 0), Vector3(9.0, 0.05, 150.0), Vector3.ZERO, &"road"])
	for sx in [-1.0, 1.0]:
		out.append([Kind.FLOOR, Vector3(sx * 92.0, 0.03, 0), Vector3(80.0, 0.05, 9.0), Vector3.ZERO, &"road"])
		# Team pads with trim at the flag bases.
		out.append([Kind.FORT, Vector3(sx * FLAG_X, 0.05, 0), Vector3(12.0, 0.1, 12.0), Vector3.ZERO, &"pad"])
		var tag := &"trim_west" if sx < 0.0 else &"trim_east"
		for e in [-1.0, 1.0]:
			out.append([Kind.FORT, Vector3(sx * FLAG_X + e * 6.0, 0.12, 0), Vector3(0.3, 0.1, 12.3), Vector3.ZERO, tag])
			out.append([Kind.FORT, Vector3(sx * FLAG_X, 0.12, e * 6.0), Vector3(12.3, 0.1, 0.3), Vector3.ZERO, tag])
	return out
