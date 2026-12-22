# CINDER BASIN

360 x 280 m map (about 100,000 m2, 3.4x RED CANYON), playable in every mode
(FFA, TDM, CTF, WAVES, BR). Generated from `maps/cinder_basin/cinder_basin_layout.gd`
the same way as RED CANYON (solid boxes, 20 degree ramps, kit props with cover boxes).

Areas: Meridian Row (4x4 city, plaza tower holding the rail sniper), Dustwater
village, Basalt Mountain (tunnel + flank ramps, 8 m lookout), Fort Vanta (west
base) and Kessler Works (east base, mirrored, flags at x = +-150), the river
(sunken bed, two bridges, ramps into it), Rustport harbour (containers) and four
sniper ridges. Two-storey buildings have interior ramps; one-storey ones have roof ramps.

## Measured (headless, this machine)
- `tests/unit/test_cinder_basin_map.gd` (12 tests): spawns clear and grounded, every
  spawn reaches every other via the bot navmesh, flags/pickups reachable, heights and
  river crossing reachable, flag bases mirrored, merged-mesh budget.
- `test_ramps.gd` covers its 44 ramps (171 approaches) with the real movement code.
- Server smoke boots: 5/5 modes on this map.
- Navmesh bake (bots): about 7.5-8.3 s here versus about 2 s for RED CANYON. It is a
  one-time cost per match with bots; not measured on Android.

## Known gaps
- Only looked at in software-rendered screenshots, never played by a human.
- A path query from the city to the mountain top failed in one test order (it works
  in isolation and from a start on the ramp); cause not found. The test starts from
  the ramp foot, so that case is not covered.
- Thumbnail is an SVG, not a rendered image.


## Added later: Hangar Nine and Command Bunker

- **Hangar Nine** (north-west back lot, about -132, -96): 36 x 22 m metal hangar, 9 m to the roof, four doors including a 6 m vehicle door. A loop of catwalks 4.5 m up: ramp at the west end of the north walk, a bridge across the hangar, the south walk with its ramp at the east end. Containers and crates on the floor.
- **Command Bunker** (north-east back lot, about 132, -96): 26 x 18 m bunker with 1.2 m walls, two rooms and an inner door, entrances west and south, a roof deck at 3.9 m reached by an outside ramp from the north with parapet cover.
- Both are collision geometry from `CinderBasinLayout`, so bots navigate them (`test_new_pois_are_enterable_and_climbable`), and have interior lights in the presentation. Landmarks POI_HANGAR / POI_BUNKER are on the expanded map.
