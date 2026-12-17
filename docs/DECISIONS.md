# Redneck POS — Architecture & Product Decisions

> **On-Demand Reference:** Read or update this file when locking new architecture/product decisions or checking historical rationale.  
> **Scope Rule:** Keep entries concise (decision + rationale in 1–2 lines). Screen-level UI specs belong in feature PRDs (`docs/PRD/`), and coding enforcement rules belong in `.agents/rules/`.

---

## 1. Non-Negotiable Day-1 Guardrails
*(Enforced in [offline-first-pos-guardrails.md](../.agents/rules/offline-first-pos-guardrails.md))*

1. **Upgradeable UUID Schema:** Client-generated UUID PKs + `tenant_id`, `outlet_id`, `device_id`, UTC timestamps, and soft-delete (`deleted_at`) from Day 1 so Lite upgrades cleanly to Pro.
2. **Append-Only Stock Ledger:** Model stock changes as `stock_movements` (`+qty`/`-qty`), never direct `stock = stock - qty` overwrites.
3. **Collision-Free Offline Receipts:** Prefix receipt numbers per device/terminal (e.g., `K1-261210-001`) instead of a global counter.
4. **Idempotent Go `uploadData` Writes:** Enforce `tenant_id`, RBAC, and idempotency keys on all PowerSync client mutation endpoints.
5. **Capability Flags + Offline Grace + `$0` Lite:** Gate tiers via `EntitlementService` capabilities with a 3–7 day offline grace period; Lite never initializes PowerSync/WebSockets.

---

## 2. Decision Log

| Date | Decision | Rationale / Reference |
| --- | --- | --- |
| 2026-12-10 | Primary domain: **General F&B POS** (Dine-in & Takeaway) on **Mobile-first** for UMKM | Focuses UX on one-handed smartphone speed before expanding to tablet/desktop. |
| 2026-12-10 | Technical & product docs standardized in English/Indonesian split | `ROADMAP.md` / `DECISIONS.md` in English for unambiguous agent parsing; feature PRDs in Indonesian for natural product alignment. |
| 2026-12-10 | Offline-first **SQLite + PowerSync + PostgreSQL** + **Custom Go Backend** + **Lite/Pro/Enterprise** flags | Guarantees 100% offline reliability across tiers while isolating cloud sync costs to paid Pro/Enterprise plans. |
| 2026-12-10 | Feature-First Clean Architecture (`domain`/`data`/`presentation`) + `flutter_riverpod` + `R`-prefixed UI kit | Clean separation of concerns, reactive streams, and reusable POS primitives previewed in `widgetbook/`. |
| 2026-12-10 | Design System: **Espresso Charcoal + Burnt Terracotta** on Warm Alabaster (`Outfit` + `Inter` + `lucide_icons_flutter`) | Warm high-contrast F&B palette avoiding clash with Crimson Void/Error actions; `Inter` provides `tabularFigures` for currency. |
| 2026-12-11 | Auth lifecycle: **Option 3 — Hybrid** (`local_anonymous` start + claim-on-upgrade) | Zero server calls/registration friction in Lite; claims local `tenant_id` via idempotent batch migration when upgrading to Pro. See [option-3](./accounts/option-3-hybrid-local-first-claim-on-upgrade.md). |
| 2026-12-11 | Local DB engine: **`Drift` + `sqlite_async` (`drift_sqlite_async`)** | Type-safe reactive `.watch()` streams and WAL transactions in Lite while sharing PowerSync's underlying `sqlite_async` engine for Pro. |
| 2026-12-11 | Initial app theme defaulted to **Light (`ThemeMode.light`)** with runtime theme provider | Prioritizes daylight readability for UMKM counters while keeping Dark Mode switchable via `StoreHubPage`. |
| 2026-12-12 | Auth security rules locked (`docs/PRD/auth-prd.md`) | PBKDF2-HMAC-SHA256 (15k iterations in `Isolate.run`, constant-time compare), persisted 5-attempt/30s cooldown, atomic recovery acknowledgment, one-time recovery key auto-rotation on PIN reset. |
| 2026-12-12 | POS navigation: **Full-Focus Register** post-PIN + **Top-Right Hub/Settings** (no `BottomNavigationBar`) | Cashiers land straight on the Menu Grid during rush hours; `RStickyCartBar` owns the bottom thumb zone; Hub houses reports & back-office tools. |
| 2026-12-12 | UX Writing tone: **Conversational & Akrab** (*UMKM partner voice*) | Keeps action buttons/badges scannable while making empty states, helpers, toasts, and confirmations warm everyday Indonesian. |
| 2026-12-12 | Menu Catalog & Back-Office UX locked ([catalog-prd.md](./PRD/catalog-prd.md)) | Per-item price variants (`menu_variants`) vs reusable Master Data modifier groups (`modifier_groups`), 2-column Cashier Grid, long-press quick actions, and 3-tab `CatalogManagementPage` (details in `catalog-prd.md`). |
| 2026-12-16 | Replaced `PROJECT_CONTEXT.md` with **lean `ROADMAP.md` (always-read) + `DECISIONS.md` (on-demand)** | Prevents startup token bloat; `ROADMAP.md` holds current state & open scope while `DECISIONS.md` logs concise high-level decisions and `graphify-out/` maps code structure. |
| 2026-12-16 | **MVP v1 payments: Manual tender recording only (no payment gateway)** | Keeps Lite 100% offline with `$0` server & zero KYC friction for UMKM using Cash + static QRIS; `payments` schema stays extensible (`method`, `status`, `external_ref`) for optional Pro+ Dynamic QRIS later. |
| 2026-12-16 | **Optional local Static QRIS image** stored per device | Merchants may optionally save 1 static QRIS image locally (`path_provider`, `$0` server) to show at checkout when needed; cashiers can still record QRIS payments normally without uploading one. |
| 2026-12-16 | **MVP v1 payment methods: `Tunai` & `QRIS` only** (plus `"Bayar Campur"` split payment in v1) | Covers ~95% of Indonesian UMKM transactions with a fast 2-button checkout while supporting mixed QRIS + Cash (`1 order -> N payments`) from day 1; `payments.method` remains extensible for future `EDC`/`Transfer`. |
| 2026-12-16 | **Hybrid Pay-first + Open Bill flow** in one Cart | Primary `Bayar` keeps fast rush-hour traffic frictionless (0 extra steps), while secondary `Simpan Open Bill` (free-text label with auto `Bill #XX` fallback) + 1-tap `Dine-in`/`Takeaway` supports sit-down orders without rigid mode switches. |
| 2026-12-16 | **Pesanan Online in MVP v1 as `Takeaway` sub-channel** | `order_type` stays `dine_in`/`takeaway`; `takeaway` offers optional `channel` (`pos`/`gofood`/`grabfood`/`shopeefood`/`other`) + optional `external_ref` with separate platform settlement from Cash/QRIS drawer totals (standardizes UI/report wording as `"Pesanan Online"`). |
| 2026-12-16 | **Hybrid Pesanan Online Pricing: Global Markup % + Optional Per-Menu Override** | Configured via `StoreHubPage` → `Pengaturan Toko & Kasir` (active channels, Markup %, rounding, Add-On markup toggle) with optional collapsed `"Harga Khusus Pesanan Online"` in `MenuItemFormPage` (`menu_channel_prices` table); override wins, else falls back to base + markup %. |
| 2026-12-16 | **MVP v1 discounts: Bill-level (`Rp` / `%`) + optional reason** | Keeps mobile cart UI clean while storing `discount_type`, `discount_value`, `discount_amount`, and `discount_reason` on `orders`; `order_items.discount_amount` (`0`) stays ready for future item-level discounts. |
| 2026-12-16 | **Tax (PB1) & Service Charge deferred from MVP v1** | Target small UMKM typically sell tax-inclusive/nett prices; keeps checkout/receipts simple while reserving `tax_amount` & `service_charge_amount` (`0`) on `orders` for future phases. |
| 2026-12-16 | **MVP v1 void/refund & receipt format** | Paid orders are never deleted: MVP v1 supports full-bill void/refund with mandatory reason (reverses drawer/channel totals & appends `+qty` to `stock_movements`); offline receipts use `<DEVICE_CODE>-YYMMDD-XXXX` (e.g., `K1-261216-0001`). |
| 2026-12-16 | **MVP v1 void confirmation: Dialog + mandatory reason (PIN gate deferred to Pro+)** | Keeps solo-owner Lite fast via `RConfirmDialog` + required reason, while reserving Owner/Manager PIN authorization on paid voids for multi-staff Pro/Enterprise RBAC. |
| 2026-12-17 | **Android Play Store update mitigation: `in_app_update` (Flexible default) + Pro+ backend `min_supported_version`** | Keeps Lite `$0` server via Google Play Core API; checks only at safe idle points (startup / `StoreHubPage` with empty cart), fails silently offline, never blocks active checkout, safeguards `Drift` SQLite migrations/`ps_crud`, and uses a mockable `AppUpdateService` (or Play Internal Testing) for dev testing. See [android-play-store.md](./deployment/android-play-store.md). |
| 2026-12-17 | **Cashier catalog card tuning: 1-col horizontal mobile (adaptive 2–3 col tablet) + placeholder image + circular `+`/`Nx` badge** | Replaces tall pastel monogram banners in `CashierMenuCard` with crisp horizontal cards (`AppAssets.menuPlaceholder` fallback, `Image.asset` + `errorBuilder`), keeping full-width readability on phones and high-contrast circular quick-add/cart-count indicator. |
| 2026-12-17 | **Light theme canvas shifted from Warm Alabaster (`#FAF8F5`) to Crisp Off-White (`#F8F9FA`)** | Removes beige/muddy cast while avoiding flat pure-white backgrounds, keeping `#FFFFFF` `RCard` surfaces distinct with clean neutral container grays (`#F1F3F5`–`#D5D9DF`). |
| 2026-12-17 | **Floating Espresso Pill `RStickyCartBar` (hidden when cart empty)** | Replaces the docked full-width footer with a floating `#1C1917` capsule (`maxWidth: 480`, Terracotta `Bayar` pill CTA) overlaid via `Stack` + `AnimatedSwitcher`, keeping the empty register screen uncluttered and matching the dark `+` action circles. |
