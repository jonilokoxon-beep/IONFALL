class_name BattleRoyaleDirector
extends RefCounted
## Authoritative match-flow and Toxic Collapse zone model for VANTAFRONT.
## This class is deliberately deterministic and tick-based: the host/server owns
## it and publishes snapshots; clients must render snapshots, never simulate
## their own phase schedule or choose their own safe zone.

enum Phase { WAITING, WARNING, SHRINKING, HOLDING, FINAL, ENDED }

const DEFAULT_PHASES: Array[Dictionary] = [
	{"radius": 720.0, "warning_ticks": 45 * 60, "shrink_ticks": 90 * 60, "hold_ticks": 30 * 60, "damage_per_second": 4.0},
	{"radius": 480.0, "warning_ticks": 35 * 60, "shrink_ticks": 75 * 60, "hold_ticks": 25 * 60, "damage_per_second": 7.0},
	{"radius": 300.0, "warning_ticks": 30 * 60, "shrink_ticks": 60 * 60, "hold_ticks": 20 * 60, "damage_per_second": 11.0},
	{"radius": 160.0, "warning_ticks": 25 * 60, "shrink_ticks": 50 * 60, "hold_ticks": 15 * 60, "damage_per_second": 16.0},
	{"radius": 75.0, "warning_ticks": 20 * 60, "shrink_ticks": 40 * 60, "hold_ticks": 10 * 60, "damage_per_second": 22.0},
	{"radius": 24.0, "warning_ticks": 15 * 60, "shrink_ticks": 30 * 60, "hold_ticks": 0, "damage_per_second": 30.0},
]
const TICK_RATE := 60

var phase: int = Phase.WAITING
var phase_index: int = -1
var phase_started_tick: int = 0
var current_center := Vector2.ZERO
var current_radius: float = 0.0
var target_center := Vector2.ZERO
var target_radius: float = 0.0
var initial_center := Vector2.ZERO
var initial_radius: float = 0.0
var _shrink_start_center := Vector2.ZERO
var _shrink_start_radius: float = 0.0
var phase_data: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()


## Phases for an arena of `radius` metres: the circle sizes are fractions of it
## and every duration is multiplied by `time_scale` (DEFAULT_PHASES are tuned
## for a very large map; small arenas need shorter timers).
static func scaled_phases(radius: float, time_scale: float = 1.0) -> Array[Dictionary]:
	const FRACTIONS := [0.62, 0.40, 0.24, 0.12, 0.05, 0.02]
	var out: Array[Dictionary] = []
	for i in DEFAULT_PHASES.size():
		var d: Dictionary = DEFAULT_PHASES[i].duplicate()
		d.radius = radius * float(FRACTIONS[i])
		for k in ["warning_ticks", "shrink_ticks", "hold_ticks"]:
			d[k] = int(round(int(d[k]) * time_scale))
		d.shrink_ticks = maxi(int(d.shrink_ticks), 1)
		out.append(d)
	return out


func configure(center: Vector2, radius: float, phases: Array[Dictionary] = DEFAULT_PHASES, seed: int = 1) -> bool:
	if radius <= 0.0 or phases.is_empty():
		return false
	for p: Dictionary in phases:
		if float(p.get("radius", 0.0)) <= 0.0 or int(p.get("warning_ticks", 0)) < 0 \
				or int(p.get("shrink_ticks", 0)) <= 0 or int(p.get("hold_ticks", 0)) < 0 \
				or float(p.get("damage_per_second", 0.0)) <= 0.0:
			return false
	phase_data = phases.duplicate(true)
	initial_center = center
	initial_radius = radius
	current_center = center
	current_radius = radius
	target_center = center
	target_radius = radius
	_rng.seed = seed
	phase = Phase.WAITING
	phase_index = -1
	phase_started_tick = 0
	return true


func start(at_tick: int) -> void:
	if phase_data.is_empty():
		return
	phase_index = 0
	phase = Phase.WARNING
	phase_started_tick = maxi(at_tick, 0)
	_choose_target()


## Call only from the authoritative simulation tick. Returns a fresh snapshot.
func advance(at_tick: int) -> Dictionary:
	if phase == Phase.WAITING or phase == Phase.ENDED:
		return snapshot(at_tick)
	# Loop so a late or jumping tick still lands in the right phase (one
	# transition per pass); the guard stops an endless loop on bad data.
	for _guard in range(phase_data.size() * 3 + 3):
		var before := phase
		var before_index := phase_index
		_step(at_tick)
		if phase == before and phase_index == before_index:
			break
	return snapshot(at_tick)


func _step(at_tick: int) -> void:
	var elapsed := maxi(at_tick - phase_started_tick, 0)
	var p: Dictionary = phase_data[phase_index] if phase_index >= 0 and phase_index < phase_data.size() else {}
	match phase:
		Phase.WARNING:
			if elapsed >= int(p.warning_ticks):
				phase = Phase.SHRINKING
				phase_started_tick += int(p.warning_ticks)
				_shrink_start_center = current_center
				_shrink_start_radius = current_radius
				elapsed = maxi(at_tick - phase_started_tick, 0)
		Phase.SHRINKING:
			pass
	if phase == Phase.SHRINKING:
		var duration := maxi(int(p.shrink_ticks), 1)
		var t := clampf(float(elapsed) / float(duration), 0.0, 1.0)
		# Linear from where the shrink began, so it is the same however often it is called.
		current_center = _shrink_start_center.lerp(target_center, t)
		current_radius = lerpf(_shrink_start_radius, target_radius, t)
		if elapsed >= duration:
			current_center = target_center
			current_radius = target_radius
			phase = Phase.HOLDING
			phase_started_tick += duration
		return
	if phase == Phase.HOLDING:
		elapsed = maxi(at_tick - phase_started_tick, 0)
		if elapsed >= int(p.hold_ticks):
			phase_started_tick += int(p.hold_ticks)
			phase_index += 1
			if phase_index >= phase_data.size():
				phase = Phase.FINAL
			else:
				phase = Phase.WARNING
				_choose_target()


func finish() -> void:
	phase = Phase.ENDED


func is_inside(position: Vector2) -> bool:
	return position.distance_squared_to(current_center) <= current_radius * current_radius


func outside_damage(position: Vector2, delta_ticks: int) -> float:
	if is_inside(position) or phase == Phase.WAITING or phase == Phase.ENDED:
		return 0.0
	var dps := 1.0
	if phase_index >= 0 and phase_index < phase_data.size():
		dps = float(phase_data[phase_index].damage_per_second)
	return dps * float(maxi(delta_ticks, 0)) / float(TICK_RATE)


func snapshot(at_tick: int) -> Dictionary:
	var elapsed := maxi(at_tick - phase_started_tick, 0)
	var remaining := 0
	if phase_index >= 0 and phase_index < phase_data.size():
		var p: Dictionary = phase_data[phase_index]
		match phase:
			Phase.WARNING: remaining = maxi(int(p.warning_ticks) - elapsed, 0)
			Phase.SHRINKING: remaining = maxi(int(p.shrink_ticks) - elapsed, 0)
			Phase.HOLDING: remaining = maxi(int(p.hold_ticks) - elapsed, 0)
	return {
		"phase": phase,
		"phase_index": phase_index,
		"phase_started_tick": phase_started_tick,
		"server_tick": at_tick,
		"center": current_center,
		"radius": current_radius,
		"target_center": target_center,
		"target_radius": target_radius,
		"seconds_remaining": float(remaining) / float(TICK_RATE),
		"damage_per_second": float(phase_data[phase_index].damage_per_second) if phase_index >= 0 and phase_index < phase_data.size() else 0.0,
	}


func _choose_target() -> void:
	var next_radius := float(phase_data[phase_index].radius)
	next_radius = minf(next_radius, current_radius)
	# Keep the next circle fully within the current playable circle. This avoids
	# an impossible target zone and keeps the transition deterministic by seed.
	var max_offset := maxf(current_radius - next_radius, 0.0)
	var angle := _rng.randf_range(0.0, TAU)
	var distance := _rng.randf_range(0.0, max_offset)
	target_center = current_center + Vector2(cos(angle), sin(angle)) * distance
	target_radius = next_radius
