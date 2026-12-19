class_name CosmeticStore
extends RefCounted
## Cosmetic catalog metadata only. Purchases remain disabled until a trusted
## backend, server-side inventory and payment provider are integrated.

const PAYMENT_ENABLED := false
const CATALOG := [
	{"id":"founder_sentinel","name":"Founder Sentinel","type":"soldier_skin","rarity":"founder","price_coins":0,"currency":"VFC","cosmetic_only":true,"featured":true,"description":"Founder armor finish with a distinct field identity."},
	{"id":"desert_camo","name":"Red Canyon Camo","type":"weapon_camo","rarity":"rare","price_coins":800,"currency":"VFC","cosmetic_only":true,"new":true,"description":"Dust-worn finish inspired by the canyon front."},
	{"id":"iron_emblem","name":"Iron Vanguard","type":"emblem","rarity":"uncommon","price_coins":250,"currency":"VFC","cosmetic_only":true,"description":"A clean insignia for the player card."},
	{"id":"frontier_title","name":"Frontier Pioneer","type":"player_title","rarity":"uncommon","price_coins":300,"currency":"VFC","cosmetic_only":true,"description":"A title displayed beside the callsign."},
	{"id":"crimson_armor","name":"Crimson Armor","type":"armor_skin","rarity":"epic","price_coins":1200,"currency":"VFC","cosmetic_only":true,"featured":true,"description":"High-contrast crimson armor appearance."},
	{"id":"sandstorm_operator","name":"Sandstorm Operator","type":"soldier_skin","rarity":"epic","price_coins":1500,"currency":"VFC","cosmetic_only":true,"new":true,"description":"Desert-ready operator colorway."},
	{"id":"obsidian_plate","name":"Obsidian Plate","type":"armor_skin","rarity":"legendary","price_coins":2200,"currency":"VFC","cosmetic_only":true,"description":"Dark plated armor with a premium finish."},
	{"id":"arctic_signal","name":"Arctic Signal","type":"weapon_camo","rarity":"rare","price_coins":900,"currency":"VFC","cosmetic_only":true,"description":"Cold-toned weapon surface treatment."},
	{"id":"emberline","name":"Emberline","type":"weapon_camo","rarity":"epic","price_coins":1350,"currency":"VFC","cosmetic_only":true,"featured":true,"description":"Graphite finish with ember-orange accents."},
	{"id":"ghost_grid","name":"Ghost Grid","type":"weapon_camo","rarity":"uncommon","price_coins":500,"currency":"VFC","cosmetic_only":true,"description":"Subtle digital pattern for primary weapons."},
	{"id":"blacksite_mark","name":"Blacksite Mark","type":"emblem","rarity":"rare","price_coins":650,"currency":"VFC","cosmetic_only":true,"description":"A restricted-unit style player emblem."},
	{"id":"sunbreaker","name":"Sunbreaker","type":"armor_skin","rarity":"legendary","price_coins":2400,"currency":"VFC","cosmetic_only":true,"description":"Bright desert-metal armor finish."},
	{"id":"nightwatch","name":"Nightwatch","type":"soldier_skin","rarity":"rare","price_coins":1100,"currency":"VFC","cosmetic_only":true,"description":"Muted tactical appearance for the field."},
	{"id":"stormborn","name":"Stormborn","type":"player_title","rarity":"epic","price_coins":850,"currency":"VFC","cosmetic_only":true,"description":"A bold title for the player profile."},
	{"id":"redline_insignia","name":"Redline Insignia","type":"emblem","rarity":"epic","price_coins":950,"currency":"VFC","cosmetic_only":true,"new":true,"description":"A sharp insignia with a redline motif."},
	{"id":"titan_forge","name":"Titan Forge","type":"weapon_camo","rarity":"legendary","price_coins":2100,"currency":"VFC","cosmetic_only":true,"description":"Industrial forged-metal weapon finish."},
	{"id":"founder_emblem","name":"Founder Crest","type":"emblem","rarity":"founder","price_coins":0,"currency":"VFC","cosmetic_only":true,"description":"A launch-edition crest for early supporters."},
	{"id":"founder_title","name":"Day One Founder","type":"player_title","rarity":"founder","price_coins":0,"currency":"VFC","cosmetic_only":true,"description":"A launch-edition title shown beside the callsign."},
	{"id":"founder_camo","name":"Founder Gold Line","type":"weapon_camo","rarity":"founder","price_coins":0,"currency":"VFC","cosmetic_only":true,"description":"A launch-edition weapon finish with gold trim."},
	{"id":"ember_tint","name":"Ember Tracer Tint","type":"visual_effect","rarity":"rare","price_coins":700,"currency":"VFC","cosmetic_only":true,"description":"Warm colour for your own muzzle flash. Visual only; it never changes what other players see or hit."}
]

## The only fields a catalog entry may have. Anything else (damage, speed,
## armor value...) would be a gameplay stat, so tests reject it.
const ALLOWED_FIELDS := ["id", "name", "type", "rarity", "price_coins", "currency", "cosmetic_only", "featured", "new", "description"]
const TYPES := ["soldier_skin", "armor_skin", "weapon_camo", "emblem", "player_title", "visual_effect"]


static func is_founder_item(item: Dictionary) -> bool:
	return str(item.get("rarity", "")) == "founder"


static func all_items() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for item in CATALOG:
		out.append(item.duplicate(true))
	return out

static func item_by_id(item_id: String) -> Dictionary:
	for item in CATALOG:
		if str(item.id) == item_id:
			return item.duplicate(true)
	return {}

static func is_cosmetic(item_id: String) -> bool:
	var item := item_by_id(item_id)
	return not item.is_empty() and bool(item.get("cosmetic_only", false))

static func item_count() -> int:
	return CATALOG.size()

static func purchase_status() -> String:
	return "REAL_MONEY_PURCHASES_DISABLED_BACKEND_REQUIRED"
