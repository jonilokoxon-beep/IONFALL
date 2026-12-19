# Map 4: RED CANYON

RED CANYON is an outdoor desert arena built around long sightlines, staggered cover and two low rock mesas. The layout keeps the existing 132 × 100 m collision field and spawn set, with two 1.4 m raised ledges that use the game's existing mantle traversal rather than new ramp mechanics.

- Warm sandstone environment, directional sunlight and distance fog.
- Low-poly boulder clusters with matching static collision.
- Two forward bases with three-sided defensive cover and an open centre-facing entrance.
- Two low mesas with mantle-height access and cover on their upper surfaces.
- Open central and side lanes, scattered rock cover and symmetric spawn positions.
- CTF flag bases are placed inside the forward bases with clear headroom.
- Collision and presentation share `maps/red_canyon/red_canyon_layout.gd` data.
- The map remains built from lightweight procedural meshes; no external high-resolution assets or baked lightmap dependency.

The map's bot navigation is baked at runtime from gameplay collision by `BotNavigation`. The RED CANYON unit tests check spawn clearance, ground contact, bot reachability between spawns, and objective placement.
