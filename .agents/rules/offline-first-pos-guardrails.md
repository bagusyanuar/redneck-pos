# Offline-First POS & Tiering Guardrails

Non-negotiable architectural invariants for **redneck_pos**. Every schema, use case, sync handler, and feature module must uphold these rules from day one.

## 1. Local SQLite as Primary Source of Truth
- All POS read/write operations (catalog, cart, open bills, completed orders, stock movements) must operate directly against **local SQLite** so checkout works identically online and offline.
- Never block cashier checkout, open-bill creation, or receipt printing on a live network request to the Go backend.
- Direct `Dio` HTTP calls are reserved for authentication, entitlement verification, and PowerSync `uploadData` mutation syncing.

## 2. Upgradeable Schema from Day One (Lite → Pro Migration)
- **UUID Primary Keys Only**: Every persisted domain record must use a **client-generated UUID** (never auto-increment integers `1, 2, 3`).
- **Multi-Tenant Metadata**: Include `tenant_id`, `outlet_id`, `device_id`, `created_at`, and `updated_at` (UTC ISO-8601) columns on synced/syncable tables even in the **Lite** tier, so local SQLite data can migrate seamlessly to PostgreSQL via PowerSync when a merchant upgrades to Pro.

## 3. Offline Conflict Prevention
- **Append-Only Stock Movement Ledger**: Never mutate inventory via `stock = stock - qty` overwrites. Record inventory changes as append-only ledger rows (`+qty` / `-qty` with reason/reference ID) so concurrent offline devices never clobber stock counts.
- **Per-Device Receipt / Invoice Numbering**: Never use a single global sequential counter across devices. Generate offline receipt/invoice numbers with a **device/terminal-specific prefix** (e.g., `<DEVICE_CODE>-YYMMDD-XXXX`) to guarantee uniqueness while offline.

## 4. Atomic Local Transactions
- Multi-step POS operations (e.g., finalizing checkout: creating order + payment records + stock movement rows + closing/updating table/open-bill state) must execute inside a **single atomic local database transaction** (`writeTransaction` / unit-of-work). Partial writes on failure are forbidden.

## 5. Secure & Idempotent Go Backend `uploadData` & Upgrade Migration
- Every client mutation sent through PowerSync `uploadData` to the Go backend must include an **idempotency key** so retries on unstable UMKM mobile networks never create duplicate orders or double stock deductions.
- Upgrading from **Lite** (`local_anonymous`) to **Pro** (`cloud_synced`) must use an **idempotent, resumable batch migration + tenant-claim flow** preserving the client-generated `tenant_id` UUID before initializing PowerSync.
- Backend endpoints must enforce `tenant_id` ownership and role permissions server-side; never trust client-supplied role or tenant claims without token verification.

## 6. Capability-Based Feature Flags, Two-Layer Auth & Offline Grace Period
- Gate tier-specific capabilities (**Lite / Pro / Enterprise**) through a centralized `EntitlementService` / capability provider (e.g., `canCloudSync`, `maxOutlets`, `canUseKitchenDisplay`), **never** by scattering raw `plan == 'pro'` string checks across UI or business logic.
- Persist verified entitlements locally with an **offline grace period** (e.g., 3–7 days) so paying Pro/Enterprise cashiers are never locked out during extended internet outages.
- Use **Two-Layer Auth**: daily cashier/shift switching runs 100% offline via local Staff PINs; an expired JWT during an offline outage must never kick cashiers out of the POS UI while within the grace period.

## 7. Zero Server Overhead & `ps_crud` Hygiene for Lite Tier
- When the active tier is **Lite** (`canCloudSync == false`), the app must run purely against local SQLite and **must not** initialize PowerSync sync connections or WebSockets. Cloud sync resources are strictly reserved for paid Pro/Enterprise tiers.
- Do **not** let PowerSync's local `ps_crud` upload queue accumulate unbounded delta logs during months of offline Lite usage; migrate historical data via the clean batch-migration path upon Pro upgrade instead.
