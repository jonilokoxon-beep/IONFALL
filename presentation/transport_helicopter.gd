class_name TransportHelicopter
extends Node3D
## VANTAFRONT's deployment helicopter: a procedural sci-fi tilt-fan transport
## (our own geometry, no third-party model). Nose points to -Z. Two ducted
## fans spin on wing pylons, nav lights blink, the belly glows and the whole
## craft banks gently. Origin = the cabin floor, where riders stand.

const HULL := Color(0.20, 0.22, 0.26)
const HULL_LIGHT := Color(0.46, 0.50, 0.56)
const GLOW := Color(0.35, 0.9, 1.0)

var _fans: Array[Node3D] = []
var _lights: Array[MeshInstance3D] = []
var _t: float = 0.0
var _bank: float = 0.0


func _init() -> void:
	name = "TransportHelicopter"
	var hull := _mat(HULL, 0.45, 0.6)
	var light := _mat(HULL_LIGHT, 0.5, 0.4)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.15, 0.35, 0.5, 0.7)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.05
	glass.metallic = 0.6
	glass.emission_enabled = true
	glass.emission = GLOW
	glass.emission_energy_multiplier = 0.4
	var glow := _glow_mat(GLOW, 2.4)
	# Fuselage: a long capsule with a flat belly and a glazed nose.
	_add(_capsule(1.5, 9.0), hull, Vector3(0, 1.4, 0.0), Vector3(90, 0, 0))
	_add(_box(2.6, 0.25, 7.0), light, Vector3(0, 0.0, 0.3))  # cabin floor
	_add(_sphere(1.25), glass, Vector3(0, 1.7, -4.3), Vector3.ZERO, Vector3(1.0, 0.8, 1.2))  # cockpit
	_add(_box(2.9, 1.6, 0.15), glass, Vector3(0, 1.45, 0.6))  # cabin windows (read as a lit cabin)
	# Tail boom, fin and stabilisers.
	_add(_box(0.7, 0.7, 6.5), hull, Vector3(0, 1.9, 7.2))
	_add(_box(0.18, 2.6, 1.8), hull, Vector3(0, 3.1, 9.7), Vector3(-18, 0, 0))
	_add(_box(4.2, 0.12, 1.2), light, Vector3(0, 2.0, 9.9))
	# Wings with a pylon each; the ducted fans sit at the tips.
	for side in [-1.0, 1.0]:
		_add(_box(4.8, 0.28, 1.8), light, Vector3(side * 3.4, 2.1, 0.8))
		var duct := Node3D.new()
		duct.position = Vector3(side * 6.2, 2.5, 0.8)
		add_child(duct)
		var ring := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 1.45
		torus.outer_radius = 1.75
		torus.rings = 18
		torus.ring_segments = 6
		ring.mesh = torus
		ring.material_override = hull
		duct.add_child(ring)
		var rim := MeshInstance3D.new()
		var rim_mesh := TorusMesh.new()
		rim_mesh.inner_radius = 1.7
		rim_mesh.outer_radius = 1.74
		rim_mesh.rings = 18
		rim_mesh.ring_segments = 4
		rim.mesh = rim_mesh
		rim.material_override = glow
		rim.position.y = 0.05
		duct.add_child(rim)
		var fan := Node3D.new()
		duct.add_child(fan)
		for k in 5:
			var blade := MeshInstance3D.new()
			blade.mesh = _box(0.22, 0.04, 1.45)
			blade.material_override = light
			blade.rotation.y = TAU * k / 5.0
			blade.position = Vector3(sin(blade.rotation.y), 0, cos(blade.rotation.y)) * 0.72
			fan.add_child(blade)
		_fans.append(fan)
		# Navigation lights on the wing tips: port red, starboard green.
		var nav := MeshInstance3D.new()
		nav.mesh = _sphere(0.18)
		nav.material_override = _glow_mat(Color(1, 0.15, 0.15) if side < 0.0 else Color(0.2, 1, 0.3), 4.0)
		nav.position = Vector3(side * 8.1, 2.1, 0.8)
		add_child(nav)
		_lights.append(nav)
	# Belly glow strips and landing skids.
	_add(_box(1.6, 0.06, 5.5), glow, Vector3(0, -0.14, 0.3))
	for side in [-1.0, 1.0]:
		_add(_box(0.12, 0.12, 6.0), hull, Vector3(side * 1.1, -0.7, 0.2))
		for z in [-1.8, 2.2]:
			_add(_box(0.1, 0.7, 0.1), hull, Vector3(side * 1.1, -0.35, z))
	var belly := OmniLight3D.new()
	belly.light_color = GLOW
	belly.light_energy = 2.0
	belly.omni_range = 18.0
	belly.position = Vector3(0, -1.5, 0)
	add_child(belly)
	RenderLayers.mark_dynamic(self)


## Spins the fans and banks with `turn` (-1..1).
func animate(delta: float, turn: float = 0.0) -> void:
	_t += delta
	for f in _fans:
		f.rotation.y += delta * 38.0
	for i in _lights.size():
		_lights[i].visible = fmod(_t + i * 0.5, 1.0) < 0.35
	_bank = lerpf(_bank, -turn * 0.25, minf(1.0, delta * 2.0))
	rotation.z = _bank + sin(_t * 0.9) * 0.015
	rotation.x = sin(_t * 0.7 + 1.0) * 0.012


func _add(mesh: Mesh, mat: Material, pos: Vector3, rot_deg: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE) -> void:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	m.position = pos
	m.rotation_degrees = rot_deg
	m.scale = scl
	add_child(m)


static func _box(x: float, y: float, z: float) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = Vector3(x, y, z)
	return b


static func _sphere(r: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 14
	s.rings = 8
	return s


static func _capsule(r: float, h: float) -> CapsuleMesh:
	var c := CapsuleMesh.new()
	c.radius = r
	c.height = h
	c.radial_segments = 16
	c.rings = 6
	return c


static func _mat(c: Color, rough: float, metal: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	return m


static func _glow_mat(c: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c.darkened(0.5)
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = energy
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m
