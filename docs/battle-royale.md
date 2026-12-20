# Battle Royale / TOXIC COLLAPSE: real status

## Playable now (on the existing arena maps)
- Mode `br` (GameMode.BR, wire index 4; protocol version 12). Selectable in the
  main menu and lobby like the other modes; the server runs it for every map.
- Server-owned, in `net/server_session.gd`: roster of all players and bots at
  GO, no respawns, toxic-zone damage every tick outside the circle (it grows by
  phase), permanent eliminations, disconnect = eliminated, late joiners
  spectate, last survivor wins, results rows scored by placement, new match
  after results with a fresh roster.
- The zone (`battle_royale/battle_royale_director.gd`) is scaled to the arena
  (circle sizes are fractions of the spawn spread, timers x 0.25) and is sent to
  clients inside every snapshot; clients only draw it.
- Client: `presentation/toxic_zone_view.gd` (violet/green hazard wall + next
  circle ring), HUD line with survivors, phase clock and, when outside, distance
  to safety and damage per second; "ELIMINATED" replaces the respawn countdown.
- Tests: `test_battle_royale_server.gd` (9), director and roster tests, snapshot
  round trip; server smoke boots for every map x mode.

## Loot (server-owned, new)
- Everyone starts with the Mag Pistol only; weapons and supplies are on the ground.
- `battle_royale/loot_table.gd`: seeded rarity table (common/uncommon/rare/epic),
  Shield Cell (+50 shield), Medkit (+50 health), grenades and every weapon.
  Items are placed on real floor (ray-cast), spaced 3 m apart, count scales with
  players and zone size (24 to 220), same seed = same ground.
- A weapon is taken with the interact key (existing behaviour); supplies and
  ammo for a carried weapon are automatic and only if you need them.
- An eliminated player drops every weapon except the sidearm.
- A client is sent only the 32 loot items nearest to it (snapshot limit).
- Rings glow by rarity in BR; shield cell and medkit have their own props.
- Tests: `test_battle_royale_loot.gd` (9). Item models were NOT visually checked
  (the screenshot run hung under software rendering).
- Limits: no ammo categories (rifles keep infinite reserve as in the arena
  modes), no backpack/inventory screen, no armour tiers, no loot chests.

## Elimination and rewards (new)
- Eliminated players keep watching someone alive (click / next-prev switches; the
  camera moves on when the watched player dies); input is off; they still receive
  results and XP (pure spectators earn nothing).
- Placement XP in BR: 10 XP per place inside the top 10 (1st = 100) on top of the
  usual win and complete bonuses; the result id keeps it idempotent.
- Tests: `test_battle_royale_spectate.gd` (offline match scene), placement XP tests.
  Networked clients use the same path (`_br_eliminated` reads the snapshot) but it
  has only been exercised offline, not with a real second client.

## Not done (blocks calling it a finished Battle Royale)
- CINDER BASIN (360 x 280 m) now exists (see `docs/maps/cinder-basin.md`) but has
  not been played by a human, and BR does not yet use it by default; it still
  spawns everyone from the spawn list (40 points), there is no deployment.
- Ammo types, an inventory screen, armour tiers, backpack capacity.
- Deployment/parachute, a minimap and a zone arrow on the HUD, danger sounds,
  BR-specific lobby and results screen (results use the generic table).
- Vehicles, remote-player cosmetics beyond the colour, emotes.
- Load tests at 16 / 24 / 32 / 50 players. Nothing above the current limits has
  been measured; do not claim it.
- No human has played a BR match. Everything above is verified by automated and
  headless tests plus software-rendered screenshots.
