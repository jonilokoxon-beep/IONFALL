class_name CinderBasinDressing
extends RefCounted
## Visual-only dressing for CINDER BASIN, derived from the collision layout so it
## always matches it: window panes on every full-height wall, road markings,
## street lamps and burnt trees on open ground. Nothing here collides or is
## baked into the navigation mesh (the bake only reads static colliders).

const K := CinderBasinLayout.Kind
const WINDOW_STEP := 4.5
const TREE_COUNT := 90


## Dark glass panes on both faces of full-height walls: [pos, size, rot].
static func windows(boxes: Array) -> Array:
	var out: Array = []
	for b: Array in boxes:
		var kind: int = b[0]
		if kind != K.CONCRETE and kind != K.METAL:
			continue
		var c: Vector3 = b[1]
		var s: Vector3 = b[2]
		var rot: Vector3 = b[3]
		if rot != Vector3.ZERO or s.y < 3.0 or c.y - s.y * 0.5 > 0.15 or c.y - s.y * 0.5 < -0.15:
			continue
		var along_x := s.x > s.z
		var length := s.x if along_x else s.z
		var thick := s.z if along_x else s.x
		if length < 6.0 or thick > 1.0:
			continue
		var n := int((length - 2.0) / WINDOW_STEP)
		for i in n:
			var t := -length * 0.5 + 2.0 + (float(i) + 0.5) * ((length - 4.0) / float(n)) + 0.0
			for side in [-1.0, 1.0]:
				var off: float = side * (thick * 0.5 + 0.02)
				if along_x:
					out.append([Vector3(c.x + t, 1.7, c.z + off), Vector3(1.5, 1.1, 0.04), Vector3.ZERO])
				else:
					out.append([Vector3(c.x + off, 1.7, c.z + t), Vector3(0.04, 1.1, 1.5), Vector3.ZERO])
	return out


## Dashed centre lines on the city streets: [pos, size, rot].
static func road_markings() -> Array:
	var out: Array = []
	var run := -62.0
	while run < 62.0:
		for z in [-60.0, -30.0, 0.0, 30.0, 60.0]:
			out.append([Vector3(run, 0.07, z), Vector3(3.0, 0.02, 0.22), Vector3.ZERO])
		for x in [-60.0, -30.0, 0.0, 30.0, 60.0]:
			out.append([Vector3(x, 0.07, run), Vector3(0.22, 0.02, 3.0), Vector3.ZERO])
		run += 6.0
	return out


## Street lamps beside the main avenues: [base position, yaw_deg].
static func lamps() -> Array:
	var out: Array = []
	for x in [-60.0, -30.0, 0.0, 30.0, 60.0]:
		for z in [-52.0, -22.0, 22.0, 52.0]:
			out.append([Vector3(x + 5.2, 0.0, z), 180.0])
	return out


## Burnt trees on open flat ground, seeded so every client draws the same ones.
static func trees(boxes: Array) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 8113
	var solid: Array[Rect2] = []
	for b: Array in boxes:
		if b[0] == K.FLOOR or b[0] == K.BED:
			continue
		var c: Vector3 = b[1]
		var s: Vector3 = b[2]
		var r := maxf(s.x, s.z) * 0.5 if b[3] != Vector3.ZERO else 0.0
		var hx := maxf(s.x * 0.5, r) + 3.0
		var hz := maxf(s.z * 0.5, r) + 3.0
		solid.append(Rect2(c.x - hx, c.z - hz, hx * 2.0, hz * 2.0))
	var out: Array = []
	var tries := 0
	while out.size() < TREE_COUNT and tries < 4000:
		tries += 1
		var p := Vector2(rng.randf_range(-165.0, 165.0), rng.randf_range(-128.0, 128.0))
		if absf(p.x) > 128.0 and absf(p.y) < 20.0:
			continue  # keep the approach to the bases clear
		if p.y > CinderBasinLayout.RIVER_Z0 - 4.0 and p.y < CinderBasinLayout.RIVER_Z1 + 4.0:
			continue
		if _on_road(p):
			continue
		var blocked := false
		for r in solid:
			if r.has_point(p):
				blocked = true
				break
		if not blocked:
			out.append([Vector3(p.x, 0.0, p.y), rng.randf_range(2.6, 5.2), rng.randf() * 360.0])
	return out


static func _on_road(p: Vector2) -> bool:
	for v in [-60.0, -30.0, 0.0, 30.0, 60.0]:
		if absf(p.y - v) < 6.0 and absf(p.x) < 68.0:
			return true
		if absf(p.x - v) < 6.0 and absf(p.y) < 78.0:
			return true
	return absf(p.y) < 6.0 and absf(p.x) < 135.0
