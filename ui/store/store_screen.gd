extends Control
## VANTAFRONT cosmetics storefront UI shell. Catalog browsing only; real
## purchases are intentionally disabled until server-side payment validation.

@onready var _items: ItemList = %CatalogList
@onready var _details: RichTextLabel = %ItemDetails
@onready var _buy: Button = %BuyButton
@onready var _status: Label = %StoreStatus

func _ready() -> void:
	_buy.disabled = true
	_buy.text = "PURCHASES OFFLINE"
	_status.text = "Store preview • No real-money purchases enabled"
	_items.clear()
	for item in CosmeticStore.all_items():
		_items.add_item("%s  •  %s %d" % [item.name, item.currency, item.price_coins])
	_items.item_selected.connect(_show_item)
	if _items.item_count > 0:
		_items.select(0)
		_show_item(0)

func _show_item(index: int) -> void:
	var catalog := CosmeticStore.all_items()
	if index < 0 or index >= catalog.size():
		return
	var item: Dictionary = catalog[index]
	_details.text = "[b]%s[/b]\nType: %s\nRarity: %s\nPrice display: %s %d\n\n%s\n\nCosmetic only. Purchase is unavailable until a secure backend is connected." % [
		item.name, item.type, item.rarity, item.currency, item.price_coins, item.description
	]
	_buy.disabled = true

func _on_back_pressed() -> void:
	get_tree().change_scene_to_file("res://core/boot.tscn")
