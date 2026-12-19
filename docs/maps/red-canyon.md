# Map 4: RED CANYON

RED CANYON is the first expanded VANTAFRONT battlefield, not a compact test arena. Its connected 280 × 220 m play space is organized around five readable combat sectors:

- **West Outpost:** fortified desert base with multiple entry lines and smaller service buildings.
- **Central Refinery:** industrial landmark, interior combat spaces, stacks and broken sightlines.
- **East Relay:** mirrored forward installation with a tall communications landmark.
- **North Quarry:** separated industrial compounds, rock formations and a broad approach road.
- **South Dryworks:** paired compounds around a dry river route and long-range flank options.

World design:
- Broad convoy road and north/south dry-wash routes connect the sectors.
- Multiple exposed, covered and interior routes create meaningful rotations.
- Buildings have open entrances and interior dividers; no new movement mechanic or ramp system is required.
- Low sandstone mesas remain within the existing mantle height.
- Distant canyon rims, low-poly boulder clusters, silos, refinery stacks and relay beacons establish long-range visual landmarks.
- CTF flag bases and power-weapon pickup locations are distributed across the two forward installations and central refinery.
- Collision and presentation share `maps/red_canyon/red_canyon_layout.gd` data.
- Geometry remains procedural and low-poly to protect the existing mobile/desktop performance profile.

The map's bot navigation is baked at runtime from gameplay collision by `BotNavigation`. Unit coverage checks the expanded footprint, structure count, spawn clearance, ground contact, bot reachability between every spawn, mesa navigation and objective placement. A full client-side visual playtest is still required before calling the map release-ready.
