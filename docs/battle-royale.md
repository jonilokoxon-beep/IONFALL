# Battle Royale / TOXIC COLLAPSE: real status

Nothing here is playable yet. Verified by unit tests only (no match has been played).

## Exists in the repo
- `battle_royale/battle_royale_director.gd`: server-side zone model (warning,
  shrinking, holding, final, ended), per-phase damage that grows, snapshots.
- `battle_royale/battle_royale_roster.gd`: permanent eliminations and winner state.
- Tests: `tests/unit/test_battle_royale_director.gd`, `test_battle_royale_roster.gd`.
- Fixed here: `advance()` now catches up through several phases in one call and
  the shrink is linear from where it started (it eased and could lag a phase).

## Does not exist yet
- A Battle Royale entry in `GameMode`, menu, lobby, results or the server tick.
- Replication of zone snapshots, zone damage applied by the server.
- Zone visuals, HUD timer and direction pointer, danger sounds.
- A large map (current maps are arenas, RED CANYON is 192 x 128 m), loot,
  inventory, armour, spectating after death, vehicles, deployment.
- Any player count above the current limits: 16/24/32/50 are untested.
