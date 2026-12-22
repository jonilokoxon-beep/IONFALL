class_name BattleRoyaleDeployment
extends RefCounted
## The transport helicopter's flight: a straight, seeded route across the map
## at altitude. Everything derives from (from, to, speed, start tick), so the
## server, clients and bots compute the same position at the same tick.

const ALTITUDE := 230.0
const SPEED := 24.0  ## m/s along the route
const CABIN_DROP := 0.3  ## riders stand this far under the helicopter origin (its cabin floor)

var from := Vector2.ZERO
var to := Vector2.ZERO
var start_tick: int = 0
var end_tick: int = 0
## Jumping is allowed only while the helicopter is within this radius of the centre.
var centre := Vector2.ZERO
var window_radius := 0.0


## A route through (centre + offset) at a seeded angle, long enough to cross
## the whole play area plus `lead` metres on each side.
func plan(p_centre: Vector2, radius: float, seed_value: int, tick: int, lead: float = 60.0) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value ^ 0xE11C
	var angle := rng.randf() * TAU
	var dir := Vector2.from_angle(angle)
	var side := Vector2(-dir.y, dir.x)
	var mid := p_centre + side * rng.randf_range(-0.25, 0.25) * radius
	var half := radius + lead
	from = mid - dir * half
	to = mid + dir * half
	centre = p_centre
	window_radius = radius
	start_tick = tick
	end_tick = tick + ceili(from.distance_to(to) / SPEED * Sim.TICK_RATE)


func direction() -> Vector2:
	return (to - from).normalized()


func progress(tick: float) -> float:
	return clampf((float(tick) - start_tick) / maxf(float(end_tick - start_tick), 1.0), 0.0, 1.0)


func position_at(tick: float) -> Vector3:
	var xz := from.lerp(to, progress(tick))
	return Vector3(xz.x, ALTITUDE, xz.y)


func velocity() -> Vector3:
	var d := direction() * SPEED
	return Vector3(d.x, 0.0, d.y)


## Where a rider's feet are (`slot` spreads the cabin a little).
func rider_position(tick: int, slot: int) -> Vector3:
	var d := direction()
	var side := Vector2(-d.y, d.x)
	var off := side * (float(slot % 5) - 2.0) * 0.6 - d * float((slot / 5) % 4) * 0.7
	return position_at(tick) + Vector3(off.x, -CABIN_DROP, off.y)


func in_window(tick: int) -> bool:
	var p := position_at(tick)
	return centre.distance_to(Vector2(p.x, p.z)) <= window_radius


func finished(tick: int) -> bool:
	return tick >= end_tick


func to_dict() -> Dictionary:
	return {"fx": from.x, "fz": from.y, "tx": to.x, "tz": to.y, "t0": start_tick, "t1": end_tick,
			"cx": centre.x, "cz": centre.y, "wr": window_radius}


static func from_dict(d: Dictionary) -> BattleRoyaleDeployment:
	var r := BattleRoyaleDeployment.new()
	r.from = Vector2(d.fx, d.fz)
	r.to = Vector2(d.tx, d.tz)
	r.start_tick = d.t0
	r.end_tick = d.t1
	r.centre = Vector2(d.cx, d.cz)
	r.window_radius = d.wr
	return r
