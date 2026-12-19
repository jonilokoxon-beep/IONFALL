# VANTAFRONT Free-to-Play Monetization — implementation status

## Phase 1 — offline storefront foundation

- Independent cosmetic catalog at `monetization/cosmetic_store.gd`.
- Store screen is accessible from the shopping-cart icon in the main menu.
- Catalog supports category filtering and text search.
- Item details show cosmetic type, rarity, description and display price.
- Sample categories include soldier/armor appearance, weapon camo, emblem and player title.
- All catalog entries are marked `cosmetic_only`; no combat stats or gameplay perks.
- Purchase control remains disabled. Prices are display metadata only.
- No fake transactions, real-money checkout, premium-currency balance, or successful-payment messaging.

## Phase 2 — local inventory foundation

- Profile save includes backward-compatible cosmetic ownership and equipped-slot data.
- Local inventory validates catalog IDs, rejects duplicate unlocks, and only equips owned cosmetics into compatible cosmetic slots.
- Equip/ownership survives the existing checksummed profile serialization.
- This is local/offline progression only; it is not secure ownership for online or paid items.

## Phase 3 — storefront inventory interface

- Store now has separate Catalog and My Inventory views.
- Owned cosmetics are listed separately and show their equipped state.
- Equip and unequip actions use the local inventory service and save through the existing Profile service.
- Read-only profiles cannot change their loadout.
- Catalog purchases remain disabled; no currency is granted and no transaction is simulated.
- This stage manages ownership and equipped-slot data only. It does not yet apply cosmetic materials/models to the live character or weapon renderer.

## Phase 4 (data layer) — pass, missions, bundles, hardening

- `monetization/season_pass.gd`: configurable seasons, level math, free and premium reward tracks, and a validator (every reward must be a catalog cosmetic; founder items are never pass rewards).
- `monetization/missions.gd`: daily/weekly/season missions over real profile stats. Not connected to matches; nothing awards mission XP yet.
- `monetization/bundles.gd`: Founder Pack proposal and a Red Canyon collection. `purchasable` is false and there is no price.
- Catalog gained the Founder emblem, title and camo, and a visual-effect type (own-client muzzle tint; never changes what others see).
- A saved profile is sanitised on load (unknown ids, duplicates, equipped-but-not-owned and wrong-slot entries are dropped). This keeps data consistent; it is not security.
- `tests/unit/test_monetization_integrity.gd` fails the build if anything stops being cosmetic-only.
- There is no pass screen or mission screen in the menu yet: only the data and rules exist.
- Backend, payments and admin: see `docs/monetization-backend.md`.

## Existing local progression

The project already has local XP/levels and unlock logic in `core/profile_data.gd` and `core/unlocks.gd`. The existing character, color and primary-weapon customization in `ui/main_menu/customize_view.gd` is preserved.

## Next implementation stages

1. Connect compatible cosmetic slots to the live character/weapon preview and match rendering.
2. Secure account identity, server-authoritative inventory, wallet and transaction ledger.
3. Payment-provider integration with server-side verification, idempotency and refund handling.
4. Online battle pass, missions, season persistence, Founder Pack enforcement and admin tools.
5. Platform/store compliance, privacy policy, age-appropriate purchase flows and regional tax/consumer requirements.

## Security boundary

The client is presentation only. A backend must authenticate the player, return owned inventory and balance, create pending purchases, and confirm them only after a trusted payment-provider server notification. Never put payment secrets in the game build. Never trust client-reported balance, ownership, progression or payment status.

## Current status

The storefront has catalog browsing, category filters, search, item details, and a local inventory view with equip/unequip persistence. Live cosmetic rendering, backend, pass/mission screens and real-money payments are not implemented. Real-money purchases are NOT enabled.
