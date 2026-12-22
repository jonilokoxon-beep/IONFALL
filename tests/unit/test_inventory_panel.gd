extends GutTest


func test_shows_real_slots_and_equips_on_click() -> void:
	var panel := InventoryPanel.new()
	add_child_autofree(panel)
	var s := PlayerSimState.new()
	s.init_weapons([Weapons.by_id(&"flux_smg"), Weapons.by_id(&"mag_pistol")] as Array[WeaponData])
	s.set_slot(0, Weapons.index_of(&"flux_smg"), 20, 80)
	s.grenades = 2
	s.shield = 40.0
	panel.toggle()
	panel.update_state(s)
	assert_eq(panel._rows.get_child_count(), s.weapons.size())
	var first := panel._rows.get_child(0) as Button
	assert_true(first.text.contains("20 / 80"), first.text)
	assert_true(panel._grenades.text.contains("2"))
	assert_true(panel._shield.text.contains("40"))
	watch_signals(panel)
	(panel._rows.get_child(1) as Button).pressed.emit()
	assert_signal_emitted_with_parameters(panel, "slot_chosen", [1])


func test_hidden_panel_does_no_work() -> void:
	var panel := InventoryPanel.new()
	add_child_autofree(panel)
	panel.update_state(PlayerSimState.new())
	assert_eq(panel._rows.get_child_count(), 0)
