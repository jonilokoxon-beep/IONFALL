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

## Not done (blocks calling it a finished Battle Royale)
- A large map. The current maps are arenas (RED CANYON 192 x 128 m), so a match
  is short and crowded. No cities, buildings with interiors, bridges, tunnels.
- Loot on the ground, ammo types, inventory, armour, consumables, drops from
  eliminated players. Players still start with the normal loadout.
- Deployment/parachute, a minimap and a zone arrow on the HUD, spectating the
  winner after you die (the spectator code exists but is not wired to BR),
  danger sounds, BR-specific lobby and results screen, XP rewards for placement.
- Vehicles, remote-player cosmetics beyond the colour, emotes.
- Load tests at 16 / 24 / 32 / 50 players. Nothing above the current limits has
  been measured; do not claim it.
- No human has played a BR match. Everything above is verified by automated and
  headless tests plus software-rendered screenshots.
