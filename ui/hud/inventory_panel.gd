class_name InventoryPanel
extends PanelContainer
## Live inventory of the local player (I key, or the BAG button on touch):
## weapon slots with magazine and reserve ammo, grenades, shield and health.
## It only shows real simulation state. Tapping a weapon slot equips it.
## Supplies (Shield Cells, Medkits) are used the moment they are picked up, so
## the sim has nothing to hold or drop and the panel does not pretend to.

signal slot_chosen(slot: int)

var _rows: VBoxContainer
var _grenades: Label
var _shield: Label
var _health: Label
var _last := ""


func _init() -> void:
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	add_theme_stylebox_override("panel", UiStyle.panel(Color(UiStyle.BG, 0.92), UiStyle.ACCENT, 24))
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(460, 0)
	box.add_theme_constant_override("separation", 10)
	add_child(box)
	box.add_child(UiStyle.label(tr("INV_TITLE"), &"HeaderLabel", HORIZONTAL_ALIGNMENT_CENTER))
	_rows = VBoxContainer.new()
	_rows.add_theme_constant_override("separation", 8)
	box.add_child(_rows)
	_grenades = UiStyle.label("", &"")
	box.add_child(_grenades)
	_shield = UiStyle.label("", &"")
	_shield.add_theme_color_override("font_color", UiStyle.SHIELD)
	box.add_child(_shield)
	_health = UiStyle.label("", &"")
	box.add_child(_health)
	box.add_child(UiStyle.label(tr("INV_HINT"), &"DimLabel", HORIZONTAL_ALIGNMENT_CENTER))


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_I:
		toggle()
		get_viewport().set_input_as_handled()


func toggle() -> void:
	visible = not visible


## Refreshes from the local player's state; cheap, rebuilds only on change.
func update_state(s: PlayerSimState) -> void:
	if not visible:
		return
	var key := "%s|%s|%d|%d|%d" % [s.weapons, s.mag, s.weapon_slot, s.grenades, roundi(s.shield + s.health)]
	for i in s.reserve.size():
		key += "|%d" % s.reserve[i]
	if key == _last:
		return
	_last = key
	for c in _rows.get_children():
		c.queue_free()
	for i in s.weapons.size():
		var w := s.weapon(i)
		var b := Button.new()
		b.toggle_mode = true
		b.button_pressed = i == s.weapon_slot
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(0, 52)
		b.focus_mode = Control.FOCUS_NONE
		b.text = "%d  %s      %d / %d" % [i + 1, tr(w.display_name), s.mag[i], s.reserve[i]]
		b.pressed.connect(func() -> void: slot_chosen.emit(i))
		_rows.add_child(b)
	_grenades.text = tr("INV_GRENADES") % s.grenades
	_shield.text = tr("INV_SHIELD") % [roundi(s.shield), 100]
	_health.text = tr("INV_HEALTH") % [roundi(s.health), 100]
