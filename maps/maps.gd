class_name Maps
extends RefCounted
## Map registry. A map is a gameplay scene (collision + spawn_points(); all
## the dedicated server loads) and a presentation scene (meshes, lights,
## baked lightmap; clients only), PLAN §3.1.

const DEFAULT := "cinder_basin"  ## the Battle Royale map
## Maps offered in the menu, in order.
const PLAYABLE := ["station", "spire", "foundry", "red_canyon", "cinder_basin"]
const LIST := {
	"station": {
		"name": "MAP_STATION",
		"blurb": "MAP_STATION_BLURB",
		"thumb": "res://ui/maps/station.png",
		"gameplay": "res://maps/station/gameplay.tscn",
		"presentation": "res://maps/station/presentation.tscn",
		"exposure": 0.85,  ## MapDetail: tonemap exposure
	},
	"spire": {
		"name": "MAP_SPIRE",
		"blurb": "MAP_SPIRE_BLURB",
		"thumb": "res://ui/maps/spire.png",
		"gameplay": "res://maps/spire/gameplay.tscn",
		"presentation": "res://maps/spire/presentation.tscn",
		"exposure": 1.35,  ## MapDetail: tonemap exposure
	},
	"foundry": {
		"name": "MAP_FOUNDRY",
		"blurb": "MAP_FOUNDRY_BLURB",
		"thumb": "res://ui/maps/foundry.png",
		"gameplay": "res://maps/foundry/gameplay.tscn",
		"presentation": "res://maps/foundry/presentation.tscn",
		"exposure": 1.3,  ## MapDetail: tonemap exposure
	},
	"red_canyon": {
		"name": "MAP_RED_CANYON",
		"blurb": "MAP_RED_CANYON_BLURB",
		"thumb": "res://ui/maps/red_canyon.svg",
		"gameplay": "res://maps/red_canyon/gameplay.tscn",
		"presentation": "res://maps/red_canyon/presentation.tscn",
		"exposure": 1.0,
	},
	"cinder_basin": {
		"name": "MAP_CINDER_BASIN",
		"blurb": "MAP_CINDER_BASIN_BLURB",
		"thumb": "res://ui/maps/cinder_basin.svg",
		"gameplay": "res://maps/cinder_basin/gameplay.tscn",
		"presentation": "res://maps/cinder_basin/presentation.tscn",
		"exposure": 1.0,
		## Minimap: play area (x, z, w, h) and named places (key, x, z).
		"bounds": Rect2(-180, -140, 360, 280),
		"landmarks": [
			["POI_MERIDIAN", 0.0, 0.0], ["POI_DUSTWATER", 0.0, -86.0], ["POI_BASALT", 0.0, -113.0],
			["POI_FORT_VANTA", -140.0, 0.0], ["POI_KESSLER", 145.0, 0.0], ["POI_RUSTPORT", 0.0, 118.0],
			["POI_HANGAR", -132.0, -96.0], ["POI_BUNKER", 132.0, -96.0], ["POI_RIDGE_NE", 80.0, 78.0], ["POI_RIDGE_SW", -80.0, -78.0],
		],
	},
	"test_arena": {
		"name": "MAP_TEST_ARENA",
		"gameplay": "res://maps/test_arena/gameplay.tscn",
		"presentation": "res://maps/test_arena/presentation.tscn",
	},
}


## The play area of a map's minimap (empty: derive it from the zone).
static func bounds(id: String) -> Rect2:
	return LIST.get(id, {}).get("bounds", Rect2())


static func landmarks(id: String) -> Array:
	return LIST.get(id, {}).get("landmarks", [])


static func has(id: String) -> bool:
	return LIST.has(id)


static func gameplay(id: String) -> Node3D:
	return (load(LIST[id].gameplay) as PackedScene).instantiate()


static func presentation(id: String) -> Node3D:
	return (load(LIST[id].presentation) as PackedScene).instantiate()


## `--map ID` from the command line if valid, else `fallback` (if valid),
## else DEFAULT.
static func from_args(fallback: String = DEFAULT) -> String:
	var id := Platform.get_user_arg("--map", fallback)
	return id if has(id) else DEFAULT
