extends GutTest
## Battle royale loot: seeded table, ground placement, supplies, starter kit,
## drops on death and the wire codes.

var server: ServerSession
var world: SimWorld


func before_each() -> void:
	add_child_autofree(SimHarness.make_arena())
	await wait_physics_frames(2)
	server = ServerSession.new()
	server.game_mode = GameMode.BR
	server.br_time_scale = 0.02
	add_child_autofree(server)
	assert_eq(server.start(-1, SimHarness.MOVEMENT, SimHarness.loadout(), TestArenaLayout.spawn_points()), OK)
	world = server.world
	server.max_combatants = 8
	server.add_local_player("Host")
	server.bot_fill = 4
	server.update_bot_fill()


func _tick(n: int = 1) -> void:
	for i in n:
		server._physics_process(0.0)


func _begin() -> void:
	server._set_phase(MatchPhase.COUNTDOWN, world.tick + 2)
	_tick(4)
	server.skip_deployment()


func test_roll_is_seeded_and_covers_rarities() -> void:
	var a := RandomNumberGenerator.new()
	var b := RandomNumberGenerator.new()
	a.seed = 5
	b.seed = 5
	var seen := {}
	for i in 600:
		var ra := LootTable.roll(a)
		assert_eq(ra, LootTable.roll(b), "same seed, same roll")
		seen[ra.rarity] = int(seen.get(ra.rarity, 0)) + 1
	assert_eq(seen.size(), 4, "all four rarities appear")
	assert_gt(seen[0], seen[3] * 4, "common is far more frequent than epic")


func test_every_table_entry_is_a_real_item() -> void:
	for tier: Array in LootTable.TABLE:
		for e: Array in tier:
			var code := Weapons.index_of(e[0]) if e[0] is StringName else int(e[0])
			assert_true(code >= 0 or code in [LootTable.ITEM_GRENADE, LootTable.ITEM_SHIELD, LootTable.ITEM_MEDKIT], str(e[0]))


func test_count_scales_and_is_bounded() -> void:
	assert_eq(LootTable.count_for(2, 10.0), 24)
	assert_gt(LootTable.count_for(16, 200.0), LootTable.count_for(16, 60.0))
	assert_eq(LootTable.count_for(50, 5000.0), 220)


func test_match_scatters_loot_on_the_ground_and_starts_with_a_pistol() -> void:
	_begin()
	assert_gt(world.items.size(), 10, "loot was placed")
	for it: SimWorld.Item in world.items:
		assert_eq(it.spot, -1, "single-use items")
		assert_lt(Vector2(it.position.x, it.position.z).distance_to(server.br_centre), server.br_radius)
	var host: SimPlayer = world.players[ServerSession.LOCAL_PLAYER_ID]
	assert_eq(host.state.weapon(0).id, &"mag_pistol", "starts with the sidearm only")


func test_same_seed_same_ground() -> void:
	_begin()
	var first := []
	for it: SimWorld.Item in world.items:
		first.append([it.weapon, snappedf(it.position.x, 0.01), snappedf(it.position.z, 0.01)])
	server._br_spawn_loot_for_test_reset()
	var again := []
	for it: SimWorld.Item in world.items:
		again.append([it.weapon, snappedf(it.position.x, 0.01), snappedf(it.position.z, 0.01)])
	assert_eq(first, again)


func test_shield_cell_and_medkit_only_help_when_hurt() -> void:
	_begin()
	var host: SimPlayer = world.players[ServerSession.LOCAL_PLAYER_ID]
	host.state.spawn_protection_ticks = 0
	var cell := SimWorld.Item.new()
	cell.weapon = LootTable.ITEM_SHIELD
	assert_false(world._wants(host, cell, false), "full shield: leave it")
	host.state.shield = 10.0
	assert_true(world._wants(host, cell, false))
	world.items.append(cell)
	world._take(host, cell)
	assert_eq(host.state.shield, 60.0)
	var kit := SimWorld.Item.new()
	kit.weapon = LootTable.ITEM_MEDKIT
	assert_false(world._wants(host, kit, false))
	host.state.health = 30.0
	assert_true(world._wants(host, kit, false))
	world._take(host, kit)
	assert_eq(host.state.health, 80.0)


func test_eliminated_player_drops_its_weapon() -> void:
	_begin()
	var bot_id: int = server.bots.keys()[0]
	var bot: SimPlayer = world.players[bot_id]
	bot.state.set_slot(0, Weapons.index_of(&"scatter_gun"), 4, 12)
	var before := world.items.size()
	world._kill(bot, 0, null, false)
	assert_eq(world.items.size(), before + 1, "the shotgun drops; the sidearm does not")
	assert_eq(world.items[world.items.size() - 1].weapon, Weapons.index_of(&"scatter_gun"))


func test_wire_codes_roundtrip() -> void:
	for code in [0, 5, 8, -1, -2, -3]:
		assert_eq(Snapshot.item_from_wire(Snapshot.item_to_wire(code)), code)
	for id in [&"grenade", &"shield_cell", &"medkit", &"pulse_rifle"]:
		assert_eq(Protocol.item_name_from_wire(Protocol.item_wire(id)), id)
	assert_eq(SimWorld.item_name(LootTable.ITEM_MEDKIT), &"medkit")


func test_snapshot_sends_only_the_nearest_items() -> void:
	_begin()
	for i in 80:
		world.spawn_loot([{"item": 0, "position": Vector3(i * 3.0, 1, 0)}])
	var c := ServerSession.Client.new()
	c.player_id = ServerSession.LOCAL_PLAYER_ID
	var sent := server._items_for(c)
	assert_eq(sent.size(), Snapshot.MAX_ITEMS)
	var at: Vector3 = world.players[ServerSession.LOCAL_PLAYER_ID].state.position
	var farthest := 0.0
	for it: SimWorld.Item in sent:
		farthest = maxf(farthest, it.position.distance_to(at))
	for it: SimWorld.Item in world.items:
		if not sent.has(it):
			assert_gte(it.position.distance_to(at), farthest - 0.01, "nothing nearer was dropped")
