# Testing, Dependencies & Assets

## Dependencies & Assets (`pubspec.yaml`)
- Prefer the Flutter SDK and existing packages in `pubspec.yaml` before adding new dependencies.
- Run `flutter pub get` whenever `pubspec.yaml` is modified.
- Register every added asset (images, icons, fonts) in `pubspec.yaml` and remove unused assets.

## Testing (`test/`)
- Mirror the `lib/` directory structure under `test/` with a `_test.dart` suffix (e.g., `lib/features/orders/domain/usecases/checkout_order_usecase.dart` → `test/features/orders/domain/usecases/checkout_order_usecase_test.dart`).
- Add or update unit tests for `domain/` (use cases, entities, stock ledger & receipt numbering logic) and `data/` (repositories, DTOs, ACL model mapping), and widget tests for key `presentation/` flows in `test/`.
- **Offline & Tier Testing**: Test both local SQLite/mock repository behavior and entitlement capability overrides (`Lite`, `Pro`, `Enterprise`, expired grace period).
- For Riverpod tests, use `ProviderContainer(overrides: [...])` (unit/notifier tests) and `ProviderScope(overrides: [...])` (widget tests) to mock repositories, database/sync services, or entitlements cleanly.
- Ensure all tests in `test/` pass (`flutter test`) after code changes with zero skipped or relaxed assertions.
