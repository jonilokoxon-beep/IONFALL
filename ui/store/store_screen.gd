extends Control
## VANTAFRONT ARMORY: featured drops, visual item cards and local inventory.
## Checkout is intentionally disabled until trusted commerce is implemented.

@onready var _grid: GridContainer = %CatalogGrid
@onready var _details: RichTextLabel = %ItemDetails
@onready var _preview_title: Label = %PreviewTitle
@onready var _preview_panel: PanelContainer = %PreviewPanel
@onready var _buy: Button = %BuyButton
@onready var _equip: Button = %EquipButton
@onready var _status: Label = %StoreStatus
@onready var _category: OptionButton = %CategoryFilter
@onready var _search: LineEdit = %SearchField
@onready var _view: OptionButton = %ViewFilter
@onready var _featured: Label = %FeaturedDrop

var _catalog: Array[Dictionary] = []
var _visible_items: Array[Dictionary] = []
var _selected_item_id := ""
var _inventory_view := false


func _ready() -> void:
	_catalog = CosmeticStore.all_items()
	_buy.disabled = true
	_buy.text = "COMPRAS PRÓXIMAMENTE"
	_equip.disabled = true
	_status.text = "%d OBJETOS  •  COSMÉTICOS  •  VISTA PREVIA LOCAL" % _catalog.size()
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
	_equip.pressed.connect(_on_equip_pressed)
	get_viewport().size_changed.connect(_layout_catalog)
	_layout_catalog()
	_refresh_catalog()


func _layout_catalog() -> void:
	_grid.columns = 1 if get_viewport_rect().size.x < 820.0 else 2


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
	for child in _grid.get_children():
		_grid.remove_child(child)
		child.queue_free()
	_visible_items.clear()
	_selected_item_id = ""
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
	if _visible_items.is_empty():
		_details.text = "[font_size=22][b]%s[/b][/font_size]\n%s" % [
			"INVENTARIO VACÍO" if _inventory_view else "NO HAY OBJETOS",
			"Los cosméticos desbloqueados aparecerán aquí." if _inventory_view else "Prueba otra categoría o búsqueda."
		]
		_preview_title.text = "SELECCIONA UN OBJETO"
		_equip.disabled = true
		_buy.disabled = true
		return
	for i in range(_visible_items.size()):
		_grid.add_child(_make_card(_visible_items[i], i))
	_select_item(0)


func _make_card(item: Dictionary, index: int) -> Button:
	var card := Button.new()
	card.toggle_mode = true
	card.custom_minimum_size = Vector2(0, 122)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.focus_mode = Control.FOCUS_ALL
	var accent := _rarity_color(str(item.get("rarity", "uncommon")))
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.075, 0.09, 0.11) if state != "hover" else Color(0.12, 0.14, 0.16)
		style.border_color = accent if state != "disabled" else Color(0.24, 0.25, 0.27)
		style.set_border_width_all(2 if state == "pressed" else 1)
		style.set_corner_radius_all(8)
		style.content_margin_left = 12
		style.content_margin_right = 12
		style.content_margin_top = 9
		style.content_margin_bottom = 9
		card.add_theme_stylebox_override(state, style)
	var content := VBoxContainer.new()
	content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	content.add_theme_constant_override("separation", 4)
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(content)
	var tag := Label.new()
	tag.text = str(item.rarity).to_upper() + ("  •  NUEVO" if bool(item.get("new", false)) else ("  •  DESTACADO" if bool(item.get("featured", false)) else ""))
	tag.add_theme_color_override("font_color", accent)
	tag.add_theme_font_size_override("font_size", 11)
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(tag)
	var name_label := Label.new()
	name_label.text = str(item.name)
	name_label.add_theme_font_size_override("font_size", 17)
	name_label.add_theme_color_override("font_color", Color(0.94, 0.95, 0.97))
	name_label.clip_text = true
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(name_label)
	var type_label := Label.new()
	type_label.text = str(item.type).replace("_", " ").to_upper()
	type_label.add_theme_font_size_override("font_size", 11)
	type_label.add_theme_color_override("font_color", Color(0.62, 0.67, 0.72))
	type_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(type_label)
	var owned := CosmeticInventory.is_owned(Profile.data, str(item.id))
	var price_label := Label.new()
	price_label.text = "EQUIPADO" if _is_equipped(item) else ("OBTENIDO" if owned else ("FUNDADOR" if CosmeticStore.is_founder_item(item) else "%s %d" % [item.currency, item.price_coins]))
	price_label.add_theme_color_override("font_color", Color(0.89, 0.68, 0.34))
	price_label.add_theme_font_size_override("font_size", 12)
	price_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(price_label)
	card.pressed.connect(_select_item.bind(index))
	return card


func _select_item(index: int) -> void:
	if index < 0 or index >= _visible_items.size():
		return
	_selected_item_id = str(_visible_items[index].id)
	for i in range(_grid.get_child_count()):
		var card := _grid.get_child(i) as Button
		if card != null:
			card.set_pressed_no_signal(i == index)
	_show_item(index)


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


func _rarity_color(rarity: String) -> Color:
	match rarity:
		"uncommon":
			return Color(0.47, 0.76, 0.58)
		"rare":
			return Color(0.34, 0.66, 0.91)
		"epic":
			return Color(0.72, 0.48, 0.92)
		"legendary":
			return Color(0.95, 0.66, 0.28)
		"founder":
			return Color(0.91, 0.78, 0.48)
		_:
			return Color(0.68, 0.71, 0.75)


func _show_item(index: int) -> void:
	if index < 0 or index >= _visible_items.size():
		return
	var item: Dictionary = _visible_items[index]
	var rarity := str(item.rarity).to_upper()
	var owned := CosmeticInventory.is_owned(Profile.data, str(item.id))
	var slot := str(CosmeticInventory.SLOT_BY_TYPE.get(str(item.type), "unknown")).to_upper()
	var state := "EQUIPADO" if _is_equipped(item) else ("EN TU INVENTARIO" if owned else "NO DESBLOQUEADO")
	var price := "EXCLUSIVO DE FUNDADOR" if CosmeticStore.is_founder_item(item) else "%s %d" % [item.currency, item.price_coins]
	var tag := "  •  DESTACADO" if bool(item.get("featured", false)) else ("  •  NUEVO" if bool(item.get("new", false)) else "")
	_preview_title.text = str(item.name).to_upper()
	var preview_style := StyleBoxFlat.new()
	preview_style.bg_color = Color(0.075, 0.09, 0.11)
	preview_style.border_color = _rarity_color(str(item.rarity))
	preview_style.set_border_width_all(2)
	preview_style.set_corner_radius_all(10)
	_preview_panel.add_theme_stylebox_override("panel", preview_style)
	_details.text = "[font_size=26][b]%s[/b][/font_size]\n[color=#e3a64b]%s%s[/color]  •  %s\n\n%s\n\n[b]PRECIO[/b]  %s\n[b]CATEGORÍA[/b]  %s\n[b]ESTADO[/b]  %s\n\n[color=#e3a64b]SOLO COSMÉTICO[/color]\nNo ofrece ventajas de juego. La tienda está en vista previa; las compras y la moneda aún no están conectadas a un servidor seguro." % [
		item.name, rarity, tag, str(item.type).replace("_", " ").to_upper(),
		item.description, price, slot, state
	]
	_equip.text = "QUITAR EQUIPAMIENTO" if _is_equipped(item) else "EQUIPAR OBJETO"
	_equip.disabled = not _inventory_view or Profile.read_only or not owned
	_buy.disabled = true
	_buy.text = "COMPRAS PRÓXIMAMENTE"


## Equipping a soldier/armor skin sets the player colour everyone sees
## (PlayerVisual.PALETTE); unequipping returns it to auto.
func _apply_skin_colour(item: Dictionary, equipped: bool) -> void:
	for index: int in Unlocks.COSMETIC_COLORS:
		if Unlocks.COSMETIC_COLORS[index] == str(item.id):
			Settings.set_value("profile", "color", index if equipped else 0)


func _on_equip_pressed() -> void:
	if _selected_item_id.is_empty() or not _inventory_view or Profile.read_only:
		return
	var item := CosmeticStore.item_by_id(_selected_item_id)
	if item.is_empty():
		return
	var previous_inventory: Dictionary = Profile.data.data.get("cosmetics", {}).duplicate(true)
	var ok := false
	if _is_equipped(item):
		var slot := str(CosmeticInventory.SLOT_BY_TYPE.get(str(item.type), ""))
		ok = CosmeticInventory.unequip(Profile.data, slot)
	else:
		ok = CosmeticInventory.equip(Profile.data, _selected_item_id)
	if not ok:
		_status.text = "NO SE PUDO ACTUALIZAR EL INVENTARIO"
		return
	var save_error: Error = Profile.save()
	if save_error != OK:
		Profile.data.data["cosmetics"] = previous_inventory
		_status.text = "CAMBIO NO GUARDADO  •  ALMACENAMIENTO NO DISPONIBLE"
	else:
		_status.text = "EQUIPAMIENTO LOCAL ACTUALIZADO"
		_apply_skin_colour(item, _is_equipped(item))
	_refresh_catalog()


func _on_back_pressed() -> void:
	get_tree().change_scene_to_file("res://core/boot.tscn")
