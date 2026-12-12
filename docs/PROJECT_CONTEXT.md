# Redneck POS — Project Context

> This document serves as the living context, architecture baseline, and brainstorming log for **Redneck POS** so any future session can immediately resume with full clarity.

## 1. Overview
- **Project Name:** `redneck_pos`
- **Target Domain:** Point of Sale (POS) for **F&B (Food & Beverage)** businesses
- **Current Stage:** Phase 0 (UI Kit & Guardrails) & Phase 1 Core/Auth Lite (`local_anonymous` Store Setup, 6-Digit PIN Lock, Recovery Key, Drift + `sqlite_async`) implemented and verified; ready for `EntitlementService` & Phase 2 MVP v1 feature scoping

## 2. Current Technical Baseline
Observed in `pubspec.yaml`:
- **Framework:** Flutter (Dart SDK `^3.14.0`)
- **UI & Icons:** `material_ui: ^1.1.0`, `google_fonts: ^9.0.0`, `lucide_icons_flutter: ^4.0.5`, `widgetbook: ^3.25.0`
- **State & Local Persistence:** `flutter_riverpod: ^3.5.0`, `drift: ^2.36.0`, `sqlite_async: ^0.14.8`, `drift_sqlite_async: ^0.3.1`, `path_provider: ^2.1.6`
- **Identity & Security:** `uuid: ^4.7.0`, `crypto: ^3.0.8`
- **Configured Platforms:** Android, iOS, macOS, Windows, Linux, Web (default Flutter setup)

## 3. Brainstorming & Open Decisions

### A. F&B Operational Model
- [x] **Primary F&B Format:**
  - **Hybrid / General F&B** — supports all types of F&B businesses (not limited to coffee shops), including **Dine-in** and **Takeaway** workflows.
- [ ] **Order & Payment Flow:**
  - *Pay-first* (upfront payment) vs *Pay-later / Open tab* (settle after dining) — likely need flexible support for both depending on the UMKM's service style.
  - Optional delivery channel support (e.g., GrabFood/GoFood/ShopeeFood) TBD.

### B. Target Form Factor & Connectivity
- [x] **Primary POS Device:** **Mobile-first (Smartphone / HP)** targeting **UMKM (MSMEs)** as the primary initial market (with future responsiveness for Tablet/Desktop).
- [x] **Connectivity / Data Mode:**
  - **Offline-first** across all tiers — transactions and core POS operations must always work locally without internet connectivity.
  - **Planned Tiered Architecture (Feature Flags):**
    - **Lite:** Local-only / standalone offline mode (no cloud sync required).
    - **Pro:** Offline-first with **cloud sync** enabled.
    - **Enterprise:** Multi-outlet, advanced roles/permissions, and expanded operational capabilities (exact scope TBD).

### C. Core Scope (MVP vs Future Phases)
> *Note: Menu Catalog is locked in `docs/PRD/catalog-prd.md`; remaining MVP v1 modules are listed in Section 6 below so the next session can resume immediately.*
- [x] **POS Navigation Shell:** Full-Focus Register landing directly on the Menu Catalog post-PIN (no Bottom Navigation); top-right AppBar hosts 1-tap Open Bill shortcut + Store Hub/Settings entry.
- [x] **Menu Catalog (`docs/PRD/catalog-prd.md`):** Categories, 2-column Cashier Grid, optional local photo + monogram/icon fallback, per-item price variants, reusable Master Data modifier groups/options, per-item kitchen notes, and long-press quick actions (Sold Out toggle + Add with Note).
- [ ] **Checkout & Billing:** Fast cart management, Pay-first & Open Bill flows, item/order discounts (`Rp`/`%`), optional PB1 tax & service charge, hold/recall orders, void/refund rules.
- [ ] **Kitchen & Floor Operations:** Optional thermal kitchen ticket printing, simple table/customer labels for Open Bill, cashier shift management (optional vs mandatory open/close register).
- [ ] **Inventory & Recipes:** `track_stock` per menu item backed by append-only `stock_movements` ledger (MVP) vs ingredient-level BOM (Pro/Enterprise).
- [ ] **Reporting:** Daily sales summary, payment method breakdown, top-selling items (inside Hub), COGS/gross margin (Pro/Enterprise).

### D. Hardware & Payment Integrations
- [ ] **Thermal Printers:** Bluetooth / USB / LAN (ESC/POS) for customer receipts and kitchen/bar tickets.
- [ ] **Cash Drawer:** Auto-kick via RJ11/printer pulse.
- [ ] **Payments:** Manual tender recording (Cash, static QRIS, EDC/Bank transfer) vs payment gateway integration (dynamic QRIS).

### E. Application Architecture
- [x] **Architecture & State Management:** **Feature-First Clean Architecture** (`domain`, `data`, `presentation`) with **`flutter_riverpod`** (`Notifier`, `AsyncNotifier`, `StreamNotifier`) and `Result<T>` / `Failure` error boundaries (adapted from `vgreen` baseline).
- [x] **Design System & Shared UI Kit:**
  - **Palette:** Espresso Charcoal (`#1C1917`) + Burnt Terracotta (`#D94E28`) on Warm Alabaster (`#FAF8F5`), with semantic F&B accents (Paid Emerald `#059669`, Open Bill Amber `#D97706`, Dine-in Blue `#2563EB`, Takeaway Teal `#0D9488`, Void/Error Crimson `#DC2626`).
  - **Typography & Icons:** `Outfit` (Display/Headings) + `Inter` (UI/Body & tabular currency numbers) + `lucide_icons_flutter`.
  - **Shared UI Kit & Preview:** `R`-prefixed pure UI primitives (`RButton`, `RTextField`, `RCard`, `RBadge`, `RChip`, `RQuantityStepper`, `RMoneyText`, `RStickyCartBar`, etc.) in `lib/shared/widgets/`, previewed via `widgetbook/`.
- [x] **Local Persistence & Sync Strategy:** **Offline-first SQLite** via **`Drift` + `sqlite_async` (`drift_sqlite_async`)** paired with **PowerSync + PostgreSQL** for cloud sync (Pro/Enterprise tiers).
- [x] **Tiering & Feature Flags:** Capability-based feature flag system (**Lite / Pro / Enterprise**).
- [x] **Backend & Auth:** **Custom Backend in Go (Golang)** over **PostgreSQL** — responsible for authentication, tenant/RBAC validation, PowerSync `uploadData` write endpoints, and entitlement APIs.
- [x] **Account & Auth Lifecycle:** **Option 3 — Hybrid (Local-First Start + Optional Account Link / Migration on Upgrade)** ([spec](./accounts/option-3-hybrid-local-first-claim-on-upgrade.md)) — Lite starts 100% offline with Store Name + Owner PIN + Local Recovery Key (zero server calls); Pro/Enterprise adds Go backend login + idempotent batch migration + PowerSync; daily cashier/shift switching runs 100% offline via Staff PIN across all tiers.
- [ ] **Multi-Outlet & RBAC:** Owner, Manager, Cashier, Server/Waiter, Kitchen staff (exact permission matrix TBD).

---

## 4. Critical Architectural Guardrails (Must-Haves from Day 1)
1. **Upgradeable Schema (Lite → Pro Migration):**
   - Use **client-generated UUIDs** for all primary keys (never auto-increment integers).
   - Include multi-tenant/sync metadata columns (`tenant_id`, `outlet_id`, `device_id`, timestamps) from day one in Lite so existing local SQLite data can be synced to PostgreSQL without ID collisions when a merchant upgrades to Pro.
2. **Offline Conflict Prevention (Inventory & Receipt Numbers):**
   - **Inventory:** Model stock changes as an append-only **stock movement / ledger** (`+qty` / `-qty`) rather than direct `stock = stock - qty` overwrites.
   - **Receipt / Invoice Numbers:** Generate offline receipt numbers with a **device/terminal-specific prefix** (e.g., `K1-261210-001`) instead of a global sequential counter to prevent collisions across concurrent offline devices.
3. **Secure & Idempotent `uploadData` Write Path (Go Backend):**
   - PowerSync handles Postgres-to-SQLite replication, while the Go backend receives client mutations (`uploadData`).
   - Every write endpoint must enforce `tenant_id` ownership, role authorization, and **idempotency keys** so flaky mobile networks never create duplicate orders or double stock deductions.
4. **Capability-Based Feature Flags + Offline Grace Period:**
   - Gate features using capabilities (e.g., `canCloudSync`, `maxOutlets`, `canUseKitchenDisplay`) via a centralized entitlement service rather than scattered `plan == 'pro'` checks.
   - Store/cache verified entitlements locally with an **offline grace period** (e.g., 3–7 days) so Pro/Enterprise cashiers are never locked out during prolonged internet outages.
5. **Zero Server Overhead for Lite Tier:**
   - Lite must operate purely against local SQLite without initializing PowerSync sync connections or WebSockets, keeping cloud infrastructure costs strictly limited to paid Pro/Enterprise tiers.

---

## 5. Decision Log
| Date | Decision | Notes |
| --- | --- | --- |
| 2026-12-10 | Primary domain set to **F&B POS** | Initial project context established prior to feature scoping and architecture selection. |
| 2026-12-10 | Project context docs standardized in **English** | Ensures unambiguous interpretation by coding agents across sessions. |
| 2026-12-10 | Target market & form factor set to **General F&B (Dine-in & Takeaway) on Mobile-first (HP) for UMKM** | Focus on accessible, smartphone-first UX before expanding to tablet/desktop layouts. |
| 2026-12-10 | Architecture set to **Offline-first with PowerSync + PostgreSQL** and **Lite / Pro / Enterprise** feature flags | Lite runs locally without cloud sync; Pro+ enables PowerSync cloud sync; capability flags govern tier features. |
| 2026-12-10 | Backend stack set to **Custom Go (Golang) backend** + **5 architectural guardrails locked** | Go backend handles auth, PowerSync `uploadData` writes, and entitlements; tier feature matrix deferred to a future session. |
| 2026-12-10 | Architecture, `AGENTS.md`, rules, and skills adapted from `vgreen` baseline | Feature-First Clean Architecture + Riverpod + `R`-prefixed UI kit + offline-first POS rules & skills set up in `.agents/`. |
| 2026-12-10 | Design system locked (**Espresso Charcoal + Burnt Terracotta**, `Outfit` + `Inter`, `lucide_icons_flutter`, `Widgetbook`) | Warm high-contrast F&B palette avoiding clash with red Void/Error actions; `Inter` provides crisp `tabularFigures` for currency. |
| 2026-12-11 | Auth & account lifecycle locked to **Option 3 (Hybrid)** | Lite runs `local_anonymous` offline with zero server cost; upgrade to Pro claims local `tenant_id` via idempotent batch migration before enabling PowerSync. See [option-3](./accounts/option-3-hybrid-local-first-claim-on-upgrade.md). |
| 2026-12-11 | Global PRD baseline created at `docs/PRD/global-prd.md` | Consolidates product vision, locked technical/auth architecture, phased roadmap, and open scope items for future feature PRDs. |
| 2026-12-11 | Initial app theme defaulted to **Light (`ThemeMode.light`)** + Splash/Onboarding visual shell built | `themeModeProvider` wires `AppTheme.light` / `AppTheme.dark` for a future theme-switcher setting; onboarding stages include `imageAsset`-ready slots. |
| 2026-12-11 | Local database stack locked to **`Drift` + `sqlite_async` (`drift_sqlite_async`)** | Provides type-safe reactive `.watch()` streams and WAL-mode transactions in Lite while sharing PowerSync's underlying `sqlite_async` engine for Phase Pro. |
| 2026-12-12 | Auth PRD created (`docs/PRD/auth-prd.md`) & PIN security rules locked (PRDs standardized in Indonesian) | Module placed at `lib/features/auth/`; PIN/recovery hashing uses PBKDF2-HMAC-SHA256 (15,000 iterations, `Isolate.run`, constant-time compare); 5-attempt 30s cooldown persisted in SQLite; soft weak-PIN warning; atomic commit on `RecoveryKeyPage` acknowledgment; one-time Recovery Key auto-rotation on PIN reset. |
| 2026-12-12 | Phase 1 `auth` module implemented + Zero-Jank 60/120fps Flutter performance rules added | Implemented `lib/core/{error,config,database}` and `lib/features/auth/` (`41/41` tests passing); added keyboard/focus, lazy list, `RepaintBoundary`, `AnimatedBuilder(child:)`, curve-safety, and `Isolate.run` performance guardrails to `.agents/rules/` and `scaffold-feature` skill; standardized `global-prd.md` in Indonesian. |
| 2026-12-12 | POS navigation locked to **Full-Focus Register + Top-Right Hub/Settings** (no Bottom Navigation) | Post-PIN landing opens directly into the Cashier / Menu catalog (no upfront analytics dashboard); `BottomNavigationBar` omitted so `RStickyCartBar` owns the bottom thumb zone; top-right AppBar hosts 1-tap Open Bill shortcut + Hub/Settings entry for Dashboard/Reports, Menu Mgmt, Stock, Printer, Store Settings, and Lock. |
| 2026-12-12 | Menu Catalog PRD locked (`docs/PRD/catalog-prd.md`) | MVP v1 catalog uses 2-column Cashier Grid with optional local photos + monogram/icon fallback, per-item price variants, reusable Master Data modifier groups/options (`single`/`multiple`), kitchen notes, and long-press quick actions (Sold Out toggle + Add with Note). |
| 2026-12-12 | UX Writing tone locked to **Conversational & Akrab (UMKM Partner Voice)** | Buttons/badges stay concise & scannable while empty states, helpers, toasts, and confirmations use warm everyday Indonesian (`yuk`, `nih`, `sip`, `tenang`) instead of stiff machine phrasing. |
| 2026-12-12 | **Kelola Menu & Add-On** back-office UX & mock slice finalized | Confirmed per-item one-to-many variants (with quick presets & local suggestions, hiding base price when active) vs Master Data Add-On groups; `CatalogManagementPage` uses 3 solid-count underline tabs synced 1:1 with keep-alive `TabBarView`, `resizeToAvoidBottomInset: false`, `42dp` outlined search + `32dp` solid-brand category chips, and `RSwitchSize.small`. |
| 2026-12-12 | **Kelola Kategori** & `CatalogManagementPage` header polish locked | Replaced the bottom-right `+` FAB with a compact `32dp` solid `AppBar` pill (`+ Menu`, `+ Kategori`, `+ Add-On` in `48dp` touch target) and `32dp` list bottom padding; categories use drag-and-drop `ReorderableListView`, friendly counts (`Ada X menu` / `Belum ada menu`), a dismissible & auto-hiding soft info-tinted reorder hint (when `> 1` category), and `CategoryFormSheet` with `showCloseButton: false` + header-trailing delete icon so footer stays single-CTA. |
| 2026-12-12 | **Tab Add-On**, `MenuItemFormPage` & `ModifierGroupFormPage` UX polish locked | Extracted shared `CatalogInfoBanner` (info Cobalt for Category hint, brand Terracotta for Add-On bulk toggle); replaced pastel rule badges on Add-On cards with compact `~26–28dp` interactive `RBadge` options + a divider-separated natural-language rule/usage footer; updated `ModifierGroupFormPage` to 2-column brand-accented mode cards (`Pilih 1` / `Pilih Banyak`) and `"Pilihan"` copy (`+ Tambah Pilihan` below list); standardized form labels (`DETAIL MENU`, `PILIHAN ADD-ON`, `STATUS & STOK MENU`) and Terracotta `outlined` secondary actions (`Tambah Foto`, `+ Tambah Varian`, `+ Tambah Pilihan`). |

---

## 6. Next Session Resume Checkpoint

- **Implemented & Verified (`50/50` tests):**
  - Phase 0 Design System & 21 `R`-prefixed UI widgets (including sliding-pill `RSegmentedControl`, `RChipSize.compact`, `RSwitchSize.small`).
  - Core `Result`/`Failure`, `MockFlags`, `AppDatabase` (`Drift` + `sqlite_async`).
  - Phase 1 Auth Lite (`lib/features/auth/`): `local_anonymous` Store Setup, 6-Digit PIN Lock (PBKDF2-HMAC-SHA256 + persisted 5-attempt/30s cooldown), Recovery Key (`RDN-XXXX-XXXX` with auto-rotation), and Splash/Onboarding routing.
  - Phase 2 Catalog UI Slice (Mock State): `CashierAppBar` + `CashierCatalogPage` shell, `StoreHubPage` (Dark Mode + Lock), and full **Kelola Menu & Add-On** (`CatalogManagementPage` with contextual `AppBar` add pill, drag-and-drop category reordering + dismissible info hint, `CategoryFormSheet` with header-trailing delete, `MenuItemFormPage`, `ModifierGroupFormPage`).
- **Ready to Build Next (`docs/PRD/catalog-prd.md`):**
  - Slicing `CashierCatalogPage` 2-column Cashier Grid + `MenuOptionSheet` + Long-press `QuickActionSheet`, then wiring `CatalogLocalDataSource` (`Drift` SQLite tables + reactive `.watch()` streams + `MockFlags.catalog`).
- **Remaining MVP v1 Brainstorming Topics (Resume Here):**
  1. **Cart, Open Bill, Checkout & Manual Payments** (Pay-first vs Open Bill, Discounts `Rp`/`%`, PB1 Tax %, Void/Refund, Cash/Static QRIS/EDC, `<DEVICE_CODE>-YYMMDD-XXXX` receipt numbering).
  2. **Inventory (`stock_movements` Append-Only Ledger)** (`track_stock`, restock/adjustment, zero-stock behavior).
  3. **Thermal Receipt Printing & Cashier Shift** (Bluetooth ESC/POS 58mm/80mm in v1 vs deferred, optional vs mandatory Open/Close Shift).
  4. **Store Summary / Reporting** (Daily revenue, payment breakdown, top items, date filters inside Hub).
  5. **Capability Matrix & `EntitlementService`** (Finalize `Lite / Pro / Enterprise` flags once topics 1–4 are locked).
