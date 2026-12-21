class_name DeployView
extends Node3D
## Battle royale deployment as the player sees it: the helicopter flying its
## route (same maths as the server, from the route in the zone block), a
## chase camera while riding, the canopy overhead while gliding, wind and
## engine audio, and a small altitude / speed / jump-prompt readout.

var _route: BattleRoyaleDeployment
var _route_start: int = -1
var _heli: TransportHelicopter
var _canopy: MeshInstance3D
var _engine: AudioStreamPlayer3D
var _wind: AudioStreamPlayer
var _label: Label
var _layer: CanvasLayer
var _last_state: int = -1
var _last_heli := Vector3.ZERO
var _turn: float = 0.0
var _chute_sfx: AudioStreamPlayer
var _prompt_alpha: float = 0.0


func _ready() -> void:
	_heli = TransportHelicopter.new()
	_heli.visible = false
	add_child(_heli)
	_engine = AudioStreamPlayer3D.new()
	_engine.stream = load("res://audio/generated/heli_loop.wav")
	_engine.max_distance = 400.0
	_engine.unit_size = 25.0
	_engine.volume_db = -4.0
	_heli.add_child(_engine)
	_wind = AudioStreamPlayer.new()
	_wind.stream = load("res://audio/generated/wind_loop.wav")
	_wind.volume_db = -80.0
	add_child(_wind)
	_chute_sfx = AudioStreamPlayer.new()
	_chute_sfx.stream = load("res://audio/generated/chute_open.wav")
	add_child(_chute_sfx)
	_canopy = _make_canopy(Color(0.35, 0.9, 1.0))
	_canopy.visible = false
	_layer = CanvasLayer.new()
	_layer.layer = 5
	add_child(_layer)
	_label = Label.new()
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_label.offset_top = -190
	_label.offset_left = -300
	_label.offset_right = 300
	_label.add_theme_font_size_override("font_size", 22)
	_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_label.add_theme_constant_override("outline_size", 6)
	_label.visible = false
	_layer.add_child(_label)


## A rounded canopy (half sphere) for the sky-diver, tinted in `color`.
static func _make_canopy(color: Color) -> MeshInstance3D:
	var sphere := SphereMesh.new()
	sphere.radius = 2.4
	sphere.height = 2.4
	sphere.is_hemisphere = true
	sphere.radial_segments = 16
	sphere.rings = 6
	var m := StandardMaterial3D.new()
	m.albedo_color = color.darkened(0.35)
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = 0.6
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var node := MeshInstance3D.new()
	node.mesh = sphere
	node.material_override = m
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


## Called every frame with the server route (`heli`, {} when none), the
## fractional server tick, and our own state. `view` is the first-person view
## (its camera is moved to chase the helicopter while we ride it).
func update(heli: Dictionary, tick: float, state: PlayerSimState, view: FirstPersonView, look_yaw: float, look_pitch: float, delta: float) -> void:
	if heli.is_empty():
		_route = null
		_route_start = -1
		_heli.visible = false
		_engine.stop()
	else:
		if _route == null or _route_start != int(heli.t0):
			_route = BattleRoyaleDeployment.from_dict(heli)
			_route_start = int(heli.t0)
		var pos := _route.position_at(tick)
		var d := _route.direction()
		_heli.visible = true
		if not _engine.playing:
			_engine.play()
		_heli.global_position = pos
		_heli.rotation.y = atan2(-d.x, -d.y)
		_heli.animate(delta, 0.0)
		_last_heli = pos
	var s := state
	var riding := s != null and s.alive and s.move_state == PlayerSimState.Move.TRANSPORT and _route != null
	if riding:
		# Chase camera: behind the craft along the look direction, aimed at it.
		var dir := Vector3(-sin(look_yaw) * cos(look_pitch), sin(look_pitch), -cos(look_yaw) * cos(look_pitch))
		var target := _last_heli + Vector3(0, 1.5, 0)
		view.global_position = target - dir * 26.0 + Vector3(0, 2.0, 0)
		view.camera.look_at(target, Vector3.UP)
		view.camera.fov = 70.0
	var air := s != null and s.alive and (s.move_state == PlayerSimState.Move.FALL or s.move_state == PlayerSimState.Move.GLIDE)
	var gliding := air and s.move_state == PlayerSimState.Move.GLIDE
	if _canopy.get_parent() != view.camera:
		if _canopy.get_parent() != null:
			_canopy.get_parent().remove_child(_canopy)
		view.camera.add_child(_canopy)
		_canopy.position = Vector3(0, 1.9, -1.6)
		_canopy.rotation_degrees = Vector3(-28, 0, 0)
		_canopy.scale = Vector3(0.75, 0.75, 0.75)
	_canopy.visible = gliding
	view.set_viewmodel_visible(not (riding or air))
	if s != null and _last_state != s.move_state:
		if s.move_state == PlayerSimState.Move.GLIDE and _last_state == PlayerSimState.Move.FALL:
			_chute_sfx.play()
		_last_state = s.move_state
	var wind_target := -80.0
	if air:
		wind_target = clampf(-30.0 + absf(s.velocity.y) * 0.45, -30.0, -2.0)
	_wind.volume_db = lerpf(_wind.volume_db, wind_target, minf(1.0, delta * 3.0))
	if _wind.volume_db > -60.0 and not _wind.playing:
		_wind.play()
	elif _wind.volume_db <= -60.0 and _wind.playing:
		_wind.stop()
	if air:
		view.camera.fov = clampf(view.camera.fov + (14.0 if s.move_state == PlayerSimState.Move.FALL else 4.0), 70.0, 110.0)
	_update_label(s, riding, air)


func _update_label(s: PlayerSimState, riding: bool, air: bool) -> void:
	if s == null or not s.alive or (not riding and not air):
		_label.visible = false
		return
	_label.visible = true
	var agl := s.position.y
	if riding:
		var open := _route != null and _route.in_window(_server_tick_hint)
		_label.text = tr("DEPLOY_RIDING") % [roundi(agl), roundi(BattleRoyaleDeployment.SPEED * 3.6)] \
				+ "\n" + (tr("DEPLOY_JUMP_NOW") if open else tr("DEPLOY_WAIT_WINDOW"))
		_label.add_theme_color_override("font_color", UiStyle.ACCENT if open else UiStyle.TEXT)
	else:
		var speed := Vector3(s.velocity.x, 0, s.velocity.z).length()
		var hint := tr("DEPLOY_OPEN_CHUTE") if s.move_state == PlayerSimState.Move.FALL else tr("DEPLOY_GLIDING")
		_label.text = tr("DEPLOY_AIR") % [roundi(agl), roundi(absf(s.velocity.y) * 3.6), roundi(speed * 3.6)] + "\n" + hint
		_label.add_theme_color_override("font_color", UiStyle.TEXT)


var _server_tick_hint: float = 0.0


func set_tick_hint(tick: float) -> void:
	_server_tick_hint = tick
