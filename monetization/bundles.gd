class_name Bundles
extends RefCounted
## Cosmetic bundles, including the Founder Pack proposal for launch.
##
## Proposal only: `purchasable` is false and there is no price. Setting a price
## and selling a bundle needs a trusted backend and payment provider
## (docs/monetization-backend.md), and `limited` bundles must be closed by the
## server, not by the client clock. Contents are catalog cosmetics only.

const BUNDLES := [
	{
		"id": "founder_pack",
		"name": "Founder Pack",
		"description": "Launch edition: exclusive armor, emblem, title and camo for early supporters. Cosmetic only.",
		"items": ["founder_sentinel", "founder_emblem", "founder_title", "founder_camo"],
		"limited": true,
		"purchasable": false,
		"price_proposal": "pending",
	},
	{
		"id": "canyon_collection",
		"name": "Red Canyon Collection",
		"description": "Desert-themed camo, operator and insignia.",
		"items": ["desert_camo", "sandstorm_operator", "redline_insignia"],
		"limited": false,
		"purchasable": false,
		"price_proposal": "pending",
	},
]


static func all_bundles() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for b: Dictionary in BUNDLES:
		out.append(b.duplicate(true))
	return out


static func bundle_by_id(bundle_id: String) -> Dictionary:
	for b: Dictionary in BUNDLES:
		if str(b.id) == bundle_id:
			return b.duplicate(true)
	return {}


## Problems that would make a bundle unsafe to ship (empty = ok).
static func validate(bundle: Dictionary) -> PackedStringArray:
	var errors := PackedStringArray()
	if (bundle.get("items", []) as Array).is_empty():
		errors.append("bundle has no items")
	for item_id in bundle.get("items", []):
		if not CosmeticStore.is_cosmetic(str(item_id)):
			errors.append("'%s' is not a catalog cosmetic" % item_id)
	if bool(bundle.get("purchasable", false)) and not CosmeticStore.PAYMENT_ENABLED:
		errors.append("bundle marked purchasable while payments are disabled")
	return errors
