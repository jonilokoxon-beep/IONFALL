extends Control
## VANTAFRONT ARMORY: featured cosmetics, searchable catalog and local inventory.
## No fake checkout: all purchases stay disabled until trusted commerce exists.

@onready var _items: ItemList = %CatalogList
@onready var _details: RichTextLabel = %ItemDetails
@onready var _buy: Button = %BuyButton
@onready var _equip: Button = %EquipButton
@onready var _status: Label = %StoreStatus
@onready var _category: OptionButton = %CategoryFilter
@onready var _search: LineEdit = %SearchField
@onready var _view: OptionButton = %ViewFilter
@onready var _featured: Label = %FeaturedDrop

var _catalog: Array[Dictionary] = []
var _visible_items: Array[Dictionary] = []
var _inventory_view := false


func _ready() -> void:
	_catalog = CosmeticStore.all_items()
	_buy.disabled = true
	_buy.text = "COMPRAS PRÓXIMAMENTE"
	_equip.disabled = true
	_status.text = "16 OBJETOS  •  COSMÉTICOS  •  VISTA PREVIA LOCAL"
	_featured.text = "DESTACADOS  /  " + _featured_names()
	_category.clear()
	for label in ["TODOS LOS OBJETOS", "SOLDADO / ARMADURA", "CAMUFLAJE DE ARMA", "EMBLEMAS", "TÍTULOS"]:
		_category.add_item(label)
	_category.select(0)
	_view.clear()
	_view.add_item("CATÁLOGO")
	_view.add_item("MI INVENTARIO")
	_view.select(0)
	_category.item_selected.connect(_refresh_catalog)
	_search.text_changed.connect(_refresh_catalog)
	_view.item_selected.connect(_on_view_selected)
	_items.item_selected.connect(_show_item)
	_equip.pressed.connect(_on_equip_pressed)
	_refresh_catalog()


func _featured_names() -> String:
	var names := PackedStringArray()
	for item in _catalog:
		if bool(item.get("featured", false)):
			names.append(str(item.name))
	return "  •  ".join(names)


func _on_view_selected(index: int) -> void:
	_inventory_view = index == 1
	_category.visible = not _inventory_view
	_search.visible = not _inventory_view
	_equip.visible = _inventory_view
	_featured.visible = not _inventory_view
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
		var suffix := "  •  EQUIPADO" if _is_equipped(item) else ("  •  OBTENIDO" if owned.has(str(item.id)) else "")
		var tag := "  ★ DESTACADO" if bool(item.get("featured", false)) else ("  NUEVO" if bool(item.get("new", false)) else "")
		var label := "%s%s" % [item.name, suffix] if _inventory_view else "%s  •  %s %d%s%s" % [item.name, item.currency, item.price_coins, tag, suffix]
		_items.add_item(label)
	if _visible_items.is_empty():
		_details.text = "[font_size=22][b]%s[/b][/font_size]\n%s" % [
			"INVENTARIO VACÍO" if _inventory_view else "NO HAY OBJETOS",
			"Los cosméticos desbloqueados aparecerán aquí." if _inventory_view else "Prueba otra categoría o búsqueda."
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
	var owned := CosmeticInventory.is_owned(Profile.data, str(item.id))
	var slot := str(CosmeticInventory.SLOT_BY_TYPE.get(str(item.type), "unknown")).to_upper()
	var state := "EQUIPADO" if _is_equipped(item) else ("EN TU INVENTARIO" if owned else "NO DESBLOQUEADO")
	var price := "EXCLUSIVO DE FUNDADOR" if item.id == "founder_sentinel" else "%s %d" % [item.currency, item.price_coins]
	var tag := "  •  DESTACADO" if bool(item.get("featured", false)) else ("  •  NUEVO" if bool(item.get("new", false)) else "")
	_details.text = "[font_size=26][b]%s[/b][/font_size]\n[color=#e3a64b]%s%s[/color]  •  %s\n\n%s\n\n[b]PRECIO[/b]  %s\n[b]CATEGORÍA[/b]  %s\n[b]ESTADO[/b]  %s\n\n[color=#e3a64b]SOLO COSMÉTICO[/color]\nNo ofrece ventajas de juego. La tienda está en modo de vista previa; las compras y la moneda aún no están conectadas a un servidor seguro." % [
		item.name, rarity, tag, str(item.type).replace("_", " ").to_upper(),
		item.description, price, slot, state
	]
	_equip.text = "QUITAR EQUIPAMIENTO" if _is_equipped(item) else "EQUIPAR OBJETO"
	_equip.disabled = not _inventory_view or Profile.read_only or not owned
	_buy.disabled = true
	_buy.text = "COMPRAS PRÓXIMAMENTE"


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
		_status.text = "NO SE PUDO ACTUALIZAR EL INVENTARIO"
		return
	var save_error: Error = Profile.save()
	if save_error != OK:
		Profile.data.data["cosmetics"] = previous_inventory
		_status.text = "CAMBIO NO GUARDADO  •  ALMACENAMIENTO NO DISPONIBLE"
	else:
		_status.text = "EQUIPAMIENTO LOCAL ACTUALIZADO"
	_refresh_catalog()


func _on_back_pressed() -> void:
	get_tree().change_scene_to_file("res://core/boot.tscn")
