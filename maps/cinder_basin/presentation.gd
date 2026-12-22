extends Node3D
## CINDER BASIN presentation: a warm desert battlefield built at load time from
## CinderBasinLayout. Geometry is merged into one mesh per surface type (a
## handful of draw calls, friendly to the Mobile renderer), rock and sand use
## one triplanar shader with sedimentary banding, and the sky, sun and haze
## give the map its own look. No baked lightmap or large textures are needed.

const ROCK_SHADER := preload("res://maps/red_canyon/rock.gdshader")

const ASH := Color(0.30, 0.29, 0.28)
const ASH_DARK := Color(0.17, 0.16, 0.16)
const BASALT_A := Color(0.14, 0.14, 0.16)
const BASALT_B := Color(0.30, 0.27, 0.26)
const BASALT_C := Color(0.10, 0.10, 0.11)
const EMBER := Color(0.85, 0.34, 0.12)
const CONCRETE := Color(0.46, 0.45, 0.43)
const ROOF_COL := Color(0.30, 0.20, 0.17)
const RUST := Color(0.48, 0.24, 0.14)
const GRAPHITE := Color(0.15, 0.16, 0.18)
const TEAM_WEST := Color(0.35, 0.9, 1.0)  ## GameMode.TEAM_PALETTE[0], cyan
const TEAM_EAST := Color(1.0, 0.6, 0.25)  ## GameMode.TEAM_PALETTE[1], orange


func _ready() -> void:
	_build_environment()
	_build_geometry()
	_build_props()
	_build_dressing()
	_build_atmosphere()


func _build_environment() -> void:
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.18, 0.22, 0.30)
	sky_mat.sky_horizon_color = Color(0.78, 0.50, 0.36)
	sky_mat.ground_horizon_color = Color(0.50, 0.34, 0.27)
	sky_mat.ground_bottom_color = Color(0.16, 0.13, 0.12)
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
	env.fog_light_color = Color(0.46, 0.42, 0.42)
	env.fog_light_energy = 1.0
	env.fog_density = 0.0017
	env.fog_sun_scatter = 0.3
	env.fog_sky_affect = 0.35
	var world := WorldEnvironment.new()
	world.name = "BasinEnvironment"
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-28.0, -50.0, 0.0)
	sun.light_color = Color(1.0, 0.72, 0.50)
	sun.light_energy = 1.35
	sun.shadow_enabled = true
	sun.shadow_bias = 0.06
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 150.0
	add_child(sun)


func _build_geometry() -> void:
	var surfaces := {}  ## kind -> SurfaceTool
	for b: Array in CinderBasinLayout.terrain_boxes():
		_append(surfaces, int(b[0]), b[1], b[2], b[3])
	var K := CinderBasinLayout.Kind
	var materials := {
		K.FLOOR: _rock_material(ASH, ASH_DARK, ASH, 0.0, 0.6, 0.0),
		K.BED: _rock_material(ASH_DARK, BASALT_A, ASH_DARK, 0.0, 1.0, 0.0),
		K.ROCK: _rock_material(BASALT_A, BASALT_B, BASALT_C, 1.0, 1.6, 0.0),
		K.CONCRETE: _surface_material(CONCRETE, 0.9, 0.0, 0.25),
		K.ROOF: _surface_material(ROOF_COL, 0.85, 0.1, 0.3),
		K.METAL: _surface_material(RUST, 0.6, 0.5, 0.2),
		K.COVER: _rock_material(BASALT_C, BASALT_B, ASH_DARK, 1.0, 2.0, 0.0),
		K.RAMP: _rock_material(ASH, BASALT_B, ASH_DARK, 0.4, 0.8, 0.0),
		K.FORT: _fort_material(),
	}
	var names := {
		K.FLOOR: "AshField", K.BED: "RiverBed", K.ROCK: "Basalt", K.CONCRETE: "Concrete", K.ROOF: "Roofs",
		K.METAL: "Metal", K.COVER: "RockCover", K.RAMP: "Ramps", K.FORT: "FortWalls",
	}
	for kind: int in surfaces:
		_add_mesh(names[kind], surfaces[kind], materials[kind], true)
	_build_decor()


func _build_decor() -> void:
	var groups := {}  ## tag -> SurfaceTool
	for d: Array in CinderBasinLayout.decor():
		_append(groups, d[4], d[1], d[2], d[3])
	if groups.has(&"ridge"):
		_add_mesh("DistantRidges", groups[&"ridge"], _rock_material(BASALT_A, BASALT_B, BASALT_C, 1.0, 0.4, 0.0), false)
	if groups.has(&"far_ground"):
		_add_mesh("FarGround", groups[&"far_ground"], _rock_material(ASH, ASH_DARK, ASH, 0.0, 0.25, 0.0), false)
	if groups.has(&"water"):
		var wm := StandardMaterial3D.new()
		wm.albedo_color = Color(0.10, 0.22, 0.28, 0.75)
		wm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		wm.roughness = 0.1
		wm.metallic = 0.4
		_add_mesh("River", groups[&"water"], wm, false)
	if groups.has(&"road"):
		_add_mesh("Roads", groups[&"road"], _flat_material(Color(0.10, 0.10, 0.11), 0.95, 0.0), false)
	if groups.has(&"pad"):
		_add_mesh("FortPads", groups[&"pad"], _fort_material(), false)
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
	m.set_shader_parameter("sand_cap", ASH)
	m.set_shader_parameter("banding", banding)
	m.set_shader_parameter("grain_scale", grain)
	m.set_shader_parameter("cap_amount", cap)
	return m


func _flat_material(color: Color, rough: float, metal: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.metallic = metal
	return m


## Walls and roofs: the flat colour broken up by a world-space grain and
## stains (triplanar, so merged boxes of any size tile evenly) plus a bump.
func _surface_material(color: Color, rough: float, metal: float, scale: float) -> StandardMaterial3D:
	var m := _flat_material(color, rough, metal)
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_CELLULAR
	noise.frequency = 0.04
	noise.seed = 31
	var grain := NoiseTexture2D.new()
	grain.noise = noise
	grain.width = 256
	grain.height = 256
	grain.seamless = true
	var color_ramp := Gradient.new()
	color_ramp.set_color(0, Color(0.62, 0.60, 0.58))
	color_ramp.set_color(1, Color(1.0, 1.0, 1.0))
	grain.color_ramp = color_ramp
	m.albedo_texture = grain
	var bump := NoiseTexture2D.new()
	bump.noise = noise
	bump.width = 256
	bump.height = 256
	bump.seamless = true
	bump.as_normal_map = true
	bump.bump_strength = 4.0
	m.normal_enabled = true
	m.normal_texture = bump
	m.normal_scale = 0.6
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3(scale, scale, scale)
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


## Kit props (CC0 Quaternius). They live under "Props" so the merged-terrain
## budget stays meaningful; their collision comes from CinderBasinLayout.boxes().
func _build_props() -> void:
	var props := Node3D.new()
	props.name = "Props"
	add_child(props)
	var cache := {}
	for p: Array in CinderBasinLayout.props():
		var id: StringName = p[0]
		if not cache.has(id):
			cache[id] = load(CinderBasinLayout.PROP_PATH[id])
		var scene := cache[id] as PackedScene
		if scene == null:
			continue
		var node := scene.instantiate() as Node3D
		node.position = p[1]
		node.rotation_degrees.y = p[2]
		props.add_child(node)


## Windows, road paint, street lamps and burnt trees (CinderBasinDressing).
func _build_dressing() -> void:
	var boxes := CinderBasinLayout.terrain_boxes()
	var glass := {}
	for w: Array in CinderBasinDressing.windows(boxes):
		_append(glass, 0, w[0], w[1], w[2])
	if glass.has(0):
		var gm := StandardMaterial3D.new()
		gm.albedo_color = Color(0.04, 0.08, 0.11)
		gm.roughness = 0.08
		gm.metallic = 0.6
		gm.emission_enabled = true
		gm.emission = Color(0.25, 0.55, 0.65)
		gm.emission_energy_multiplier = 0.08
		_add_mesh("Windows", glass[0], gm, false)
	var paint := {}
	for m: Array in CinderBasinDressing.road_markings():
		_append(paint, 0, m[0], m[1], m[2])
	if paint.has(0):
		_add_mesh("RoadMarkings", paint[0], _flat_material(Color(0.62, 0.58, 0.45), 0.9, 0.0), false)
	# Lamps: one merged pole mesh and one merged emissive head mesh.
	var poles := {}
	var heads := {}
	for l: Array in CinderBasinDressing.lamps():
		var base: Vector3 = l[0]
		_append(poles, 0, base + Vector3(0, 3.0, 0), Vector3(0.18, 6.0, 0.18), Vector3.ZERO)
		_append(poles, 0, base + Vector3(-0.9, 6.0, 0), Vector3(2.0, 0.14, 0.14), Vector3.ZERO)
		_append(heads, 0, base + Vector3(-1.7, 5.86, 0), Vector3(0.7, 0.14, 0.35), Vector3.ZERO)
	if poles.has(0):
		_add_mesh("LampPoles", poles[0], _fort_material(), true)
		_add_mesh("LampHeads", heads[0], _trim_material(Color(1.0, 0.78, 0.45)), false)
	# Interior lights for the two big enclosed buildings (no shadows: cheap).
	for l: Array in [[Vector3(-141, 7.5, -96), 24.0], [Vector3(-132, 7.5, -96), 24.0], [Vector3(-123, 7.5, -96), 24.0],
			[Vector3(126, 2.8, -96), 14.0], [Vector3(138, 2.8, -96), 14.0]]:
		var lamp := OmniLight3D.new()
		lamp.position = l[0]
		lamp.omni_range = l[1]
		lamp.light_energy = 1.6
		lamp.light_color = Color(1.0, 0.86, 0.66)
		lamp.shadow_enabled = false
		add_child(lamp)
	# Burnt trees: trunk + two crowns, instanced.
	var trees := CinderBasinDressing.trees(boxes)
	if trees.is_empty():
		return
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.12
	trunk.bottom_radius = 0.28
	trunk.height = 1.0
	trunk.radial_segments = 6
	trunk.rings = 1
	var crown := SphereMesh.new()
	crown.radius = 0.5
	crown.height = 0.8
	crown.radial_segments = 7
	crown.rings = 4
	var bark := _flat_material(Color(0.12, 0.10, 0.09), 0.95, 0.0)
	var leaves := _flat_material(Color(0.20, 0.19, 0.13), 0.95, 0.0)
	var mt := _multi("TreeTrunks", trunk, bark, trees.size())
	var mc := _multi("TreeCrowns", crown, leaves, trees.size() * 2)
	for i in trees.size():
		var t: Array = trees[i]
		var h: float = t[1]
		var yaw: float = deg_to_rad(t[2])
		var pos: Vector3 = t[0]
		mt.multimesh.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(0, yaw, 0)).scaled(Vector3(1, h * 0.7, 1)), pos + Vector3(0, h * 0.35, 0)))
		var big := Basis.from_euler(Vector3(0, yaw, 0)).scaled(Vector3(h * 0.9, h * 0.55, h * 0.9))
		mc.multimesh.set_instance_transform(i * 2, Transform3D(big, pos + Vector3(0, h * 0.85, 0)))
		var small := Basis.from_euler(Vector3(0, yaw + 1.0, 0)).scaled(Vector3(h * 0.6, h * 0.4, h * 0.6))
		mc.multimesh.set_instance_transform(i * 2 + 1, Transform3D(small, pos + Vector3(h * 0.25, h * 0.55, h * 0.1)))


func _multi(label: String, mesh: Mesh, mat: Material, count: int) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = count
	var node := MultiMeshInstance3D.new()
	node.name = label
	node.multimesh = mm
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node


## Team-coloured fort lights, drifting dust and a warm dust haze.
func _build_atmosphere() -> void:
	for sx in [-1.0, 1.0]:
		var light := OmniLight3D.new()
		light.name = "FortLightWest" if sx < 0.0 else "FortLightEast"
		light.light_color = TEAM_WEST if sx < 0.0 else TEAM_EAST
		light.light_energy = 2.2
		light.omni_range = 22.0
		light.position = Vector3(sx * CinderBasinLayout.FLAG_X, 4.0, 0.0)
		add_child(light)
	var dust := GPUParticles3D.new()
	dust.name = "Embers"
	dust.amount = 260
	dust.lifetime = 9.0
	dust.preprocess = 9.0
	dust.visibility_aabb = AABB(Vector3(-190, -2, -150), Vector3(380, 24, 300))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(180, 5, 135)
	pm.direction = Vector3(1, 0.05, 0.3)
	pm.spread = 15.0
	pm.initial_velocity_min = 1.5
	pm.initial_velocity_max = 3.5
	pm.gravity = Vector3.ZERO
	dust.process_material = pm
	var quad := QuadMesh.new()
	quad.size = Vector2(0.12, 0.12)
	var dm := StandardMaterial3D.new()
	dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	dm.albedo_color = Color(0.9, 0.55, 0.35, 0.35)
	dm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	quad.material = dm
	dust.draw_pass_1 = quad
	dust.position = Vector3(0, 3.0, 0)
	add_child(dust)
