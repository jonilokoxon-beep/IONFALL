class_name CosmeticInventory
extends RefCounted
## Local/offline cosmetic inventory. This is convenience persistence only:
## client-side ownership is not secure and must never authorize online purchases.

const SLOT_BY_TYPE := {
	"soldier_skin": "soldier",
	"armor_skin": "armor",
	"weapon_camo": "weapon",
	"emblem": "emblem",
	"player_title": "title",
	"visual_effect": "effect",
}


static func owned_ids(profile: ProfileData) -> PackedStringArray:
	var result := PackedStringArray()
	var inventory: Dictionary = profile.data.get("cosmetics", {})
	for item_id in Array(inventory.get("owned", [])):
		result.append(str(item_id))
	return result


static func is_owned(profile: ProfileData, item_id: String) -> bool:
	return owned_ids(profile).has(item_id)


## Used only by local progression/reward code. Never call this after a client-
## reported payment; paid ownership must come from a trusted backend.
static func unlock_local(profile: ProfileData, item_id: String) -> bool:
	if not CosmeticStore.is_cosmetic(item_id) or is_owned(profile, item_id):
		return false
	var inventory: Dictionary = profile.data.get("cosmetics", {"owned": [], "equipped": {}})
	var owned: Array = inventory.get("owned", [])
	owned.append(item_id)
	inventory["owned"] = owned
	inventory["equipped"] = inventory.get("equipped", {})
	profile.data["cosmetics"] = inventory
	return true


static func equipped_id(profile: ProfileData, slot: String) -> String:
	var inventory: Dictionary = profile.data.get("cosmetics", {})
	var equipped: Dictionary = inventory.get("equipped", {})
	return str(equipped.get(slot, ""))


static func equip(profile: ProfileData, item_id: String) -> bool:
	if not is_owned(profile, item_id):
		return false
	var item := CosmeticStore.item_by_id(item_id)
	var slot := str(SLOT_BY_TYPE.get(str(item.get("type", "")), ""))
	if slot.is_empty():
		return false
	var inventory: Dictionary = profile.data.get("cosmetics", {})
	var equipped: Dictionary = inventory.get("equipped", {})
	equipped[slot] = item_id
	inventory["equipped"] = equipped
	inventory["owned"] = inventory.get("owned", [])
	profile.data["cosmetics"] = inventory
	return true


static func unequip(profile: ProfileData, slot: String) -> bool:
	if not SLOT_BY_TYPE.values().has(slot):
		return false
	var inventory: Dictionary = profile.data.get("cosmetics", {})
	var equipped: Dictionary = inventory.get("equipped", {})
	if not equipped.has(slot):
		return false
	equipped.erase(slot)
	inventory["equipped"] = equipped
	profile.data["cosmetics"] = inventory
	return true


## Cleans cosmetics data read from a save file: drops unknown ids and
## duplicates, and equipped entries that are not owned or sit in the wrong
## slot. A local save is editable by the player, so this keeps the profile
## consistent; it does NOT make local ownership secure (paid ownership must
## come from the server).
static func sanitize_data(cosmetics: Dictionary) -> Dictionary:
	var owned: Array = []
	for item_id in Array(cosmetics.get("owned", [])):
		var id := str(item_id)
		if CosmeticStore.is_cosmetic(id) and not owned.has(id):
			owned.append(id)
	var equipped := {}
	var saved: Dictionary = cosmetics.get("equipped", {})
	for slot in saved:
		var id := str(saved[slot])
		var item := CosmeticStore.item_by_id(id)
		if owned.has(id) and str(SLOT_BY_TYPE.get(str(item.get("type", "")), "")) == str(slot):
			equipped[str(slot)] = id
	return {"owned": owned, "equipped": equipped}
