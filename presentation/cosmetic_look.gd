class_name CosmeticLook
extends RefCounted
## What an equipped cosmetic looks like. Purely visual: nothing here touches
## damage, recoil, speed or any simulation state.

## weapon_camo id -> [base colour, accent colour, metallic, pattern frequency]
const CAMOS := {
	"desert_camo": [Color(0.72, 0.55, 0.32), Color(0.45, 0.28, 0.14), 0.15, 0.09],
	"arctic_signal": [Color(0.80, 0.88, 0.95), Color(0.45, 0.62, 0.78), 0.3, 0.07],
	"emberline": [Color(0.22, 0.20, 0.20), Color(1.0, 0.45, 0.10), 0.25, 0.05],
	"ghost_grid": [Color(0.20, 0.24, 0.28), Color(0.52, 0.60, 0.66), 0.4, 0.2],
	"titan_forge": [Color(0.32, 0.30, 0.30), Color(0.78, 0.50, 0.22), 0.8, 0.06],
	"founder_camo": [Color(0.10, 0.10, 0.12), Color(1.0, 0.78, 0.25), 0.9, 0.04],
}


static func has_camo(id: String) -> bool:
	return CAMOS.has(id)


## A material to lay over a weapon model, or null for no / unknown camo.
static func camo_material(id: String) -> StandardMaterial3D:
	if not CAMOS.has(id):
		return null
	var c: Array = CAMOS[id]
	var m := StandardMaterial3D.new()
	m.albedo_color = c[0]
	m.metallic = c[2]
	m.roughness = 0.45
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_CELLULAR
	noise.frequency = c[3]
	noise.seed = id.hash() % 1000
	var tex := NoiseTexture2D.new()
	tex.noise = noise
	tex.width = 128
	tex.height = 128
	tex.seamless = true
	var ramp := Gradient.new()
	ramp.set_color(0, c[1])
	ramp.set_color(1, c[0])
	tex.color_ramp = ramp
	m.albedo_texture = tex
	m.uv1_triplanar = true
	m.uv1_scale = Vector3.ONE * 2.5
	return m


## Lays `camo` over every mesh below `model` (null/unknown clears it).
static func apply_camo(model: Node, id: String) -> void:
	var mat := camo_material(id)
	for n in model.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.name.begins_with("Flash") or mi.name == "Muzzle":
			continue
		mi.material_overlay = mat
