# Feature PRD: Lite Local Account, Store Setup & 6-Digit PIN Lock

> **Status:** Locked Scope (Phase Lite — Implementation Ready)  
> **Parent PRD:** [global-prd.md](./global-prd.md) · **Auth Reference:** [Option 3 (Hybrid)](../accounts/option-3-hybrid-local-first-claim-on-upgrade.md)  
> **Guardrails:** [offline-first-pos-guardrails.md](../../.agents/rules/offline-first-pos-guardrails.md)

---

## 1. Objective

Implement the **Phase 1 (`local_anonymous`)** account, store setup, and daily PIN lock flow for **Redneck POS Lite**. Merchants can set up their store once completely offline—with zero server calls and zero email/password friction—while persisting upgrade-ready UUIDs (`tenant_id`, `outlet_id`, `device_id`) for future Pro cloud migration.

---

## 2. Locked Product Decisions

| Topic | Decision | Rationale |
| --- | --- | --- |
| **Account Mode** | `local_anonymous` (Hybrid Option 3 — Phase 1) | Zero server cost (`$0`) and instant offline start; upgradeable to Pro later via `register-and-claim`. |
| **Staff Scope in Lite v1** | **1 Owner Profile only** | Matches target UMKM / warung kecil where the owner manages sales and bookkeeping directly. Multi-staff PINs deferred. |
| **PIN Format** | **6-digit numeric PIN** (with 1x confirmation during setup) | Strong enough for POS lock while remaining fast on `RNumpad`. |
| **Store & Outlet Fields** | **Store Name** required; Outlet defaults to `"Outlet Utama"`; `device_code` defaults to `"K1"` | Keeps onboarding ultra-fast while supporting `<DEVICE_CODE>-YYMMDD-XXXX` offline receipt numbering. |
| **PIN Recovery** | **One-time Local Recovery Key** (e.g., `RDN-XXXX-XXXX`) | Enables offline PIN reset when no email/cloud account exists. |
| **Pro Login Entry** | **Hidden** on setup/onboarding during Phase Lite | Avoids dead-end "coming soon" buttons on first launch; subtle tier info will live inside Settings instead. |
| **Logout / Lock Behavior** | Returns to **PIN Lock** without deleting local data | Protects the POS between sessions; wiping local data requires an explicit Settings reset flow. |

---

## 3. Navigation & State Machine

```mermaid
flowchart TD
    A[SplashPage: Check Local Store State] --> B{Store & Owner PIN Configured?}
    B -->|No: First Install| C[OnboardingPage]
    C --> D[StoreSetupPage: Store Name]
    D --> E[CreatePinPage: 6-Digit PIN + Confirm]
    E --> F[RecoveryKeyPage: Show & Confirm Saved]
    F --> G[POS Home / Cashier]

    B -->|Yes: local_anonymous| H[PinLockPage: Display Store Name + 6-Digit PIN]
    H -->|PIN Valid| G
    H -->|Forgot PIN| I[PinRecoveryPage: Verify Recovery Key]
    I -->|Valid Key| E2[Reset 6-Digit PIN]
    E2 --> G

    G -->|Lock / Logout| H
```

### Key Rules
- **One-Time Setup:** `OnboardingPage` → `StoreSetupPage` → `CreatePinPage` → `RecoveryKeyPage` runs **only once** per fresh install.
- **Subsequent Launches:** `SplashPage` skips onboarding/setup and routes directly to `PinLockPage`.
- **PIN Lock Identity:** `PinLockPage` displays the saved **Store Name** and **Owner** label automatically—the user never re-types their store name on launch or lock.

---

## 4. Screen Specifications & `R`-Kit Mapping

### 4.1 `StoreSetupPage`
- **Inputs:**
  - `Store Name` (`RTextField`, required, trimmed, non-empty validation; e.g., *"Kedai Kopi Senja"*).
  - Optional collapsible/secondary field or automatic default for `Outlet Name` (`"Outlet Utama"`).
- **Action:** Primary `RButton` (`"Lanjut Buat PIN"`) → proceeds to `CreatePinPage`.

### 4.2 `CreatePinPage` (2-Step PIN Entry)
- **Step 1:** *"Buat PIN Pemilik (6 Digit)"* with 6-dot masked indicator + `RNumpad` in the bottom thumb-zone.
- **Step 2:** *"Konfirmasi PIN Pemilik"* — re-enter the 6 digits.
  - On mismatch: gentle shake/inline error + `RToast` warning, clears confirmation input to retry.
  - On match: generates client UUIDs + Recovery Key, persists salted hashes locally, and advances to `RecoveryKeyPage`.

### 4.3 `RecoveryKeyPage`
- Displays the generated **Local Recovery Key** (e.g., `RDN-4K9P-7M2X`, avoiding ambiguous `0/O/1/I/L` characters) inside a high-contrast `RCard`.
- Includes a **"Salin Kode"** action (copies to clipboard + `RToast` feedback).
- Requires checking `RCheckbox` (*"Saya sudah mencatat atau menyimpan kode pemulihan ini"*) before enabling the primary `RButton` (`"Masuk ke Kasir"`).

### 4.4 `PinLockPage`
- **Header:** Saved **Store Name** (`Outfit` bold) + `RBadge` (`"Mode Lite • Lokal"` / `"Owner"`).
- **Body:** 6-dot PIN indicator + `RNumpad` (`48dp+` targets).
- **Verification:** Auto-submits on the 6th digit (or confirms immediately) against local `pin_hash`.
- **Brute-Force Guard:** After 5 consecutive wrong PIN attempts, apply a brief local cooldown (e.g., 30 seconds) with a clear countdown message.
- **Footer Link:** Subtle text action `"Lupa PIN?"` → navigates to `PinRecoveryPage`.

### 4.5 `PinRecoveryPage`
- Input `RTextField` for Recovery Key (case-insensitive, auto-trimmed/normalized).
- Verifies against `recovery_key_hash`. If valid, transitions to a **"Buat PIN Baru (6 Digit)"** flow (2-step PIN + confirm), updates `pin_hash` + `updated_at`, and enters POS Home.

---

## 5. Data & Security Requirements

### Local Persistence Entities (Upgrade-Ready UUIDs)
- **Tenant / Store Profile:**
  - `tenant_id` (UUID v4/v7, primary key)
  - `store_name` (TEXT, required)
  - `plan_tier` (`'lite'`), `auth_state` (`'local_anonymous'`)
  - `created_at`, `updated_at` (UTC ISO-8601)
- **Outlet & Device Profile:**
  - `outlet_id` (UUID), `tenant_id` (UUID), `outlet_name` (default `'Outlet Utama'`)
  - `device_id` (UUID), `device_code` (default `'K1'`)
- **Owner / Local Staff Profile:**
  - `id` (UUID), `tenant_id` (UUID), `outlet_id` (UUID)
  - `name` (default `'Owner'`), `role` (`'owner'`)
  - `pin_hash` (salted cryptographic hash, **never** plain-text PIN)
  - `pin_salt` (random per-record salt)
  - `recovery_key_hash` (salted hash of normalized Recovery Key, **never** plain-text)
  - `recovery_key_salt` (random per-record salt)

### Clean Architecture & Testing Notes
- Follow `lib/features/<feature>/` (`domain` → `data` → `presentation`) with `MockFlags` switching (`MockDataSource` + `LocalDataSource`).
- `domain/` must remain pure Dart (PIN/recovery validation, hashing abstraction, `Result<T>`/`Failure`).
- Mirror unit tests for PIN creation/mismatch, Recovery Key verification, cooldown behavior, and widget tests for all 4 flows under `test/`.

---

## 6. Out of Scope (Deferred)

- Email + password login/registration & Pro `register-and-claim` migration (Phase Pro).
- Multi-staff accounts & Role-Based Access Control (RBAC) switcher (Phase Pro / Enterprise).
- Settings page "Reset Local Device Data" & "Upgrade to Pro" screens (separate feature PRDs).
