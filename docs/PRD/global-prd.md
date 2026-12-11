# Redneck POS — Global Product Requirements Document (PRD)

> **Status:** Living Baseline Document (v0.1)  
> **Last Updated:** 2026-12-11  
> **Primary References:** [PROJECT_CONTEXT.md](../PROJECT_CONTEXT.md) · [Auth Options](../accounts/option-3-hybrid-local-first-claim-on-upgrade.md) · [Offline-First Guardrails](../../.agents/rules/offline-first-pos-guardrails.md)

---

## 1. Executive Summary & Product Vision

**Redneck POS** (`redneck_pos`) is a **mobile-first, offline-first Point of Sale (POS)** application built with Flutter for **Food & Beverage (F&B) UMKM (MSMEs)** in Indonesia.

Many UMKM operators start on a single smartphone with unstable or no internet connectivity and cannot afford recurring cloud fees on day one. Redneck POS solves this by letting merchants start **100% locally for free (Lite tier)** with zero server dependency, then seamlessly graduate to **cloud sync, multi-device operations, and multi-outlet management (Pro / Enterprise)** without losing menu data or sales history.

### Core Product Pillars
1. **Mobile-First Ergonomics:** Designed primarily for smartphones (thumb-zone checkout, fast single-handed navigation), while remaining responsive-ready for tablets and desktops.
2. **True Offline-First Reliability:** Every checkout, open bill, receipt print, and stock deduction runs directly against local SQLite inside atomic transactions—never blocked by network availability.
3. **Zero-Cost Lite Entry, Seamless Pro Upgrade:** Lite runs purely locally (`$0` cloud overhead) while storing UUID-based, multi-tenant-ready records so upgrading to Pro migrates existing history cleanly into PostgreSQL + PowerSync.

---

## 2. Target Market & User Personas

### Primary Market
- **General F&B UMKM:** Cafés, coffee shops, warungs, bakeries, street-food stalls, and casual dining restaurants supporting **Dine-in** and **Takeaway** workflows.

### Target Roles *(Exact RBAC matrix TBD)*
| Role | Primary Responsibilities | Typical Device Usage |
| --- | --- | --- |
| **Owner** | Store setup, menu & pricing, staff management, financial reports, tier upgrade | Own smartphone / tablet (on-site or remote in Pro+) |
| **Manager** | Shift supervision, void/refund/discount PIN approvals, stock adjustments | Shared POS phone/tablet |
| **Cashier** | Open/close register shift, order entry, checkout, payment recording, receipt printing | Primary POS smartphone/tablet |
| **Waiter / Server** *(Pro/Enterprise)* | Table selection, Dine-in order taking, sending tickets to kitchen | Mobile device (synced via PowerSync) |
| **Kitchen / Bar Staff** *(Pro/Enterprise)* | Viewing incoming orders / printed kitchen tickets, marking prep status | Kitchen printer or KDS device |

---

## 3. Tiering & Monetization Model

Redneck POS uses **capability-based feature flags** (resolved by a centralized `EntitlementService` with an offline grace period of 3–7 days for paid plans), never scattered `plan == 'pro'` string checks.

| Dimension | **Lite** (Local-Only) | **Pro** (Cloud-Synced) | **Enterprise** (Multi-Outlet) |
| --- | --- | --- | --- |
| **Connectivity Model** | 100% Local SQLite (Zero server calls) | Offline-first + PowerSync Cloud Sync | Offline-first + PowerSync Cloud Sync |
| **Devices per Outlet** | 1 Device *(TBC)* | Multiple devices (Cashier + Waiter/Owner) | Multiple devices across outlets |
| **Outlets** | 1 Outlet | 1 Outlet *(TBC)* | Multi-Outlet |
| **Auth Onboarding** | Store Name + Owner PIN (No email required) | Email + Password (or upgraded from Lite) | Email + Password + Central RBAC |
| **Detailed Feature Matrix** | *[TBD — Next Session]* | *[TBD — Next Session]* | *[TBD — Next Session]* |

---

## 4. Authentication & Account Lifecycle *(Locked: Option 3 — Hybrid)*

Full specification: [option-3-hybrid-local-first-claim-on-upgrade.md](../accounts/option-3-hybrid-local-first-claim-on-upgrade.md)

### Two-Layer Authentication
1. **Layer 1 — Tenant / Device Identity:**
   - **`local_anonymous` (Lite):** Instant offline onboarding using Store Name + Owner PIN + generated **Local Recovery Key** (no email/password, no server calls).
   - **`cloud_linked_lite` (Optional):** Merchant optionally links Email + Password for email-based PIN recovery while keeping PowerSync disabled.
   - **`cloud_synced` (Pro / Enterprise):** Authenticated via Custom Go Backend (`JWT` + `Refresh Token` + signed `Entitlement`) with PowerSync enabled.
2. **Layer 2 — Daily Staff / Cashier Lock (All Tiers):**
   - 100% offline **4–6 digit Staff PIN** lock screen for opening shifts, switching cashiers mid-day, and Manager PIN overrides (void/refund/discount).
   - Expired JWTs during an offline outage **must never** lock cashiers out of the POS UI while within the offline grace period.

### Lite → Pro Upgrade Migration
- Upgrading triggers **one-time account registration & local tenant claim** against the Go backend, preserving the client-generated `tenant_id` UUID.
- Historical SQLite records (catalog, staff, stock ledger, orders, payments) are uploaded via an **idempotent, resumable batch migration endpoint** before initializing PowerSync—preventing unbounded `ps_crud` queue growth during Lite usage.

---

## 5. Functional Modules & Scope Status

> Items marked **`[Locked]`** are architectural/product baselines. Items marked **`[TBD]`** will be scoped into MVP v1 vs Pro/Enterprise in upcoming feature-scoping sessions.

### 5.1 Onboarding, Auth & Shift Management
- **`[Locked]`** Hybrid onboarding (`local_anonymous` & `cloud_synced`), Local Recovery Key, Two-Layer Staff PIN lock.
- **`[TBD]`** Cashier shift management (open/close register float, cash-in/cash-out, expected vs actual cash reconciliation).

### 5.2 Menu Catalog
- **`[TBD]`** Categories, item pricing, active/availability toggles.
- **`[TBD]`** Variants (e.g., Hot/Ice, S/M/L), modifiers/add-ons (e.g., extra shot, toppings), and per-item kitchen notes (*less sugar*, *no ice*).

### 5.3 Order Taking, Cart & Checkout
- **`[Locked]`** General F&B format supporting **Dine-in** and **Takeaway**.
- **`[TBD]`** Payment flow flexibility: **Pay-first** (counter/quick service) vs **Pay-later / Open Bill** (table service).
- **`[TBD]`** Cart adjustments: item/order discounts (`Rp` / `%`), tax (e.g., PB1) & service charge configuration, hold/recall orders, role-gated void/refund.
- **`[TBD]`** Optional delivery channel tagging (GrabFood / GoFood / ShopeeFood).

### 5.4 Floor & Kitchen Operations
- **`[TBD]`** Table status management (Available, Occupied, Open Bill) for Dine-in.
- **`[TBD]`** Kitchen / bar ticket printing vs Kitchen Display System (KDS) for Pro/Enterprise.

### 5.5 Payments & Hardware
- **`[TBD]`** Manual tender recording (Cash with quick-tender & change calculation, Static QRIS, EDC/Bank Transfer).
- **`[TBD]`** Dynamic QRIS / Payment Gateway integration (likely Pro/Enterprise).
- **`[TBD]`** Thermal printer support (Bluetooth / USB / LAN ESC/POS) for customer receipts & kitchen tickets, plus RJ11 cash drawer kick.

### 5.6 Inventory & Stock Ledger
- **`[Locked]`** Append-only **stock movement ledger** (`+qty` / `-qty` with reason & reference ID)—direct `stock = stock - qty` overwrites are forbidden.
- **`[TBD]`** Simple per-menu stock count (MVP) vs ingredient-level Bill of Materials (BOM / recipe deduction).

### 5.7 Reporting & Analytics
- **`[TBD]`** Daily sales summary, payment method breakdown, top-selling items, shift reports, and COGS / gross margin (Pro/Enterprise).

---

## 6. Design System & UX Requirements *(Locked)*

Established in `lib/core/theme/` and `lib/shared/widgets/` (21 `R`-prefixed reusable widgets + Widgetbook stories):
- **Color Palette:** Warm Alabaster (`#FAF8F5`) surface, Espresso Charcoal (`#1C1917`) primary dark, Burnt Terracotta (`#D94E28`) primary CTA accent.
- **Semantic F&B Accents:** Paid Emerald (`#059669`), Open Bill Amber (`#D97706`), Dine-in Blue (`#2563EB`), Takeaway Teal (`#0D9488`), Void/Error Crimson (`#DC2626`).
- **Typography:** `Outfit` for headings/display, `Inter` for UI/body with `tabularFigures` enforced for all currency and quantity figures (`RMoneyText`), `lucide_icons_flutter` for icons.
- **Mobile Cashier Ergonomics:** Sticky bottom checkout bar (`RStickyCartBar`), large tap targets (`RNumpad`, `RQuantityStepper`), bottom sheets (`RBottomSheet`) and dialogs (`RConfirmDialog`) for fast thumb-zone operation.

---

## 7. Technical Architecture & Non-Negotiable Guardrails *(Locked)*

- **Frontend Stack:** Flutter (Dart `^3.14.0`), `flutter_riverpod` (`Notifier`, `AsyncNotifier`, `StreamNotifier`), Feature-First Clean Architecture (`domain`, `data`, `presentation`), `Result<T>` / `Failure` error boundaries.
- **Data & Sync Stack:** Local SQLite + **PowerSync** + **PostgreSQL** + **Custom Go (Golang) Backend**.
- **7 Guardrails (from [offline-first-pos-guardrails.md](../../.agents/rules/offline-first-pos-guardrails.md)):**
  1. **Local SQLite as Primary Source of Truth:** POS reads/writes never block on network calls.
  2. **Upgradeable Schema from Day 1:** Client-generated UUID primary keys + `tenant_id`, `outlet_id`, `device_id`, `created_at`, `updated_at` on every syncable table even in Lite.
  3. **Offline Conflict Prevention:** Append-only stock ledger + per-device receipt prefix (`<DEVICE_CODE>-YYMMDD-XXXX`).
  4. **Atomic Local Transactions:** Checkout, payment, stock movement, and open-bill updates execute in one atomic DB transaction.
  5. **Secure & Idempotent Go `uploadData`:** Server-side `tenant_id`/RBAC validation + `idempotency_key` on all writes and Lite-to-Pro batch migrations.
  6. **Capability-Based Flags + Offline Grace Period:** Centralized `EntitlementService` with 3–7 day offline grace for paid plans.
  7. **Zero Server Overhead for Lite:** `canCloudSync == false` never initializes PowerSync or WebSockets.

---

## 8. High-Level Phased Roadmap

| Phase | Focus | Key Deliverables |
| --- | --- | --- |
| **Phase 0: UI & Guardrails** *(Done)* | Design system & engineering rules | Theme tokens, 21 `R`-prefixed shared widgets, Widgetbook, architecture rules & skills |
| **Phase 1: Core Foundation** *(Next)* | App skeleton before feature modules | Core `Result`/`Failure`, routing shell, local SQLite schema, `EntitlementService`, Hybrid `local_anonymous` auth + Staff PIN |
| **Phase 2: MVP v1 (Lite Offline POS)** | Daily single-device F&B operations | Menu catalog, Dine-in/Takeaway cart & checkout, manual tenders, receipt printing, basic local reports, stock ledger |
| **Phase 3: Pro Cloud & Sync** | Go backend + PowerSync rollout | Go auth/entitlements/`uploadData`, `register-and-claim` batch migration, multi-device sync, waiter/kitchen sync, remote owner reports |
| **Phase 4: Enterprise & Scale** | Multi-outlet & advanced F&B | Multi-outlet management, full RBAC matrix, KDS, BOM recipe inventory, dynamic payment integrations |

---

## 9. Open Decisions (Next Brainstorming Agenda)

1. **MVP v1 Exact Feature Scope:** Confirm what is strictly in Phase 2 (Lite MVP) vs deferred to Phase 3/4.
2. **Lite / Pro / Enterprise Capability Matrix:** Finalize capability flags (`maxDevices`, `maxOutlets`, `canCloudSync`, `canUseOpenBills`, `canUseKitchenPrint`, etc.).
3. **Order & Payment Flow:** Decide whether MVP v1 supports both Pay-first and Pay-later/Open Bill from day one, and finalize tax (PB1), service charge, and discount rules.
4. **Menu Structure:** Decide variant & modifier depth for MVP v1.
5. **Hardware & Payments:** Confirm ESC/POS thermal printer scope (Bluetooth first?) and manual tender list for MVP v1.
