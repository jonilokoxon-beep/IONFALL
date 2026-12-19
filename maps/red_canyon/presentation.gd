extends Node3D
## RED CANYON visual world: five readable sectors, layered desert silhouettes.

const SAND := Color(0.48, 0.31, 0.16)
const ROCK := Color(0.36, 0.20, 0.11)
const WALL := Color(0.27, 0.25, 0.22)
const METAL := Color(0.19, 0.22, 0.24)
const ORANGE := Color(0.92, 0.34, 0.09)

func _ready() -> void:
	_build_environment()
	for b in RedCanyonLayout.boxes():
		var kind: int = b[0]
		match kind:
			RedCanyonLayout.Kind.FLOOR:
				_add_box("DesertGround", b[1], b[2], SAND)
			RedCanyonLayout.Kind.WALL:
				pass # Collision-only perimeter; natural cliff silhouettes are rendered separately.
			RedCanyonLayout.Kind.PLATFORM:
				_add_box("SandstoneMesa", b[1], b[2], Color(0.57, 0.36, 0.19), b[3])
			RedCanyonLayout.Kind.COVER:
				_add_box("BattlefieldCover", b[1], b[2], Color(0.39, 0.25, 0.15), b[3])
			RedCanyonLayout.Kind.STRUCTURE:
				_add_box("RuinedFacility", b[1], b[2], METAL, b[3])
	_add_rock_clusters()
	_add_cliff_rims()
	_add_roads()
	_add_sector_landmarks()


func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.58, 0.38, 0.22)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.82, 0.66, 0.46)
	env.ambient_light_energy = 1.0
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = Color(0.72, 0.49, 0.29)
	env.fog_density = 0.00075
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, 32, 0)
	sun.light_color = Color(1.0, 0.78, 0.53)
	sun.light_energy = 1.55
	sun.shadow_enabled = true
	add_child(sun)


func _add_rock_clusters() -> void:
	var mesh := SphereMesh.new()
	mesh.radial_segments = 8
	mesh.rings = 4
	mesh.radius = 1.0
	mesh.height = 2.0
	var colors := [ROCK, Color(0.43, 0.235, 0.14), Color(0.51, 0.30, 0.18)]
	var materials: Array[StandardMaterial3D] = []
	for color in colors:
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		mat.roughness = 1.0
		materials.append(mat)
	for rock in RedCanyonLayout.rocks():
		var node := MeshInstance3D.new()
		node.name = "CanyonBoulder"
		node.mesh = mesh
		node.material_override = materials[int(rock[3])]
		node.position = rock[0]
		node.scale = rock[1]
		node.rotation_degrees = rock[2]
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		add_child(node)



func _add_cliff_rims() -> void:
	var mesh := SphereMesh.new()
	mesh.radial_segments = 8
	mesh.rings = 4
	mesh.radius = 1.0
	mesh.height = 2.0
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.31, 0.17, 0.105)
	mat.roughness = 1.0
	mesh.material = mat
	var ridges := [
		[Vector3(-126, 4.5, -82), Vector3(13, 8, 26)],
		[Vector3(-129, 4.0, -28), Vector3(12, 7, 23)],
		[Vector3(-127, 4.5, 38), Vector3(13, 8, 25)],
		[Vector3(-124, 4.0, 84), Vector3(13, 7, 24)],
		[Vector3(126, 4.5, -82), Vector3(13, 8, 26)],
		[Vector3(129, 4.0, -28), Vector3(12, 7, 23)],
		[Vector3(127, 4.5, 38), Vector3(13, 8, 25)],
		[Vector3(124, 4.0, 84), Vector3(13, 7, 24)],
		[Vector3(-76, 4.0, -101), Vector3(27, 7, 12)],
		[Vector3(76, 4.0, -101), Vector3(27, 7, 12)],
		[Vector3(-76, 4.0, 101), Vector3(27, 7, 12)],
		[Vector3(76, 4.0, 101), Vector3(27, 7, 12)]
	]
	for ridge in ridges:
		var node := MeshInstance3D.new()
		node.name = "NaturalCanyonRidge"
		node.mesh = mesh
		node.position = ridge[0]
		node.scale = ridge[1]
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		add_child(node)

func _add_roads() -> void:
	# Broad, low-contrast tracks connect the named combat sectors.
	_add_box("WestEastConvoyRoad", Vector3(0, 0.015, 0), Vector3(214, 0.025, 5.5), Color(0.39, 0.27, 0.17))
	_add_box("NorthSouthDryWash", Vector3(0, 0.02, 0), Vector3(5.0, 0.03, 174), Color(0.43, 0.29, 0.18))
	_add_box("NorthAccessRoad", Vector3(0, 0.025, -70), Vector3(82, 0.035, 4.0), Color(0.42, 0.28, 0.17))
	_add_box("SouthAccessRoad", Vector3(0, 0.025, 70), Vector3(82, 0.035, 4.0), Color(0.42, 0.28, 0.17))


func _add_sector_landmarks() -> void:
	# Low-poly refinery stacks and communication masts; decorative only.
	_add_cylinder("RefineryStackA", Vector3(-8, 5.5, -7), 2.2, 11.0, METAL)
	_add_cylinder("RefineryStackB", Vector3(8, 4.2, 7), 1.6, 8.4, WALL)
	_add_cylinder("WestWaterTank", Vector3(-104, 6.0, -12), 5.0, 2.0, Color(0.25, 0.29, 0.31))
	_add_cylinder("EastRelayTower", Vector3(104, 9.0, 12), 1.0, 18.0, METAL)
	_add_cylinder("NorthQuarrySilo", Vector3(36, 4.5, -82), 3.0, 9.0, WALL)
	_add_cylinder("SouthDryworksSilo", Vector3(-36, 4.5, 82), 3.0, 9.0, WALL)
	for p in [Vector3(-104, 0, -12), Vector3(104, 0, 12), Vector3(0, 0, 0)]:
		var beacon := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(0.45, 5.0, 0.45)
		beacon.mesh = mesh
		beacon.position = p + Vector3.UP * 2.5
		var mat := StandardMaterial3D.new()
		mat.albedo_color = ORANGE
		mat.emission_enabled = true
		mat.emission = ORANGE
		mat.emission_energy_multiplier = 0.7
		beacon.material_override = mat
		add_child(beacon)


func _add_cylinder(label: String, pos: Vector3, radius: float, height: float, color: Color) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 10
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.metallic = 0.25
	mat.roughness = 0.82
	mesh.material = mat
	var node := MeshInstance3D.new()
	node.name = label
	node.mesh = mesh
	node.position = pos
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(node)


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
