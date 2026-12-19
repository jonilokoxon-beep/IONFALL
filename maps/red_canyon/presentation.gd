extends Node3D
## Procedural desert presentation: sandstone, mesa, rocky ridges and warm sky.
func _ready() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.58, 0.38, 0.22)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.82, 0.66, 0.46)
	env.ambient_light_energy = 1.0
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = Color(0.72, 0.49, 0.29)
	env.fog_density = 0.0012
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, 32, 0)
	sun.light_color = Color(1.0, 0.78, 0.53)
	sun.light_energy = 1.65
	sun.shadow_enabled = true
	add_child(sun)
	for b in RedCanyonLayout.boxes():
		var kind: int = b[0]
		if kind == RedCanyonLayout.Kind.FLOOR:
			_add_box("SandField", b[1], b[2], Color(0.48, 0.31, 0.16))
		elif kind == RedCanyonLayout.Kind.WALL:
			_add_box("CanyonRock", b[1], b[2], Color(0.36, 0.20, 0.11))
		elif kind == RedCanyonLayout.Kind.PLATFORM:
			_add_box("Mesa", b[1], b[2], Color(0.55, 0.34, 0.18))
		elif kind == RedCanyonLayout.Kind.COVER:
			_add_box("RockCover", b[1], b[2], Color(0.42, 0.25, 0.13))
		elif kind == RedCanyonLayout.Kind.RAMP:
			_add_box("MesaRamp", b[1], b[2], Color(0.52, 0.32, 0.17), b[3])

func _add_box(label: String, pos: Vector3, size: Vector3, color: Color, rot: Vector3 = Vector3.ZERO) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 1.0
	mesh.material = mat
	var node := MeshInstance3D.new()
	node.name = label
	node.mesh = mesh
	node.position = pos
	node.rotation_degrees = rot
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(node)
