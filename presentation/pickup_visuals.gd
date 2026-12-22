class_name PickupVisuals
extends Node3D
## Pickups on the floor (PLAN §2.3): each weapon item turns and bobs over a
## glowing ring (orange for power weapons, cyan otherwise, green for
## grenades); an empty spot shows its respawn countdown. Presentation only:
## fed from SimWorld.items (host) or snapshot item dictionaries (client).

const POWER_COLOR := Color(1.0, 0.6, 0.25)
const WEAPON_COLOR := Color(0.35, 0.9, 1.0)
const GRENADE_COLOR := Color(0.45, 1.0, 0.55)
const SHIELD_COLOR := Color(0.35, 0.6, 1.0)
const MEDKIT_COLOR := Color(1.0, 0.35, 0.4)
## Rarity glow of battle-royale weapons (LootTable.Rarity): grey, green, blue, gold.
const RARITY_COLORS := [Color(0.75, 0.78, 0.82), Color(0.45, 0.95, 0.5), Color(0.4, 0.65, 1.0), Color(1.0, 0.8, 0.25)]

var spots: Array = []  ## the map's pickup spots (SimWorld.pickup_spots)
var _items: Dictionary = {}  ## item id -> Node3D
var _labels: Array[Label3D] = []
var _time: float = 0.0
## Battle royale: weapon rings glow by rarity.
var _br_rarity := false


func _process(delta: float) -> void:
	_time += delta
	for node: Node3D in _items.values():
		var model: Node3D = node.get_child(0)
		model.rotation.y = _time * 1.6
		model.position.y = 0.75 + sin(_time * 2.4 + node.get_index()) * 0.08


## `items`: SimWorld.Item objects or {id, weapon, position} dictionaries;
## `spot_ticks`: ticks until each spot respawns (0 = present).
func sync(items: Array, spot_ticks: PackedInt32Array) -> void:
	var alive := {}
	for it in items:
		var id: int = it.id if it is Dictionary else (it as SimWorld.Item).id
		var weapon: int = it.weapon if it is Dictionary else (it as SimWorld.Item).weapon
		var pos: Vector3 = it.position if it is Dictionary else (it as SimWorld.Item).position
		alive[id] = true
		if not _items.has(id):
			_items[id] = _make(weapon)
		(_items[id] as Node3D).position = pos
	for id in _items.keys():
		if not alive.has(id):
			(_items[id] as Node3D).queue_free()
			_items.erase(id)
	while _labels.size() < spots.size():
		var label := Label3D.new()
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.font_size = 56
		label.outline_size = 10
		label.modulate = Color(1, 1, 1, 0.85)
		label.no_depth_test = false
		add_child(label)
		_labels.append(label)
	for i in spots.size():
		var ticks: int = spot_ticks[i] if i < spot_ticks.size() else 0
		var label := _labels[i]
		label.visible = ticks > 0 and spots[i].weapon != &"grenade"
		if label.visible:
			var secs := ceili(ticks / float(Sim.TICK_RATE))
			label.text = "%d:%02d" % [floori(secs / 60.0), secs % 60]
			label.position = (spots[i].position as Vector3) + Vector3(0, 1.1, 0)


## The middle of `node`'s meshes in its parent's space.
## The glow colour of a pickup of weapon `id` (&"grenade" for grenades).
static func color_of(id: StringName) -> Color:
	if id == &"shield_cell":
		return SHIELD_COLOR
	if id == &"medkit":
		return MEDKIT_COLOR
	var data := Weapons.by_id(id) if id != &"grenade" else null
	return GRENADE_COLOR if data == null else (POWER_COLOR if data.is_power_weapon else WEAPON_COLOR)


static func _center(node: Node3D) -> Vector3:
	var box := AABB()
	var first := true
	for mi: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		var xf := node.transform
		var n: Node = mi
		var chain := Transform3D.IDENTITY
		while n != node:
			chain = (n as Node3D).transform * chain
			n = n.get_parent()
		var b := (xf * chain) * mi.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box.get_center() - node.position


func set_rarity_glow(on: bool) -> void:
	_br_rarity = on


## A small emissive prop for the supplies: a shield cell (blue capsule) or a
## medkit (red box with a white cross bar).
func _supply_model(code: int) -> Node3D:
	var node := Node3D.new()
	var mi := MeshInstance3D.new()
	var mat := StandardMaterial3D.new()
	mat.emission_enabled = true
	if code == LootTable.ITEM_SHIELD:
		var cap := CapsuleMesh.new()
		cap.radius = 0.16
		cap.height = 0.5
		mi.mesh = cap
		mat.albedo_color = SHIELD_COLOR
		mat.emission = SHIELD_COLOR
	else:
		var box := BoxMesh.new()
		box.size = Vector3(0.5, 0.34, 0.34)
		mi.mesh = box
		mat.albedo_color = MEDKIT_COLOR
		mat.emission = MEDKIT_COLOR
		var bar := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.12, 0.36, 0.36)
		bar.mesh = bm
		var wm := StandardMaterial3D.new()
		wm.albedo_color = Color.WHITE
		bar.material_override = wm
		node.add_child(bar)
	mat.emission_energy_multiplier = 1.6
	mi.material_override = mat
	node.add_child(mi)
	return node


func _make(weapon: int) -> Node3D:
	var root := Node3D.new()
	add_child(root)
	var data := Weapons.at(weapon)
	var model: Node3D
	if weapon == LootTable.ITEM_SHIELD or weapon == LootTable.ITEM_MEDKIT:
		model = _supply_model(weapon)
	elif data == null:
		model = WeaponModels.grenade(0.32)
	else:
		model = WeaponModels.instantiate(data.id)
		model.scale = Vector3.ONE * 1.6
	# Spin about the model's middle: a pivot with the model centred under it.
	var pivot := Node3D.new()
	root.add_child(pivot)
	pivot.add_child(model)
	model.position = -_center(model)
	var color := GRENADE_COLOR if data == null else (POWER_COLOR if data.is_power_weapon else WEAPON_COLOR)
	if weapon == LootTable.ITEM_SHIELD:
		color = SHIELD_COLOR
	elif weapon == LootTable.ITEM_MEDKIT:
		color = MEDKIT_COLOR
	elif _br_rarity and weapon >= 0:
		color = RARITY_COLORS[LootTable.rarity_of_item(weapon)]
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.42
	torus.outer_radius = 0.5
	torus.rings = 24
	torus.ring_segments = 6
	ring.mesh = torus
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 2.5
	ring.material_override = mat
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.scale = Vector3(1, 0.3, 1)
	ring.position.y = 0.04
	root.add_child(ring)
	# A small light where effect lights are on; phones rely on the emissive
	# ring and glow.
	if Settings.video("lights") == true:
		var light := OmniLight3D.new()
		light.light_color = color
		light.light_energy = 0.8
		light.omni_range = 2.2
		light.position.y = 0.6
		root.add_child(light)
	RenderLayers.mark_dynamic(root)
	return root
