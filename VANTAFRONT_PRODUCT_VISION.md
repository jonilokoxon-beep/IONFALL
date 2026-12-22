# VANTAFRONT — Product Vision

**Status:** active transformation plan  
**Working branch:** `ionfall-custom`  
**Engine:** Godot 4.7.2-stable

## 1. Product identity

VANTAFRONT is intended to become a futuristic battlefield game: large combat spaces, intense but readable firefights, team decisions, survival pressure and a strong visual identity.

It should not be marketed as a finished battle royale or as a 25-player game until those systems exist and have passed multiplayer tests.

### Design pillars

- **Battlefield scale:** a larger connected play space with multiple sectors and distinct points of interest.
- **Combat readability:** clear silhouettes, reliable hit feedback, understandable audio cues and a legible HUD.
- **Movement mastery:** preserve responsive movement while ensuring it works consistently in multiplayer.
- **Meaningful choices:** positioning, routes, equipment and team coordination should matter.
- **Performance first:** build and test for PC and Android instead of designing only for high-end desktop hardware.

## 2. Target match concept

The intended flagship mode is **Frontline Survival** (working title).

A match should eventually support:
- A target of up to 25 total combatants, including players and any bots counted in the match.
- Solo and squad-based play, subject to the final design.
- A deployment phase and clear starting locations.
- Scavenging or controlled equipment selection.
- A playable-area pressure system that drives encounters.
- Multiple combat sectors and points of interest.
- A final phase with clear victory conditions and a match summary.

Every item above is a target until implemented and verified. The existing networking limits are lower, so player-count expansion is a dedicated engineering milestone.

## 3. World and map direction

The first large battlefield should be designed as a coherent world, not simply a collection of disconnected arena rooms.

Planned layout principles:
- Several named sectors with different visual identities.
- A readable central landmark and navigational landmarks.
- Multiple routes between sectors: exposed, covered and elevated.
- Interior spaces balanced against open sightlines.
- Clear spawn/deployment safety and controlled engagement distances.
- Performance-aware geometry, occlusion, lighting and asset budgets.

Existing environments can be retained as source material or reworked into locations within the new world. Their current layouts should not be described as the finished large map.

## 4. Visual identity

### Global palette
- Graphite and charcoal for major surfaces.
- Ember orange for navigation, warnings and important interaction states.
- Warm white for readable text and key highlights.
- Secondary environmental colors are allowed when they support map identity.

### Map identities
- **Vesper Foundry:** industrial refinery, dark metal, furnace light and orange safety signals.
- **Halcyon Spire:** exposed high-altitude installation, cold steel and atmospheric depth.
- **Meridian Station:** orbital infrastructure, functional lighting and clear wayfinding.

### UI principles
- A cinematic but fast-loading main menu.
- Consistent typography and spacing.
- High-contrast HUD readable at desktop and mobile resolutions.
- Clear team, objective, damage and match-state information.
- Avoid clutter, excessive glow and decorative elements that hide gameplay.

## 5. Engineering milestones

### M0 — Ownership and project baseline
- Keep all VANTAFRONT work on `ionfall-custom`.
- Preserve the untouched `main` branch.
- Document inherited components and third-party licenses.
- Establish a clean baseline for Godot imports and automated tests.

### M1 — Brand conversion
- Finish player-facing naming, menus, loading screens, HUD and audio presentation.
- Remove obsolete public-facing project links and descriptions.
- Keep internal identifiers and plugin paths stable until a controlled migration is justified.
- Verify the project opens and all scenes/resources remain valid.

### M2 — Battlefield prototype
- Greybox a larger connected map.
- Establish sector scale, navigation, cover, elevation and points of interest.
- Test traversal and combat flow before expensive art production.
- Measure frame time and memory on target PC and Android devices.

### M3 — Survival rules
- Implement deployment and match lifecycle.
- Add loot/equipment rules if retained by the final design.
- Implement the playable-area pressure mechanic and endgame conditions.
- Add match results and reconnect/disconnect handling.

### M4 — Multiplayer scale-up
- Profile the current authoritative simulation and networking.
- Increase player capacity in measured steps, not one jump.
- Add automated load tests and latency/loss scenarios.
- Validate server tick time, bandwidth, memory and client frame time.
- Reach the 25-combatant target only after repeatable stress tests on representative hardware.

### M5 — Progression and polish
- Player identity, progression and cosmetic unlocks.
- Sound, effects, animation and environmental storytelling.
- Accessibility and control refinements.
- Abuse prevention and competitive integrity.

### M6 — Release readiness
- Repeatable builds and automated tests.
- Device compatibility and performance matrix.
- Privacy, store, attribution and license review.
- Public test, feedback cycle and release checklist.

## 6. Definition of done

A feature is not complete because it appears in a menu or document. It is complete when:
1. It works in a real playable build.
2. It behaves correctly in multiplayer where applicable.
3. It has automated coverage where practical.
4. It meets the performance budget on target hardware.
5. Its UI, audio and accessibility states are understandable.
6. Its third-party assets and licenses are documented.

## 7. Project integrity

This project is based on an existing codebase. The MIT license permits modification and redistribution under its terms, but it does not make third-party assets or upstream contributions exclusively authored by the current maintainer. Preserve the MIT notice and all asset/plugin-specific credits. New VANTAFRONT code, art, audio and branding should be tracked clearly as original contributions.
