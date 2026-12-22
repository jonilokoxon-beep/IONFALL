extends GutTest


func test_every_store_weapon_camo_has_a_look() -> void:
	var n := 0
	for item: Dictionary in CosmeticStore.all_items():
		if item.type == "weapon_camo":
			n += 1
			assert_true(CosmeticLook.has_camo(item.id), "look for %s" % item.id)
	assert_gt(n, 3)


func test_camo_covers_weapon_meshes_and_clears() -> void:
	var model := WeaponModels.instantiate(&"flux_smg")
	add_child_autofree(model)
	CosmeticLook.apply_camo(model, "emberline")
	var tinted := 0
	for n in model.find_children("*", "MeshInstance3D", true, false):
		if (n as MeshInstance3D).material_overlay != null:
			tinted += 1
	assert_gt(tinted, 0, "meshes carry the camo")
	CosmeticLook.apply_camo(model, "")
	for n in model.find_children("*", "MeshInstance3D", true, false):
		assert_null((n as MeshInstance3D).material_overlay)
	assert_null(CosmeticLook.camo_material("nope"))
