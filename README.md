# VANTAFRONT

**VANTAFRONT** is a sci-fi combat game in active development. Its direction is a large-scale futuristic battlefield with fast movement, tactical gunplay, distinct combat zones and competitive survival.

This repository is the VANTAFRONT development branch. The project is built with **Godot 4.7.2** and GDScript.

> Development note: this game is being transformed from an existing sci-fi arena-shooter codebase. The current playable foundation and the planned large-battlefield experience are not the same thing. Features marked as planned are not yet available in-game.

## Identity

- **Name:** VANTAFRONT
- **Genre direction:** sci-fi battlefield / competitive survival
- **Visual identity:** graphite, dark steel, ember orange and controlled high-energy lighting
- **Core pillars:** readable combat, responsive movement, meaningful map control, stable multiplayer and mobile-aware performance

## Current foundation

The inherited playable foundation includes:

- Three combat environments: Meridian Station, Halcyon Spire and Vesper Foundry.
- First-person combat with primary weapons, sidearms, power weapons, grenades and melee.
- Sprinting, sliding, double jump and mantle movement.
- Bots with multiple difficulty levels.
- Free-for-all and team-based combat, plus Capture the Flag and Co-op Waves.
- Local profiles, statistics, XP and cosmetic unlocks.
- Windows, Linux and Android project configurations.
- LAN and internet multiplayer infrastructure.

Actual platform and multiplayer availability depends on the build and its configuration. The browser build is not a full online multiplayer client.

## VANTAFRONT: product direction

The goal is to evolve the game into a recognizable battlefield experience:

1. **Own visual identity** — original title treatment, menus, HUD, audio identity, map presentation and consistent world art direction.
2. **A larger battlefield** — connected combat sectors, distinct points of interest, traversal routes, interiors and meaningful long-range/close-range spaces.
3. **Survival match flow** — deployment, looting/loadout decisions, a shrinking playable area, team play and match-end conditions.
4. **25-combatant target** — a staged multiplayer expansion with server-authoritative simulation, performance budgets, stress tests and mobile/PC validation.
5. **Progression** — player identity, challenges, unlocks and cosmetic customization that do not compromise competitive fairness.
6. **Release quality** — reliable matchmaking/hosting, anti-abuse measures, accessibility, performance and clear licensing/credits.

These are development goals, not claims that the features are already complete. The current networking limits must be expanded and tested before promising 25-player online matches.

## Development

- Open the project with **Godot 4.7.2-stable**.
- Install Git LFS before cloning; the repository contains large assets.
- Work on the `ionfall-custom` branch. The `main` branch is kept separate.
- Read [VANTAFRONT_PRODUCT_VISION.md](VANTAFRONT_PRODUCT_VISION.md) for the product direction.
- Read [BRANDING.md](BRANDING.md) for visual rules.
- Read [docs/toolchain.md](docs/toolchain.md) for pinned tools and build commands.

Typical local checks:

```bash
git lfs install
godot --headless --import
godot --headless -s addons/gut/gut_cmdln.gd -gconfig=.gutconfig.json
python3 tools/check_layers.py
```

Use the exact engine version documented in `docs/toolchain.md`.

## Credits and licensing

The repository's code is distributed under the MIT License in [LICENSE](LICENSE). Third-party assets, fonts, plugins and tools retain their own licenses and attribution requirements. Review these before redistributing a build:

- `art/ASSETS.csv`
- `audio/ASSETS.csv`
- `licenses/THIRD_PARTY.md`
- `licenses/`

VANTAFRONT's new branding and original additions must be distinguished from inherited code and third-party material. Do not remove upstream notices or third-party credits.
