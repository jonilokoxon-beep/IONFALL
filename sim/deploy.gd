class_name Deploy
extends RefCounted
## Battle royale deployment movement, shared by the server and client
## prediction: riding the helicopter (the server places the player), free fall
## with steering and a dive, and the canopy glide down to a landing.

const Move := PlayerSimState.Move
const Held := PlayerCommand.Held

const FALL_SPEED := 48.0  ## terminal vertical speed in free fall (m/s)
const DIVE_SPEED := 68.0  ## with SPRINT held
const FALL_HSPEED := 26.0
const DIVE_HSPEED := 38.0
const GLIDE_SPEED := 7.0
const GLIDE_HSPEED := 15.0
const FORCE_OPEN_AGL := 70.0  ## the canopy opens by itself this high above the ground
const FORCE_OPEN_Y := 70.0  ## ...and over a void (no ground below) at this absolute height
const OPEN_MIN_AGL := 25.0
const H_ACCEL := 18.0
const V_ACCEL_FALL := 25.0
const V_ACCEL_GLIDE := 32.0
const LANDING_KEEP := 0.3  ## share of the horizontal speed kept on touchdown


static func step(p: SimPlayer, cmd: PlayerCommand, executed: int) -> void:
	var s := p.state
	var jump_pressed := ActionInput.has(executed, PlayerCommand.Action.JUMP)
	s.sprinting = false
	if s.stance != PlayerSimState.Stance.STAND:
		s.stance = PlayerSimState.Stance.STAND
		p.apply_stance_shape(s.stance)
	if s.move_state == Move.TRANSPORT:
		if jump_pressed:
			s.move_state = Move.FALL
			s.velocity.y = -3.0
		# The server carries the player along the route at the velocity it sets;
		# predicting the same drift keeps the client from snapping every snapshot.
		s.position += s.velocity * Sim.TICK_DT
		p.global_position = s.position
		return
	var dt := Sim.TICK_DT
	var agl := height_above_ground(p)
	if s.move_state == Move.FALL:
		if (jump_pressed and agl > OPEN_MIN_AGL) or agl < FORCE_OPEN_AGL or s.position.y < FORCE_OPEN_Y:
			s.move_state = Move.GLIDE
	var fwd := Vector3(-sin(s.yaw), 0.0, -cos(s.yaw))
	var right := Vector3(cos(s.yaw), 0.0, -sin(s.yaw))
	var mv := cmd.move_vector()
	var wish := right * mv.x + fwd * mv.y
	var wish_len := minf(wish.length(), 1.0)
	var wish_dir := wish.normalized() if wish_len > 0.001 else Vector3.ZERO
	var dive := s.move_state == Move.FALL and cmd.is_held(Held.SPRINT)
	var hmax := GLIDE_HSPEED
	var vtarget := -GLIDE_SPEED
	var vaccel := V_ACCEL_GLIDE
	if s.move_state == Move.FALL:
		hmax = DIVE_HSPEED if dive else FALL_HSPEED
		vtarget = -(DIVE_SPEED if dive else FALL_SPEED)
		vaccel = V_ACCEL_FALL
	s.velocity.y = move_toward(s.velocity.y, vtarget, vaccel * dt)
	var h := Vector3(s.velocity.x, 0.0, s.velocity.z)
	if wish_len > 0.001:
		h = h.move_toward(wish_dir * hmax * wish_len, H_ACCEL * dt)
	elif h.length() > hmax:
		h = h.move_toward(h.normalized() * hmax, H_ACCEL * dt)
	s.velocity.x = h.x
	s.velocity.z = h.z
	PlayerMovement._move_and_collide(p)
	if s.move_state == Move.GROUND:
		s.velocity.x *= LANDING_KEEP
		s.velocity.z *= LANDING_KEEP
		s.air_jumps_left = 1


## Metres from the feet to the ground below (INF over the void).
static func height_above_ground(p: SimPlayer) -> float:
	var pos := p.state.position
	var hit := PlayerMovement._ray(p.get_world_3d().direct_space_state, pos + Vector3.UP * 0.2, pos + Vector3.DOWN * 400.0)
	return INF if hit.is_empty() else pos.y - float(hit.position.y)
