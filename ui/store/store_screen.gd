extends Control
## VANTAFRONT cosmetics storefront and local inventory.
## Purchases remain disabled until a trusted backend and payment provider exist.

@onready var _items: ItemList = %CatalogList
@onready var _details: RichTextLabel = %ItemDetails
@onready var _buy: Button = %BuyButton
@onready var _equip: Button = %EquipButton
@onready var _status: Label = %StoreStatus
@onready var _category: OptionButton = %CategoryFilter
@onready var _search: LineEdit = %SearchField
@onready var _view: OptionButton = %ViewFilter

var _catalog: Array[Dictionary] = []
var _visible_items: Array[Dictionary] = []
var _inventory_view := false


func _ready() -> void:
	_catalog = CosmeticStore.all_items()
	_buy.disabled = true
	_buy.text = "PURCHASES OFFLINE"
	_equip.disabled = true
	_status.text = "VANTAFRONT STORE  •  COSMETIC ITEMS ONLY  •  LOCAL OFFLINE INVENTORY"
	_category.clear()
	_category.add_item("ALL ITEMS")
	_category.add_item("SOLDIER / ARMOR")
	_category.add_item("WEAPON CAMO")
	_category.add_item("EMBLEMS")
	_category.add_item("PLAYER TITLES")
	_category.select(0)
	_view.clear()
	_view.add_item("CATALOG")
	_view.add_item("MY INVENTORY")
	_view.select(0)
	_category.item_selected.connect(_refresh_catalog)
	_search.text_changed.connect(_refresh_catalog)
	_view.item_selected.connect(_on_view_selected)
	_items.item_selected.connect(_show_item)
	_equip.pressed.connect(_on_equip_pressed)
	_refresh_catalog()


func _on_view_selected(index: int) -> void:
	_inventory_view = index == 1
	_category.visible = not _inventory_view
	_search.visible = not _inventory_view
	_equip.visible = _inventory_view
	_refresh_catalog()


func _refresh_catalog(_unused: Variant = null) -> void:
	_items.clear()
	_visible_items.clear()
	var query := _search.text.strip_edges().to_lower()
	var owned := CosmeticInventory.owned_ids(Profile.data)
	for item in _catalog:
		if _inventory_view and not owned.has(str(item.id)):
			continue
		if not _inventory_view and not _matches_category(item, _category.get_selected_id()):
			continue
		var searchable := ("%s %s %s %s" % [item.name, item.type, item.rarity, item.description]).to_lower()
		if not _inventory_view and not query.is_empty() and not searchable.contains(query):
			continue
		_visible_items.append(item)
		var suffix := "  •  EQUIPPED" if _is_equipped(item) else ("  •  OWNED" if owned.has(str(item.id)) else "")
		var label := "%s%s" % [item.name, suffix] if _inventory_view else "%s   •   %s %d%s" % [item.name, item.currency, item.price_coins, suffix]
		_items.add_item(label)
	if _visible_items.is_empty():
		_details.text = "[b]%s[/b]\n%s" % [
			"INVENTORY EMPTY" if _inventory_view else "NO ITEMS FOUND",
			"Cosmetics earned locally will appear here." if _inventory_view else "Try another category or search."
		]
		_equip.disabled = true
		_buy.disabled = true
	elif _items.item_count > 0:
		_items.select(0)
		_show_item(0)


func _matches_category(item: Dictionary, category: int) -> bool:
	match category:
		1:
			return item.type in ["soldier_skin", "armor_skin"]
		2:
			return item.type == "weapon_camo"
		3:
			return item.type == "emblem"
		4:
			return item.type == "player_title"
		_:
			return true


func _is_equipped(item: Dictionary) -> bool:
	var slot := str(CosmeticInventory.SLOT_BY_TYPE.get(str(item.get("type", "")), ""))
	return not slot.is_empty() and CosmeticInventory.equipped_id(Profile.data, slot) == str(item.id)


func _show_item(index: int) -> void:
	if index < 0 or index >= _visible_items.size():
		return
	var item: Dictionary = _visible_items[index]
	var rarity := str(item.rarity).to_upper()
	if _inventory_view:
		var state := "CURRENTLY EQUIPPED" if _is_equipped(item) else "OWNED • NOT EQUIPPED"
		_details.text = "[font_size=22][b]%s[/b][/font_size]\n[color=#aab4c2]%s  •  %s[/color]\n\n%s\n\n[b]STATUS[/b]  %s\n[b]SLOT[/b]  %s\n\n[color=#e3b45b]LOCAL OFFLINE INVENTORY[/color]\nOwnership is stored on this device and is not verified for online play." % [
			item.name, rarity, str(item.type).replace("_", " ").to_upper(),
			item.description, state, str(CosmeticInventory.SLOT_BY_TYPE.get(str(item.type), "unknown")).to_upper()
		]
		_equip.text = "UNEQUIP ITEM" if _is_equipped(item) else "EQUIP ITEM"
		_equip.disabled = Profile.read_only
	else:
		var price := "FOUNDER EXCLUSIVE" if item.id == "founder_sentinel" else "%s %d" % [item.currency, item.price_coins]
		var owned_item := CosmeticInventory.is_owned(Profile.data, str(item.id))
		_details.text = "[font_size=22][b]%s[/b][/font_size]\n[color=#aab4c2]%s  •  %s[/color]\n\n%s\n\n[b]PRICE[/b]  %s\n[b]TYPE[/b]  %s\n[b]OWNERSHIP[/b]  %s\n\n[color=#e3b45b]COSMETIC ONLY[/color]\nNo gameplay advantage. Purchases are not available in this offline preview." % [
			item.name, rarity, str(item.type).replace("_", " ").to_upper(),
			item.description, price, str(item.type).replace("_", " "),
			"OWNED LOCALLY" if owned_item else "NOT OWNED"
		]
		_equip.disabled = true
	_buy.disabled = true


func _on_equip_pressed() -> void:
	var selected := _items.get_selected_items()
	if selected.is_empty() or not _inventory_view or Profile.read_only:
		return
	var item: Dictionary = _visible_items[selected[0]]
	var previous_inventory: Dictionary = Profile.data.data.get("cosmetics", {}).duplicate(true)
	var ok := false
	if _is_equipped(item):
		var slot := str(CosmeticInventory.SLOT_BY_TYPE.get(str(item.type), ""))
		ok = CosmeticInventory.unequip(Profile.data, slot)
	else:
		ok = CosmeticInventory.equip(Profile.data, str(item.id))
	if not ok:
		_status.text = "INVENTORY UPDATE FAILED"
		return
	var save_error: Error = Profile.save()
	if save_error != OK:
		Profile.data.data["cosmetics"] = previous_inventory
		_status.text = "CHANGE NOT SAVED  •  PROFILE IS READ-ONLY OR STORAGE IS UNAVAILABLE"
	else:
		_status.text = "LOCAL LOADOUT UPDATED  •  VISUAL MATCH INTEGRATION IS A SEPARATE NEXT STEP"
	_refresh_catalog()


func _on_back_pressed() -> void:
	get_tree().change_scene_to_file("res://core/boot.tscn")
