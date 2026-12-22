# VANTAFRONT — QA report (first Battle Royale build)

Date of the measurements: 2026-12-20/21. Machine: 2-thread Xeon, 7.8 GB RAM, software
rendering only (lavapipe). Nothing here was run on a Windows PC, an Android phone or by
a human player. Statements are limited to what was run.

## 1. What was run

| Kind | What | Result |
|---|---|---|
| Automated unit/integration (GUT, headless) | Full suite | 441 tests, 0 failing at the last full run |
| Deployment unit tests | `test_battle_royale_deploy.gd` (7): everyone starts in the helicopter, route on the wire, host jumps → falls → canopy → lands, jump outside the window refused, whole deployment ends with everybody landed and the zone started, no weapons in the air, a leaving rider does not block the flight | 7/7 |
| Real-map deployment | `test_deploy_cinder_basin.gd`: 12 bots on CINDER BASIN pick landing spots, jump, glide, land spread out (max pair distance asserted > 60 m); ≈1500–1800 ticks (25–30 s) | pass in 5/5 consecutive runs |
| Full match, no input | `test_br_full_match.gd`: 10 bots + idle host on CINDER BASIN: helicopter → jump → land → loot → fights → zone → winner → results → next countdown → second match flies the helicopter again. ≈4000 ticks (≈67 s of game time with zone time scale 0.12), 1.2 ms per server tick wall clock | pass |
| Map tests | CINDER BASIN 12 tests, ramps (44), spawns, flags, pickups, nav paths | pass |
| Server boots | `--server --map cinder_basin --mode br|ffa --smoke-test` | OK |
| Networked soak (separate processes, UDP loopback) | Dedicated server `--mode br --map cinder_basin --bots 6` + 4 `--test-clients` (scripted input that does jump/fall/glide at random) for 70–100 s | The match ran the whole helicopter → winner → POST_MATCH path (93 s, winner 1000, placements scored); clients predicting 4/4, 0 undecodable snapshots, max snapshot 744 B, ≈80–90 kB/s total inbound, RTT 16 ms; visible corrections 1468 before predicting helicopter drift, 2 after |
| Visual | Software-rendered screenshots of the helicopter (4 angles), the map/compass widget, the CINDER BASIN street view | looked at; helicopter and map widget read correctly. Not a playtest |

## 2. Bugs found and fixed during this work
- Landing off the playable ground (bots on cliff tops): landings are validated and moved inside once.
- Falling over a void never opened the canopy: it now also opens under y = 70.
- A player falling out of the map during deployment was killed by the −30 kill plane: rescued to a spawn at y < −20.
- Auto-ejected riders flew out of the map with the helicopter's speed: dropped straight down at the window exit.
- Bots chose cliff tops / outside-the-map points as goals (path errors): goals are bounded by the spawn area and height.
- Client rubber-banding during the ride: drift is predicted.
- Mission/mode defaults changed to Battle Royale + CINDER BASIN.
- BR visuals (toxic zone view, helicopter view, minimap, rarity glow) were never created in a real match because the UI was built before the session existed: now created lazily; covered by `test_br_deploy_scene` (real match scene).
- Weapon viewmodel and an oversized canopy covered the first-person view while deploying: viewmodel hidden, canopy shrunk (checked in one software-rendered screenshot only).
- BR results panel now shows placement (`test_br_results_panel`).
- Disconnecting during the helicopter ride is covered by `test_disconnect_during_helicopter_ride_is_safe`.

Automated suite at this point: 445 GUT tests.

## 3. Known problems and limits (not fixed)
- Godot logs `"It's not expect to not find the most reachable polygons"` / `is_reachable == false` when a bot picks an unreachable goal (e.g. the roof of a two-storey building in Fort Vanta/Kessler). The two full-match tests tolerate it explicitly. The simulation is unaffected.
- After clients disconnect the dedicated server logs `Unable to send packet on channel 2, max channels: 0` (12 lines for 4 clients).
- A path query from the city to the mountain top failed once in one test order; unexplained.
- Nav bake for bots: 5–8 s per match start on this machine (stalls the server once). Not measured on Android.
- Humans: **0** human players tested. Real network clients tested: **4** (scripted) + bots. 16/24/32/50 players were **not** tested; host caps are 16 (PC), 8 (online), 4 (phone).
- Disconnect during the ride is tested (no crash, eliminated); reconnection and late join on the deployment path are not. Players who join after the helicopter left are eliminated by design.
- The helicopter and parachute are procedural placeholder-quality geometry (no skeletal animation; riders are not drawn inside the helicopter; no skydiver animation beyond a belly-down tilt and a canopy).
- Audio: heli/wind/canopy sounds are synthesised loops (never listened to by a person here). No lobby/victory/defeat music was added.
- Visual quality of CINDER BASIN is box-based architecture with kit props; it is not final art.
- Not done: Android touch layout during the ride (existing jump button is used), inventory/armour screens, ammo types, vehicles, season pass screen, backend/payments, performance numbers on Windows/Android, a dedicated BR results screen (the generic panel shows the placement title and footer). HUD already shows weapon slots, ammo, shield, health and grenades; there is no separate inventory screen or armour item (the Shield Cell refills shield).
- Builds: see CI artifacts; neither the Windows `.exe` nor the APK has been run.


## Update 2026-12-21 (visual/content round)

Implemented and tested:
- `BrResultsScreen`: full-screen VICTORY / ELIMINATED with placement, the local player's kills, damage, accuracy and best streak, XP bar, countdown, "Play next match" and "Main menu" buttons (3 unit tests + software-rendered screenshots of both states).
- `InventoryPanel` (I key; BAG button on touch): live weapon slots with magazine/reserve, grenades, shield, health; clicking a slot equips it (2 unit tests). Not implemented, because the simulation has no such thing: drop/discard, carried consumables (Shield Cells and Medkits are consumed on pickup), a separate armour item.
- CINDER BASIN dressing (`CinderBasinDressing`, visual only, not in collision or navigation): glass panes on full-height walls, road centre lines, street lamps, 90 burnt trees (instanced), triplanar grain + bump on walls/roofs/metal. Test checks trees never sit inside collision and are deterministic. Software-rendered before/after street screenshots only.
- Victory/defeat stings at BR results.
- Suite: 451 tests, all passing (run twice); layer check OK.

Still NOT done (no work was possible or it was not started): new building architecture/interiors beyond the existing layout, LOD, new character models/animations, skins on weapons in the viewmodel, 3D lobby scene and character presentation, store preview, season pass UI, Android ride-specific touch controls (only the existing JUMP button and the BAG button), lobby/results music, any run on real Windows/Android hardware.
