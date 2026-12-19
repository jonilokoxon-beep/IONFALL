extends Control
## VANTAFRONT cosmetics storefront. Browsing and previews only.
## Purchases remain disabled until a trusted backend and payment provider exist.

@onready var _items: ItemList = %CatalogList
@onready var _details: RichTextLabel = %ItemDetails
@onready var _buy: Button = %BuyButton
@onready var _status: Label = %StoreStatus
@onready var _category: OptionButton = %CategoryFilter
@onready var _search: LineEdit = %SearchField

var _catalog: Array[Dictionary] = []
var _visible_items: Array[Dictionary] = []


func _ready() -> void:
	_catalog = CosmeticStore.all_items()
	_buy.disabled = true
	_buy.text = "PURCHASES OFFLINE"
	_status.text = "VANTAFRONT STORE  •  COSMETIC ITEMS ONLY  •  OFFLINE PREVIEW"
	_category.clear()
	_category.add_item("ALL ITEMS")
	_category.add_item("SOLDIER / ARMOR")
	_category.add_item("WEAPON CAMO")
	_category.add_item("EMBLEMS")
	_category.add_item("PLAYER TITLES")
	_category.item_selected.connect(_refresh_catalog)
	_search.text_changed.connect(_refresh_catalog)
	_items.item_selected.connect(_show_item)
	_refresh_catalog()


func _refresh_catalog(_unused: Variant = null) -> void:
	_items.clear()
	_visible_items.clear()
	var category := _category.get_selected_id()
	var query := _search.text.strip_edges().to_lower()
	for item in _catalog:
		if not _matches_category(item, category):
			continue
		var searchable := ("%s %s %s %s" % [item.name, item.type, item.rarity, item.description]).to_lower()
		if not query.is_empty() and not searchable.contains(query):
			continue
		_visible_items.append(item)
		var label := "%s   •   %s %d" % [item.name, item.currency, item.price_coins]
		_items.add_item(label)
	if _visible_items.is_empty():
		_details.text = "[b]NO ITEMS FOUND[/b]\nTry another category or search."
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


func _show_item(index: int) -> void:
	if index < 0 or index >= _visible_items.size():
		return
	var item: Dictionary = _visible_items[index]
	var rarity := str(item.rarity).to_upper()
	var price := "FOUNDER EXCLUSIVE" if item.id == "founder_sentinel" else "%s %d" % [item.currency, item.price_coins]
	_details.text = "[font_size=22][b]%s[/b][/font_size]\n[color=#aab4c2]%s  •  %s[/color]\n\n%s\n\n[b]PRICE[/b]  %s\n[b]TYPE[/b]  %s\n\n[color=#e3b45b]COSMETIC ONLY[/color]\nNo gameplay advantage. Purchases are not available in this offline preview." % [
		item.name, rarity, str(item.type).replace("_", " ").to_upper(),
		item.description, price, str(item.type).replace("_", " ")
	]
	_buy.disabled = true


func _on_back_pressed() -> void:
	get_tree().change_scene_to_file("res://core/boot.tscn")
