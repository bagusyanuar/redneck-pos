# Redneck POS — Roadmap & Current Checkpoint

> **Always-Read Startup Doc:** Snapshot of current progress, open brainstorming scope, and next steps (kept lean by overwriting state).  
> **Related Docs:** [DECISIONS.md](./DECISIONS.md) (on-demand decision log) · [global-prd.md](./PRD/global-prd.md) · Code structure via `graphify-out/`

---

## 1. Current Stage
- **Project:** `redneck_pos` — Mobile-first, offline-first **F&B POS** (Dine-in & Takeaway) for UMKM (`Lite / Pro / Enterprise`).
- **Stage:** Phase 0 (Design System & UI Kit) & Phase 1 (Core + Auth Lite) verified; Phase 2 **Catalog UI Mock Slice** (1-col Horizontal Cashier Catalog, Option/Quick-Action/Cart Preview sheets, refined Back-Office Management with `MenuManageQuickActionSheet`, Menu Paket mock slice, 2–4 group `VariantCombinationSheet`, `RButtonVariant.accent` Deep Teal, & `RupiahInputFormatter`) verified (`66/66` tests). Ready to wire Drift SQLite `CatalogLocalDataSource` (including slot-ready Menu Paket schema) and author Checkout/Inventory PRDs.

---

## 2. Implemented & Verified Baseline
- **Phase 0 — UI Kit & Core:** `21` `R`-prefixed shared widgets (`lib/shared/widgets/` + `widgetbook/`), `Result`/`Failure`, `MockFlags`, `RupiahInputFormatter`, `AppDatabase` (`Drift` + `sqlite_async`).
- **Phase 1 — Auth Lite (`lib/features/auth/`, `lib/features/onboarding/`):** Splash/Onboarding routing, `local_anonymous` Store Setup, 6-Digit PIN Lock (PBKDF2-HMAC-SHA256 + persisted 5-attempt/30s cooldown), Recovery Key (`RDN-XXXX-XXXX` with auto-rotation).
- **Phase 2 — Catalog UI Mock Slice (`lib/features/catalog/`):** `CashierAppBar`, `CashierCatalogPage` (1-col horizontal mobile / adaptive 2–3 col tablet, search/category chips + virtual `Paket` chip, `MenuOptionSheet`, `CashierQuickActionSheet`, `CartPreviewSheet`, `RStickyCartBar`), `StoreHubPage`, `CatalogManagementPage` (`Menu`, `Kategori` drag-and-drop, `Add-On`), `MenuManageQuickActionSheet`, `CategoryFormSheet`, `MenuItemFormPage` (edit/duplicate, Menu Satuan | Menu Paket toggle, `BundleComponentPickerSheet`, `VariantCombinationSheet`), `ModifierGroupFormPage`.

---

## 3. MVP v1 Scope & Brainstorming Status

### Locked (`[x]`)
- [x] **Domain & Form Factor:** General F&B (Dine-in & Takeaway), Smartphone-first (adaptive Tablet/Desktop).
- [x] **Offline & Tiering Strategy:** Offline-first SQLite (`Drift` + `sqlite_async`) across all tiers; `Lite` (`$0` server cost) vs `Pro/Enterprise` (PowerSync + PostgreSQL + Go backend); Hybrid Option 3 Auth.
- [x] **POS Shell & Catalog:** Full-Focus Register landing post-PIN (no BottomNav, `RStickyCartBar` in thumb zone, top-right Open Bill + Hub/Settings); Menu Catalog spec locked in [catalog-prd.md](./PRD/catalog-prd.md).
- [x] **Cart, Open Bill, Checkout & Manual Payments:** Hybrid Pay-first + Open Bill, `Dine-in` / `Takeaway` (+ `Pesanan Online` sub-channel with hybrid pricing), manual `Tunai` & `QRIS` (+ v1 `"Bayar Campur"` & optional local static QRIS), bill-level `Rp`/`%` discounts, PB1/service deferred, full-bill void (dialog + reason; PIN gate in Pro+), `<DEVICE_CODE>-YYMMDD-XXXX` receipts.

### Open Brainstorming Topics (`[ ]`)
1. [ ] **Inventory (`stock_movements` Ledger):** `track_stock` per item, restock/adjustment flow, zero-stock behavior (vs ingredient BOM in Pro/Enterprise).
2. [ ] **Thermal Printer & Cashier Shift:** Bluetooth/USB/LAN ESC/POS (58mm/80mm) & kitchen ticket scope in v1; cash drawer pulse; optional vs mandatory Open/Close Shift.
3. [ ] **Store Summary / Reporting (in Hub):** Daily revenue, payment breakdown, top items, date filters (COGS/margin in Pro/Enterprise).
4. [ ] **Capability Matrix & `EntitlementService`:** Finalize `Lite / Pro / Enterprise` flags + 3–7 day offline grace period once topics 1–3 are locked.
5. [ ] **Multi-Outlet & RBAC *(Pro/Enterprise)*:** Exact permission matrix for Owner, Manager, Cashier, Server/Waiter, Kitchen (including Owner/Manager PIN gate for voids/refunds).

---

## 4. Next Action Checkpoint
- **Next Code Build ([catalog-prd.md](./PRD/catalog-prd.md)):** Wire `CatalogLocalDataSource` (`Drift` SQLite tables + reactive `.watch()` streams + `MockFlags.catalog`) and migrate `CashierCatalogPage` / `CatalogManagementPage` off mock-only state.
- **Next Brainstorming:** Start with Topic 1 (**Inventory (`stock_movements` Ledger)**) and record locked choices in [DECISIONS.md](./DECISIONS.md).
