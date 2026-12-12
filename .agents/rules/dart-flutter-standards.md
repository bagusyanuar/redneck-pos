# Dart, Flutter & Clean Architecture Standards

## Architecture & Folder Structure (`lib/`)
Follow **Feature-First Clean Architecture** with strict layer boundaries tailored for an offline-first POS:

```text
lib/
├── main.dart                    # Minimal entry point (ProviderScope, theme, root router)
├── core/                        # App-wide infrastructure (no feature-specific UI)
│   ├── config/                  # MockFlags, environment config
│   ├── database/                # Local SQLite / PowerSync schema & DB lifecycle
│   ├── sync/                    # PowerSync BackendConnector & sync status providers
│   ├── entitlements/            # Capability-based feature flag resolver (Lite/Pro/Enterprise)
│   ├── network/                 # Dio HTTP client, auth interceptor, API error mapper (Go backend)
│   ├── hardware/                # Thermal printer (ESC/POS) & device services
│   ├── error/                   # Failure, exceptions, Result<T>
│   └── theme/                   # ColorScheme, TextTheme, POS spacing/radius tokens
├── shared/                      # Reusable pure UI widgets (`R`-prefixed) shared across features
│   └── widgets/
└── features/
    └── <feature_name>/
        ├── domain/              # Pure Dart only (NO Flutter, Riverpod, Dio, or PowerSync imports)
        │   ├── entities/        # Core business models
        │   ├── repositories/    # Abstract repository interfaces (Future<Result<T>> & Stream<T>)
        │   └── usecases/        # Business logic, validation, and atomic multi-repo orchestration
        ├── data/
        │   ├── datasources/     # Local SQLite/PowerSync, Remote Go API, and Mock data sources
        │   ├── models/          # Pure DTOs matching SQLite rows or Go backend JSON
        │   ├── mappers/         # Anti-Corruption Layer (ACL): Model <-> Domain Entity
        │   └── repositories/    # Concrete implementations mapping exceptions to Failure/Result
        └── presentation/
            ├── pages/           # Thin screen-level orchestrators (`*_page.dart`)
            ├── widgets/         # Feature-specific UI sections & components (`*_section.dart`)
            └── providers/       # Riverpod providers & Notifier/AsyncNotifier/StreamNotifier classes
```

### Dependency & Layer Rules
- **Dependency direction**: `presentation` → `domain` ← `data`.
- `domain/` must be **pure Dart** — never import `package:flutter/...`, `package:material_ui/...`, `flutter_riverpod`, `powersync`, `dio`, `data/`, or `presentation/` inside `domain/`.
- In `presentation/`, `shared/`, and `core/theme/`, import `package:material_ui/material_ui.dart` (not `package:flutter/material.dart`).
- **Pragmatic UseCase**: Create a `UseCase` class whenever there is business logic, validation, entitlement checking, or multi-repository / atomic transactional orchestration (mandatory for checkout, open-bill settlement, void/refund, and stock adjustments). Simple read pass-throughs may call the `domain` repository interface directly.
- **Anti-Corruption Layer (ACL)**: Keep `data/models/` as pure DTOs matching local DB rows or Go backend JSON, and isolate all field-name translations (`snake_case` → `camelCase`), default fallbacks, and type/enum conversions inside `data/mappers/`. Schema or API payload changes must only affect `models/` and `mappers/`, never `domain/` or `presentation/`.
- Map data-layer and SQLite/network exceptions into typed `Failure` / `Result` objects at the repository boundary rather than leaking raw exceptions to the UI.

## State Management & DI (Riverpod)
- Use `flutter_riverpod` (`Notifier`, `AsyncNotifier`, `StreamNotifier`, and `AsyncValue`) for feature state and dependency injection (`DataSource` → `Repository` → `UseCase` → `Notifier`).
- Prefer reactive `Stream` methods on repositories (`watch*`) backed by local SQLite/PowerSync queries for live POS screens (catalog, active orders, open bills, kitchen queue).
- Use `ref.watch` inside `build()` to reactively rebuild UI, and `ref.read` inside event callbacks/handlers.
- Handle `AsyncValue` states (`loading`, `data`, `error`) explicitly in the UI.
- Keep `setState` strictly for ephemeral, widget-local UI state (e.g., tab index, local search expansion), never for shared, persisted, or async business state.

## Naming Conventions
- **Effective Dart Basics**:
  - Directories & files: `snake_case.dart`
  - Classes / Enums / Typedefs / Extensions: `PascalCase`
  - Variables / Functions / Parameters / Constants: `lowerCamelCase` (avoid `SCREAMING_CAPS`)
- **Clean Architecture & Riverpod Naming** (`features/<feature_name>/`):
  - **Domain Entity**: `<name>.dart` → `class <Name>` (no `Entity` suffix, e.g., `order.dart` → `Order`)
  - **Domain Repository Interface**: `<feature>_repository.dart` → `abstract interface class <Feature>Repository`
  - **Domain UseCase**: `<verb>_<noun>_usecase.dart` → `class <Verb><Noun>UseCase` (e.g., `checkout_order_usecase.dart` → `CheckoutOrderUseCase`)
  - **Data Model / DTO**: `<name>_model.dart` → `class <Name>Model`
  - **Data Mapper (ACL)**: `<name>_mapper.dart` → `extension <Name>Mapper on <Name>Model` (or `abstract final class <Name>Mapper`)
  - **Data Source**: `<feature>_local_datasource.dart`, `<feature>_remote_datasource.dart`, `<feature>_mock_datasource.dart` (switched via `lib/core/config/mock_flags.dart` during UI prototyping)
  - **Data Repository Impl**: `<feature>_repository_impl.dart` → `class <Feature>RepositoryImpl implements <Feature>Repository`
  - **Presentation Page**: `<name>_page.dart` → `class <Name>Page` (use `Page` consistently; do not mix `Screen` or `View`)
  - **Presentation Section / Widget**: `<name>_section.dart` → `class <Name>Section` for page sections; `<descriptive_name>.dart` → `class <DescriptiveName>` for smaller widgets/list items (e.g., `cart_summary_bar.dart` → `CartSummaryBar`)
  - **Shared Redneck UI Kit (`lib/shared/widgets/`)**: `r_<name>.dart` → `class R<Name>` using the `R` prefix (for **Redneck**) on general-purpose UI components to avoid Material name collisions (e.g., `r_button.dart` → `RButton`, `r_text_field.dart` → `RTextField`, `r_card.dart` → `RCard`, `r_badge.dart` → `RBadge`, `r_chip.dart` → `RChip`, `r_bottom_sheet.dart` → `RBottomSheet`).
  - **Riverpod Notifier & Providers**: `<name>_notifier.dart` → `class <Name>Notifier`; `<feature>_providers.dart` → `<name>Provider` (e.g., `catalogProvider`, `orderRepositoryProvider`, `checkoutOrderUseCaseProvider`)

## Widget Best Practices
- **Thin Pages & Section Composition**: Keep `*_page.dart` thin as a page orchestrator (`Scaffold`, `AppBar`, `SafeArea`, `AsyncValue` state handling, and assembling sections). Extract sections into `presentation/widgets/<name>_section.dart` classes.
- Prefer `const` constructors and `const` widgets wherever possible to optimize rebuilds during fast cashier tapping.
- Extract large widget trees into separate `StatelessWidget` / `StatefulWidget` (`ConsumerWidget` / `ConsumerStatefulWidget`) classes; avoid helper methods like `Widget _buildSomething()`.
- Always accept `super.key` on new widgets.

## Runtime, Rebuild & Isolate Optimization
- **Scoped Riverpod Rebuilds**: Use `ref.watch(provider.select(...))` (and focused `Consumer` boundaries) in high-frequency POS screens (menu grid cards, cart line items, sticky totals) so updating one item never rebuilds the entire catalog or checkout page.
- **Keep `build()` Pure & Cheap**: Never perform sorting, filtering, JSON parsing, or cryptographic hashing inside `build()`; compute derived state in providers/notifiers or memoized controllers.
- **Offload CPU-Heavy Work**: Run expensive synchronous operations (e.g., PBKDF2 PIN hashing, large report aggregation, ESC/POS receipt rasterization) off the UI thread via `Isolate.run(...)` (with a safe synchronous fallback for Web/unsupported environments) so tap feedback and 60fps animations never drop frames.

## Lifecycle & Async Safety
- Always dispose `TextEditingController`, `ScrollController`, `AnimationController`, `FocusNode`, and `StreamSubscription` inside `dispose()`.
- Check `if (!mounted) return;` (or `if (!context.mounted) return;`) before using `BuildContext` or calling `setState` across `await` gaps.

## Null Safety & Debug Noise
- Avoid the `!` (bang) operator unless guaranteed non-null; prefer `?.`, `??`, or pattern matching.
- Do not leave `print()` statements in production code (use `debugPrint` or a structured logger only when appropriate).
