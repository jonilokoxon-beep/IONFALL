class_name BrResultsScreen
extends Control
## Full-screen end of a battle royale: VICTORY or ELIMINATED, final placement,
## the local player's real match statistics, XP earned and what happens next.
## Pure presentation: every number comes from the RESULTS message.

signal play_again  ## dismiss and wait for the next match (the server restarts it)
signal main_menu

var _title: Label
var _place: Label
var _stats: GridContainer
var _xp_label: Label
var _xp_bar: ProgressBar
var _footer: Label
var _again: Button
var _won := false


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	var dim := ColorRect.new()
	dim.color = Color(UiStyle.BG, 0.82)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	box.custom_minimum_size = Vector2(620, 0)
	center.add_child(box)
	_title = UiStyle.label("", &"TitleLabel", HORIZONTAL_ALIGNMENT_CENTER)
	_title.add_theme_font_size_override("font_size", 72)
	box.add_child(_title)
	_place = UiStyle.label("", &"HeaderLabel", HORIZONTAL_ALIGNMENT_CENTER)
	_place.add_theme_font_size_override("font_size", 40)
	box.add_child(_place)
	_stats = GridContainer.new()
	_stats.columns = 4
	_stats.add_theme_constant_override("h_separation", 12)
	_stats.add_theme_constant_override("v_separation", 12)
	_stats.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(_stats)
	_xp_label = UiStyle.label("", &"HeaderLabel", HORIZONTAL_ALIGNMENT_CENTER)
	_xp_label.add_theme_color_override("font_color", UiStyle.ACCENT)
	box.add_child(_xp_label)
	_xp_bar = ProgressBar.new()
	_xp_bar.custom_minimum_size = Vector2(420, 8)
	_xp_bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_xp_bar.show_percentage = false
	_xp_bar.visible = false
	box.add_child(_xp_bar)
	_footer = UiStyle.label("", &"DimLabel", HORIZONTAL_ALIGNMENT_CENTER)
	box.add_child(_footer)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 16)
	box.add_child(buttons)
	_again = UiStyle.menu_button(tr("BR_PLAY_AGAIN"), &"PrimaryButton")
	_again.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_again.custom_minimum_size = Vector2(280, 58)
	_again.pressed.connect(func() -> void: play_again.emit())
	buttons.add_child(_again)
	var menu := UiStyle.menu_button(tr("BR_MAIN_MENU"))
	menu.alignment = HORIZONTAL_ALIGNMENT_CENTER
	menu.custom_minimum_size = Vector2(220, 58)
	menu.pressed.connect(func() -> void: main_menu.emit())
	buttons.add_child(menu)


## `results`: decoded RESULTS message; `place`: final placement (1 = winner).
func show_results(results: Dictionary, local_id: int, place: int) -> void:
	_won = results.winner == local_id
	_title.text = tr("BR_VICTORY_BIG") if _won else tr("BR_DEFEAT_BIG")
	_title.add_theme_color_override("font_color", UiStyle.ACCENT if _won else UiStyle.DANGER)
	_place.text = "#%d / %d" % [place, results.players.size()]
	var me := {}
	for p: Dictionary in results.players:
		if p.id == local_id:
			me = p
	for c in _stats.get_children():
		c.queue_free()
	var shots: int = me.get("shots", 0)
	var acc := "%d%%" % roundi(100.0 * me.get("hits", 0) / shots) if shots > 0 else "-"
	_tile(tr("BR_STAT_KILLS"), str(me.get("kills", 0)))
	_tile(tr("BR_STAT_DAMAGE"), str(roundi(me.get("damage_dealt", 0))))
	_tile(tr("BR_STAT_ACCURACY"), acc)
	_tile(tr("BR_STAT_STREAK"), str(me.get("best_streak", 0)))
	_xp_label.text = ""
	_xp_bar.visible = false
	modulate.a = 0.0
	visible = true
	create_tween().tween_property(self, "modulate:a", 1.0, 0.5)
	_again.grab_focus()


func show_xp(gained: int, total_xp: int) -> void:
	if gained < 0:
		return
	var before := ProfileData.level_for(total_xp - gained)
	var after := ProfileData.level_for(total_xp)
	_xp_label.text = "+%d XP  ·  %s %d" % [gained, tr("PROFILE_LEVEL").to_upper(), after.level]
	_xp_bar.visible = true
	_xp_bar.max_value = before.needed
	_xp_bar.value = before.into
	var tween := create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_interval(0.5)
	if after.level > before.level:
		tween.tween_property(_xp_bar, "value", float(before.needed), 0.8)
		tween.tween_callback(func() -> void:
			_xp_bar.max_value = after.needed
			_xp_bar.value = 0.0)
	tween.tween_property(_xp_bar, "value", float(after.into), 0.9)


func set_countdown(seconds: int) -> void:
	_footer.text = tr("RESULTS_NEXT_MATCH") % maxi(seconds, 0)


func won() -> bool:
	return _won


func _tile(caption: String, value: String) -> void:
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(140, 84)
	p.add_theme_stylebox_override("panel", UiStyle.panel(Color(UiStyle.PANEL_LIGHT, 0.9), UiStyle.ACCENT, 10))
	var v := VBoxContainer.new()
	p.add_child(v)
	var n := UiStyle.label(value, &"HeaderLabel", HORIZONTAL_ALIGNMENT_CENTER)
	n.add_theme_font_size_override("font_size", 34)
	v.add_child(n)
	v.add_child(UiStyle.label(caption, &"DimLabel", HORIZONTAL_ALIGNMENT_CENTER))
	_stats.add_child(p)


## Final placement of `local_id` in a BR RESULTS message (1 = winner): the
## server scores every contestant by placement, so rank by score.
static func placement_of(results: Dictionary, local_id: int) -> int:
	var scores := []
	var mine := -1
	for q: Dictionary in results.players:
		scores.append(q.score)
		if q.id == local_id:
			mine = q.score
	scores.sort()
	scores.reverse()
	return scores.find(mine) + 1 if mine >= 0 else results.players.size()
