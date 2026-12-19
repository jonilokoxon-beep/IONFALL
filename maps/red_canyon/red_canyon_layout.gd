class_name RedCanyonLayout
extends RefCounted
## RED CANYON: large outdoor desert combat arena, 128 x 96 m.
## Collision and presentation use this single layout source.

enum Kind { FLOOR, WALL, COVER, PLATFORM, RAMP }

static func boxes() -> Array:
	var out := [
		[Kind.FLOOR, Vector3(0, -0.5, 0), Vector3(132, 1, 100), Vector3.ZERO],
		# Canyon perimeter walls and raised rocky rims.
		[Kind.WALL, Vector3(0, 12, -49), Vector3(132, 24, 2), Vector3.ZERO],
		[Kind.WALL, Vector3(0, 12, 49), Vector3(132, 24, 2), Vector3.ZERO],
		[Kind.WALL, Vector3(-65, 12, 0), Vector3(2, 24, 100), Vector3.ZERO],
		[Kind.WALL, Vector3(65, 12, 0), Vector3(2, 24, 100), Vector3.ZERO],
		# High central mesa and broad access ramps.
		[Kind.PLATFORM, Vector3(0, 5, 0), Vector3(22, 10, 18), Vector3.ZERO],
		[Kind.RAMP, Vector3(0, 2.5, -15), Vector3(12, 5, 18), Vector3(-15, 0, 0)],
		[Kind.RAMP, Vector3(0, 2.5, 15), Vector3(12, 5, 18), Vector3(15, 0, 0)],
		# Rocky ridges and canyon shoulders, leave wide combat lanes between.
		[Kind.COVER, Vector3(-42, 3, -22), Vector3(22, 6, 12), Vector3(0, 25, 0)],
		[Kind.COVER, Vector3(42, 3, 22), Vector3(22, 6, 12), Vector3(0, -25, 0)],
		[Kind.COVER, Vector3(-38, 2, 24), Vector3(18, 4, 9), Vector3(0, -18, 0)],
		[Kind.COVER, Vector3(38, 2, -24), Vector3(18, 4, 9), Vector3(0, 18, 0)],
		# Forward outposts and hard cover.
		[Kind.COVER, Vector3(-48, 1.5, 0), Vector3(10, 3, 10), Vector3.ZERO],
		[Kind.COVER, Vector3(48, 1.5, 0), Vector3(10, 3, 10), Vector3.ZERO],
		[Kind.COVER, Vector3(-24, 1, -34), Vector3(8, 2, 4), Vector3.ZERO],
		[Kind.COVER, Vector3(24, 1, 34), Vector3(8, 2, 4), Vector3.ZERO],
		[Kind.COVER, Vector3(-24, 1, 34), Vector3(8, 2, 4), Vector3.ZERO],
		[Kind.COVER, Vector3(24, 1, -34), Vector3(8, 2, 4), Vector3.ZERO],
		# Outer boundaries invisible to players, preventing falling out.
		[Kind.WALL, Vector3(0, -10, -51), Vector3(132, 20, 2), Vector3.ZERO],
		[Kind.WALL, Vector3(0, -10, 51), Vector3(132, 20, 2), Vector3.ZERO],
		[Kind.WALL, Vector3(-67, -10, 0), Vector3(2, 20, 100), Vector3.ZERO],
		[Kind.WALL, Vector3(67, -10, 0), Vector3(2, 20, 100), Vector3.ZERO],
	]
	return out

static func has_collision(_kind: int) -> bool:
	return true

static func spawn_points() -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	for p in [Vector3(-52,0.1,-30),Vector3(52,0.1,30),Vector3(-52,0.1,30),Vector3(52,0.1,-30),
			Vector3(-38,0.1,0),Vector3(38,0.1,0),Vector3(0,0.1,-38),Vector3(0,0.1,38),
			Vector3(-28,0.1,-22),Vector3(28,0.1,22),Vector3(-28,0.1,22),Vector3(28,0.1,-22)]:
		out.append(Transform3D(Basis(Vector3.UP, atan2(-p.x, -p.z)), p))
	return out

static func pickup_spots() -> Array:
	return [
		{"weapon": &"rail_sniper", "position": Vector3(0, 10.1, 0), "respawn_ticks": 7200},
		{"weapon": &"arc_launcher", "position": Vector3(-42, 0, 0), "respawn_ticks": 5400},
		{"weapon": &"grenade", "position": Vector3(42, 0, 0), "respawn_ticks": 1200},
		{"weapon": &"grenade", "position": Vector3(0, 0, -34), "respawn_ticks": 1200},
		{"weapon": &"grenade", "position": Vector3(0, 0, 34), "respawn_ticks": 1200},
	]

static func flag_bases() -> Array:
	return [Vector3(-52, 0, 0), Vector3(52, 0, 0)]

static func jump_pads() -> Array:
	return []
