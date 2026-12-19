extends Node3D
## Server-safe collision and gameplay points for RED CANYON.

func _ready() -> void:
	var body := StaticBody3D.new()
	body.name = "World"
	body.collision_layer = Sim.LAYER_WORLD
	body.collision_mask = 0
	add_child(body)
	for b in RedCanyonLayout.boxes():
		var shape := BoxShape3D.new()
		shape.size = b[2]
		var cs := CollisionShape3D.new()
		cs.shape = shape
		cs.transform = Transform3D(Basis.from_euler(b[3] * (PI / 180.0)), b[1])
		body.add_child(cs)
	for rock in RedCanyonLayout.rocks():
		var shape := SphereShape3D.new()
		shape.radius = 1.0
		var cs := CollisionShape3D.new()
		cs.shape = shape
		cs.position = rock[0]
		cs.scale = rock[1]
		body.add_child(cs)

func spawn_points() -> Array[Transform3D]:
	return RedCanyonLayout.spawn_points()

func pickup_spots() -> Array:
	return RedCanyonLayout.pickup_spots()

func flag_bases() -> Array:
	return RedCanyonLayout.flag_bases()

func jump_pads() -> Array:
	return RedCanyonLayout.jump_pads()
