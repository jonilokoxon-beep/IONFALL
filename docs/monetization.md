# VANTAFRONT Free-to-Play Monetization — implementation status

## Implemented (Phase 1 foundation)
- Independent catalog module at `monetization/cosmetic_store.gd`.
- Store preview screen at `ui/store/store_screen.tscn` and `store_screen.gd`.
- Sample cosmetic categories: soldier/armor appearance, weapon camo, emblem, player title.
- Catalog entries explicitly flag `cosmetic_only`; no combat stats or gameplay perks.
- Purchase button is disabled and the UI clearly says purchases are offline.
- No fake transactions, sales totals, premium-currency balance, or successful payment messaging.
- Unit tests cover cosmetic-only catalog, unknown item handling, and purchase-disabled state.

## Existing local profile
The project already has local XP/levels and cosmetic unlock logic in `core/profile_data.gd` and `core/unlocks.gd`. These remain untouched. This storefront is currently a separate screen foundation and is not yet wired into the main menu or live character/weapon preview.

## Not enabled / requires further work
- Secure account identity and server-authoritative inventory.
- Backend database and transaction ledger.
- Real-money payment provider integration, webhook signature validation, idempotency and refund handling.
- Premium currency purchase and server-side balance.
- Online battle-pass season, missions, XP/reward persistence and premium track.
- Founder bundle purchase/limited availability enforcement.
- Admin catalog/season/promotion dashboard and real sales analytics.
- Equip-to-render integration for every cosmetic slot.
- Platform/store compliance, privacy policy, age-appropriate purchase flows and regional tax/consumer requirements.

## Security architecture recommendation
Keep the client as presentation only. A backend should authenticate the player, return owned inventory and balance, create a pending purchase, and confirm it only after a trusted payment-provider server notification. Every transaction needs a unique provider/order ID and idempotent processing. Never put payment secrets in the game build. Do not trust client-reported balance, ownership, battle-pass level or payment status.

## Current status
Catalog and offline storefront preview only. Real-money purchases are NOT enabled. No backend or payment provider is connected.
