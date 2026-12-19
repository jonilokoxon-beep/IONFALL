# VANTAFRONT monetization: backend, payments and admin architecture

Status: **design only. No backend, payment provider or admin panel exists, and
real-money purchases are not enabled.** This document says what must be built
before they can be, so nothing is faked in the meantime.

## 1. Rules that never change

1. Everything sold or rewarded is **cosmetic**. No damage, speed, resistance,
   accuracy or ability is ever sold or put in a pass. `tests/unit/
   test_monetization_integrity.gd` fails the build if a catalog entry gets a
   non-cosmetic field, a pass reward is not a catalog cosmetic, or a bundle is
   marked purchasable while payments are disabled.
2. The **client is presentation only**. It never decides balance, ownership,
   pass progress or whether a payment succeeded.
3. **No secrets in the game build.** Payment keys, webhook secrets and service
   credentials live only on the server (environment or a secret manager). The
   game ships a public API URL and nothing else.
4. Local ownership (`CosmeticInventory`) is convenience for offline play. It
   is sanitised on load but it is editable by the player, so it must never
   authorise a paid item online.

## 2. Do we need our own backend?

Yes, for anything paid. A free offline game does not need one, but selling
items, holding a premium balance, or saving pass progress all need a trusted
server that the player cannot modify. The smallest viable backend is **one
HTTPS API plus one database**; do not start with microservices.

Platform rules also apply and must be checked before choosing a provider:
- **Steam / Epic / console stores** require their own purchase flow for in-game
  items sold inside the game on that store.
- **Android/iOS** require Google Play Billing / Apple In-App Purchase for
  digital goods, with server-side receipt verification.
- A **web or direct-download Windows build** can use a payment provider's
  hosted checkout. No provider is chosen or connected yet.

## 3. Components

| Component | Job |
|---|---|
| Auth / accounts | Identify the player (platform sign-in or email). Issues short-lived session tokens. The game already has an online identity layer (EOS) that can be reused. |
| Inventory service | Source of truth for owned cosmetics and equipped loadout. |
| Wallet and ledger | Premium currency balance as an **append-only ledger**; the balance is the sum, never a number the client writes. |
| Catalog service | Serves the catalog, prices, bundles and seasons as data (see section 6). |
| Orders and payments | Creates pending orders; confirms them only from the payment provider's server-to-server notification. |
| Pass and missions | Owns season XP, level, premium entitlement and claimed rewards; evaluates missions from server match results. |
| Admin API | Authenticated, role-based, audited changes to catalog, prices, seasons, promotions. |

## 4. Data model (minimum)

```
accounts(id, platform_id, created_at, status)
catalog_items(id, type, rarity, name, price_coins, active, ...)        # cosmetic fields only
bundles(id, name, active, limited, ends_at)  bundle_items(bundle_id, item_id)
inventory(account_id, item_id, source, granted_at)                     # unique(account_id, item_id)
equipped(account_id, slot, item_id)
wallet_ledger(id, account_id, delta, reason, order_id, idempotency_key, created_at)
orders(id, account_id, sku, status, provider, provider_ref, amount, currency, created_at)
seasons(id, name, starts_at, ends_at, active, max_level, xp_per_level)
season_rewards(season_id, level, track, item_id)
pass_progress(account_id, season_id, xp, premium_owned, claimed_levels)
missions(id, stat, target, xp, period)  mission_progress(account_id, mission_id, period_start, value, claimed)
audit_log(id, actor, action, before, after, at)
```

## 5. Purchase flow (the part that must be secure)

1. Client asks `POST /orders {sku}` with its session token.
2. Server checks the SKU is active and not already owned, creates a **pending**
   order, and returns the provider checkout (or platform purchase request).
3. The player pays with the provider/platform. The client learns nothing
   authoritative from this step.
4. The provider calls the server's **webhook**. The server verifies the
   provider's signature, matches the order by `provider_ref`, checks amount and
   currency, and only then, in one database transaction, marks the order paid
   and writes the ledger credit or grants the inventory item.
5. The client refreshes inventory/balance from the server and renders it.

Protections: webhook signature check; **idempotency keys** so a repeated
webhook or retry cannot double-grant; unique(account, item) so duplicates are
impossible; refunds and chargebacks write a negative ledger entry and revoke
the item; rate limits and anomaly alerts on the wallet; the client's claimed
balance, ownership or "payment succeeded" is ignored everywhere.

## 6. Admin: what it needs to do

All of this is **data**, not code, which is why the catalog, bundles, seasons
and missions are already plain data files in the game
(`monetization/*.gd`). The admin API edits the server copy:

- add and edit items, change prices, activate/deactivate items;
- create bundles and the Founder Pack, with an end time enforced by the server;
- configure seasons, levels and pass rewards; create missions and rewards;
- configure promotions (discounts with start/end times);
- read **real** sales and ledger reports from the orders table.

No sales dashboard or fake figures are shipped; reports appear only when the
orders table exists. Every admin action is written to `audit_log`, and admin
accounts need strong authentication and least-privilege roles.

## 7. Phases

| Phase | Scope | State |
|---|---|---|
| 1 | Store, inventory, pass and mission **interfaces and data**, no purchase | Store UI, local inventory, season pass / missions / bundles data and tests done. Pass screen and mission list screen not built. |
| 2 | Catalog + equip | Done locally. Cosmetics are not yet drawn on the live character/weapon. |
| 3 | Backend, accounts, persistent inventory | **Not started** (this document). |
| 4 | Real payments, server verification | **Not started.** Needs a provider/platform decision. |
| 5 | Commercial launch | Needs privacy policy, terms, age-appropriate purchase flow, refunds policy, tax and consumer-law review per region. Not legal advice; ask a professional. |

## 8. Existing documents that become wrong

`docs/release/privacy-policy.md` and `docs/release/data-safety.md` state that
the game has no accounts, analytics or HTTP requests of its own. Accounts, a
wallet and payments change that (account identifiers, purchase history, IP
addresses at the API, the payment provider as a processor), so both must be
rewritten, and the store listings updated, before any of this ships.

## 9. What you need to decide next

1. Where the game will be sold (Steam, Epic, direct download, mobile): this
   decides the payment path.
2. Which payment provider or platform billing to use.
3. Hosting for the API and database, and who operates it.
4. Premium currency name and price points, and the Founder Pack price and end
   date.
