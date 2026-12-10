---
name: tier-capability-gating
description: >-
  Define, resolve, and enforce capability-based feature flags (Lite, Pro,
  Enterprise) in redneck_pos with offline grace-period support. Use when gating
  a feature by subscription tier or updating entitlement rules.
---

# Tier Capability Gating (Lite / Pro / Enterprise)

Gate features by explicit **capabilities** through a centralized entitlement layer (`lib/core/entitlements/`), never via scattered `plan == 'pro'` checks.

## Core Principles
- **Capabilities over Plan Names**: UI and UseCases ask *"can the merchant do X?"* (e.g., `canCloudSync`, `canUseMultiOutlet`, `canUseKitchenDisplay`, `maxDevices`), not *"is the plan Pro?"*.
- **Offline Grace Period**: Pro/Enterprise entitlements verified from the Go backend must be cached locally with a valid-until timestamp / grace window (e.g., 3–7 days) so offline cashiers are never locked out mid-shift.
- **Zero Overhead for Lite**: When `canCloudSync` is `false`, PowerSync sync workers/sockets must stay disabled.

## Step-by-Step Procedure

### 1. Define the Capability Key (`lib/core/entitlements/`)
- Add the new capability property to the immutable `Entitlements` / `TierCapabilities` domain object (e.g., `bool get canUseOpenBillSplit` or `int get maxOutlets`).
- Define explicit default mappings for `Lite`, `Pro`, and `Enterprise` fallback presets (used locally when offline/unsubscribed).

### 2. Enforce in Domain / Application Layer (Not Just UI)
- If a restricted action can be triggered programmatically (e.g., enabling cloud sync, adding a second outlet), validate the capability inside the `UseCase` or `Notifier` and return a typed `Failure` (e.g., `EntitlementFailure`) if disallowed.
- Never rely purely on hiding a button in the UI for critical business boundaries.

### 3. Gate Cleanly in Presentation (`R` UI Kit & Non-Blocking Prompts)
- Watch the capability provider (`entitlementsProvider`) in widgets where tier options appear.
- When a capability is locked for the current tier, render a clear, calm upgrade indicator (`RBadge` / upgrade prompt sheet) instead of crashing or showing broken empty states.

### 4. Test All Tier States & Verify
- Write unit and widget tests using `ProviderContainer` / `ProviderScope` overrides covering:
  - `Lite` (feature gated, zero sync initialization)
  - `Pro` / `Enterprise` (feature unlocked)
  - Cached Pro entitlement within offline grace period (still unlocked offline)
  - Expired offline grace period (gracefully falls back / prompts re-verification without losing local data)
- Run:
  ```bash
  dart format .
  flutter analyze
  flutter test
  ```
