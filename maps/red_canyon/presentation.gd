extends Node3D
## RED CANYON presentation: a warm desert battlefield built at load time from
## RedCanyonLayout. Geometry is merged into one mesh per surface type (a
## handful of draw calls, friendly to the Mobile renderer), rock and sand use
## one triplanar shader with sedimentary banding, and the sky, sun and haze
## give the map its own look. No baked lightmap or large textures are needed.

const ROCK_SHADER := preload("res://maps/red_canyon/rock.gdshader")

const SAND := Color(0.74, 0.52, 0.30)
const SAND_DARK := Color(0.55, 0.36, 0.20)
const CLIFF_A := Color(0.52, 0.26, 0.14)
const CLIFF_B := Color(0.74, 0.40, 0.21)
const CLIFF_C := Color(0.36, 0.17, 0.10)
const MESA_A := Color(0.66, 0.36, 0.19)
const MESA_B := Color(0.82, 0.52, 0.28)
const GRAPHITE := Color(0.15, 0.16, 0.18)
const TEAM_WEST := Color(0.35, 0.9, 1.0)  ## GameMode.TEAM_PALETTE[0], cyan
const TEAM_EAST := Color(1.0, 0.6, 0.25)  ## GameMode.TEAM_PALETTE[1], orange


func _ready() -> void:
	_build_environment()
	_build_geometry()


func _build_environment() -> void:
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.20, 0.36, 0.62)
	sky_mat.sky_horizon_color = Color(0.96, 0.70, 0.48)
	sky_mat.ground_horizon_color = Color(0.86, 0.58, 0.38)
	sky_mat.ground_bottom_color = Color(0.40, 0.26, 0.17)
	sky_mat.sky_curve = 0.22
	sky_mat.sun_angle_max = 28.0
	sky_mat.sun_curve = 0.12
	var sky := Sky.new()
	sky.sky_material = sky_mat
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.85
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = Color(0.88, 0.62, 0.42)
	env.fog_light_energy = 1.0
	env.fog_density = 0.0021
	env.fog_sun_scatter = 0.3
	env.fog_sky_affect = 0.35
	var world := WorldEnvironment.new()
	world.name = "CanyonEnvironment"
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-34.0, 58.0, 0.0)
	sun.light_color = Color(1.0, 0.80, 0.58)
	sun.light_energy = 1.55
	sun.shadow_enabled = true
	sun.shadow_bias = 0.06
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 150.0
	add_child(sun)


func _build_geometry() -> void:
	var surfaces := {}  ## kind -> SurfaceTool
	for b: Array in RedCanyonLayout.boxes():
		_append(surfaces, int(b[0]), b[1], b[2], b[3])
	var materials := {
		RedCanyonLayout.Kind.FLOOR: _rock_material(SAND, SAND_DARK, SAND, 0.0, 0.5, 0.05),
		RedCanyonLayout.Kind.WALL: _rock_material(CLIFF_A, CLIFF_B, CLIFF_C, 1.0, 1.0, 0.45),
		RedCanyonLayout.Kind.PLATFORM: _rock_material(MESA_A, MESA_B, CLIFF_A, 1.0, 1.4, 0.55),
		RedCanyonLayout.Kind.ROCK: _rock_material(CLIFF_A, MESA_B, CLIFF_C, 1.0, 2.2, 0.35),
		RedCanyonLayout.Kind.COVER: _rock_material(CLIFF_C, CLIFF_A, SAND_DARK, 1.0, 2.0, 0.3),
		RedCanyonLayout.Kind.RAMP: _rock_material(SAND, MESA_B, SAND_DARK, 0.4, 0.8, 0.9),
		RedCanyonLayout.Kind.FORT: _fort_material(),
	}
	var names := {
		RedCanyonLayout.Kind.FLOOR: "SandField", RedCanyonLayout.Kind.WALL: "CanyonCliffs",
		RedCanyonLayout.Kind.PLATFORM: "Mesas", RedCanyonLayout.Kind.ROCK: "Boulders",
		RedCanyonLayout.Kind.COVER: "RockCover", RedCanyonLayout.Kind.RAMP: "Ramps",
		RedCanyonLayout.Kind.FORT: "FortWalls",
	}
	for kind: int in surfaces:
		_add_mesh(names[kind], surfaces[kind], materials[kind], true)
	_build_decor()


func _build_decor() -> void:
	var groups := {}  ## tag -> SurfaceTool
	for d: Array in RedCanyonLayout.decor():
		_append(groups, d[4], d[1], d[2], d[3])
	if groups.has(&"mesa"):
		# Distant mesas: hazier and never shadowing the field.
		var far := _rock_material(MESA_A, MESA_B, CLIFF_A, 1.0, 0.5, 0.2)
		_add_mesh("DistantMesas", groups[&"mesa"], far, false)
	if groups.has(&"far_ground"):
		_add_mesh("FarGround", groups[&"far_ground"], _rock_material(SAND, SAND_DARK, SAND, 0.0, 0.25, 0.05), false)
	if groups.has(&"trim_west"):
		_add_mesh("TrimWest", groups[&"trim_west"], _trim_material(TEAM_WEST), false)
	if groups.has(&"trim_east"):
		_add_mesh("TrimEast", groups[&"trim_east"], _trim_material(TEAM_EAST), false)


func _append(into: Dictionary, key: Variant, pos: Vector3, size: Vector3, rot_deg: Vector3) -> void:
	if not into.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		into[key] = st
	var box := BoxMesh.new()
	box.size = size
	var xf := Transform3D(Basis.from_euler(rot_deg * (PI / 180.0)), pos)
	(into[key] as SurfaceTool).append_from(box, 0, xf)


func _add_mesh(label: String, st: SurfaceTool, mat: Material, casts_shadow: bool) -> void:
	st.set_material(mat)
	var node := MeshInstance3D.new()
	node.name = label
	node.mesh = st.commit()
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if casts_shadow \
			else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


func _rock_material(a: Color, b: Color, c: Color, banding: float, grain: float, cap: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = ROCK_SHADER
	m.set_shader_parameter("color_a", a)
	m.set_shader_parameter("color_b", b)
	m.set_shader_parameter("color_c", c)
	m.set_shader_parameter("sand_cap", SAND)
	m.set_shader_parameter("banding", banding)
	m.set_shader_parameter("grain_scale", grain)
	m.set_shader_parameter("cap_amount", cap)
	return m


func _fort_material() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = GRAPHITE
	m.roughness = 0.78
	m.metallic = 0.25
	return m


func _trim_material(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color.darkened(0.55)
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = 2.2
	m.roughness = 0.5
	return m
