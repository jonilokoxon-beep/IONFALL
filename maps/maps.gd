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
	},
	"test_arena": {
		"name": "MAP_TEST_ARENA",
		"gameplay": "res://maps/test_arena/gameplay.tscn",
		"presentation": "res://maps/test_arena/presentation.tscn",
	},
}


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
