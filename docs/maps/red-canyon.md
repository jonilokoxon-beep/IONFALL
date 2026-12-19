# Map 4: RED CANYON

A large open desert battlefield, **192 × 128 m** of play space (about 11× Vesper
Foundry), mirror-symmetric in X so the west team (cyan, team 0) and the east
team (orange, team 1) get the same map, and symmetric in Z for free-for-all.

- **Forts** (x ±62…96): a walled courtyard per team with a wide front gate
  and a side gate on each flank. The flag base is in the middle of the
  courtyard (`flag_bases()`, x = ±84), with low walls in front of it and two
  raised barracks roofs (top 4.5 m) reached by ramps. Eight spawns each.
- **Anvil** (centre): a 30 × 24 m mesa, top 6 m, climbed by a broad ramp from
  the north and the south; its east and west faces are sheer. The Rail Sniper
  sits on top.
- **Canyon lanes** (north and south): tall rock ridges split each flank lane
  from the open centre, broken by breaches in front of the Anvil's ramps and
  halfway to each fort. One Arc Launcher per lane.
- **Overwatch plateaus** (top 4.5 m) on the open field in front of each fort
  gate: long sightlines onto the gate, ramps from the north and south.
- **Open field**: boulders and low walls to cross it under fire; grenades at
  fixed spots (`pickup_spots()`).

All ramps are 20° wedges whose top surface starts exactly on the floor and
ends flush with their platform (`RedCanyonLayout.ramp()`), solid down to the
floor (no gap or tunnel underneath), so `tests/unit/test_ramps.gd` and the bot
navigation treat them like every other map's ramps.

## Build

`maps/red_canyon/red_canyon_layout.gd` is the single source: collision boxes,
visual-only decor, spawns, pickups and flag bases. `gameplay.gd` turns the
boxes into collision for the server; `presentation.gd` builds the look at load
time: the geometry is merged into one mesh per surface type (a handful of draw
calls), `rock.gdshader` is a colour-only triplanar shader (sedimentary strata,
grain, sand cap), with a procedural sky, a low warm sun, haze, and cyan/orange
trim on the two forts. No baked lightmap and no textures.

`tests/unit/test_red_canyon_map.gd` checks spawns, flags and pickups on free
ground, that bots can reach every spawn, flag, pickup and the raised mesa,
plateaus and roofs, the mirror symmetry, the box budget and the presentation.

## Known limitations

- The look is stylised and procedural (boxes with a good shader), not hand
  modelled rock; there are no dust particles or animated props yet.
- Navigation and balance were validated with the simulation and bots, not with
  human playtests; the CTF flag run (fort to fort) and the Anvil's pull should
  be tuned after real matches.
- The menu thumbnail is still the earlier `ui/maps/red_canyon.svg`: a render of this layout exists but could not be committed (Git LFS upload was blocked in the session that made it), so it is pending.
