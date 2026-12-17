---
name: feature-testing
description: >-
  Write and run unit and widget tests for a feature in redneck_pos across
  domain, data, and presentation layers using ProviderContainer, ProviderScope
  overrides, stream stubs, and entitlement overrides. Use when adding tests for
  a feature or verifying UI states.
---

# Feature Testing

Write comprehensive unit and widget tests for a feature under `test/features/<feature_name>/`, mirroring `lib/features/<feature_name>/`.

## Step-by-Step Procedure

### 1. Domain Layer Unit Tests
- Location: `test/features/<feature>/domain/usecases/<usecase>_test.dart`
- Fake or mock `<Feature>Repository` (implementing the `abstract interface class`).
- Verify:
  - Happy path returning expected `Success<T>` / entity.
  - Validation, entitlement denial, and repository `Err<T>` failure edge cases.
  - POS invariants where relevant (e.g., append-only stock movement entries, device-prefixed receipt numbers, atomic multi-step flow).

### 2. Data Layer Unit Tests
- Location:
  - `test/features/<feature>/data/models/<model>_test.dart`
  - `test/features/<feature>/data/mappers/<entity>_mapper_test.dart`
  - `test/features/<feature>/data/repositories/<feature>_repository_impl_test.dart`
- Verify:
  - `Model.fromMap` / `toMap` and `fromJson` / `toJson` (SQLite row & Go API payload parsing, null safety).
  - `Mapper.toEntity()` (ACL field translation, UTC timestamps, safe defaults, enum conversions).
  - `RepositoryImpl` returning `Success` / expected `Stream` emissions when the data source succeeds, and typed `Failure` when it throws.

### 3. Presentation Layer Tests (Riverpod + Widget)
- **Notifier / Provider tests** (`test/features/<feature>/presentation/providers/<feature>_notifier_test.dart`):
  - Use `ProviderContainer(overrides: [...])` and `addTearDown(container.dispose)`.
  - Verify initial, loading, data, stream updates, and error states.
- **Widget tests** (`test/features/<feature>/presentation/pages/<feature>_page_test.dart`):
  - Wrap `<Feature>Page` in `ProviderScope(overrides: [...])` + `MaterialApp`.
  - Verify **loading**, **data**, **empty**, and **error** UI states, mobile viewport overflow safety, and key cashier interactions (taps, quantity changes, bottom sheet modifiers, entitlement lock badges).
  - For screens with repeating ambient animations (`AnimationController.repeat()`), drive transitions deterministically with `tester.pump(Duration(...))` instead of `pumpAndSettle()` to avoid animation-settlement timeouts.
  - When a test interaction triggers `RToast`, remember it renders a top-aligned `OverlayEntry` for ~4 seconds that can intercept subsequent taps near the top of the viewport; run `await tester.pump(const Duration(seconds: 4)); await tester.pumpAndSettle();` before tapping top-area controls again or ending the test.
  - When switching `MaterialApp.theme` between `AppTheme.light` and `AppTheme.dark` mid-test, call `await tester.pumpAndSettle()` so `AnimatedTheme` finishes transitioning before asserting colors.

### 4. Execute & Verify
Run:
```bash
dart format .
flutter analyze
flutter test test/features/<feature>/
flutter test
```
Ensure all tests pass with zero skipped or relaxed assertions.
