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
> *Note: Detailed feature breakdown across **Lite / Pro / Enterprise** tiers and MVP v1 scoping will be brainstormed in a future session.*
- [ ] **Menu Catalog:** Categories, variants (Hot/Ice, S/M/L), modifiers/add-ons, per-item kitchen notes (*less sugar*, *no ice*).
- [ ] **Checkout & Billing:** Fast cart management, item/order discounts (fixed/%), tax (e.g., PB1) & service charge, hold/recall orders, role-gated void/refund.
- [ ] **Kitchen & Floor Operations:** Kitchen Display System (KDS) or kitchen/bar ticket printing, table status management, cashier shift management (open/close register, cash reconciliation).
- [ ] **Inventory & Recipes:** Simple menu item stock counts vs ingredient-level BOM (Bill of Materials / recipe deduction).
- [ ] **Reporting:** Daily sales summary, payment method breakdown, top-selling items, COGS/gross margin.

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
