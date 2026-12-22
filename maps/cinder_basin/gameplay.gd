extends Node3D
## Server-safe collision and gameplay points for CINDER BASIN.

func _ready() -> void:
	var body := StaticBody3D.new()
	body.name = "World"
	body.collision_layer = Sim.LAYER_WORLD
	body.collision_mask = 0
	add_child(body)
	for b in CinderBasinLayout.boxes():
		var shape := BoxShape3D.new()
		shape.size = b[2]
		var cs := CollisionShape3D.new()
		cs.shape = shape
		cs.transform = Transform3D(Basis.from_euler(b[3] * (PI / 180.0)), b[1])
		body.add_child(cs)

func spawn_points() -> Array[Transform3D]:
	return CinderBasinLayout.spawn_points()

func pickup_spots() -> Array:
	return CinderBasinLayout.pickup_spots()

func flag_bases() -> Array:
	return CinderBasinLayout.flag_bases()

func jump_pads() -> Array:
	return CinderBasinLayout.jump_pads()
