---
name: scaffold-feature
description: >-
  Scaffold a new feature module in redneck_pos following Feature-First Clean
  Architecture, offline-first LocalDataSource + MockFlags switching, Riverpod
  DI/state management (including reactive SQLite streams), R-prefixed UI kit,
  optional capability gating, and mirrored unit/widget tests. Use when creating
  a new feature module under lib/features/.
---

# Scaffold Feature

Create a complete, consistent offline-first POS feature module under `lib/features/<feature_name>/` and its mirrored test directory under `test/features/<feature_name>/`.

## Prerequisites
Before scaffolding:
1. Confirm `<feature_name>` in `snake_case` (e.g., `catalog`, `cart`, `orders`, `open_bills`, `inventory`, `printer`).
2. Confirm whether `flutter_riverpod` is installed in `pubspec.yaml`; if missing, add it and run `flutter pub get`.
3. Ensure `lib/core/config/mock_flags.dart` and `lib/core/error/` (`Result`, `Failure`) exist (create them if scaffolding the first feature).
4. Check `docs/PROJECT_CONTEXT.md` if the feature depends on tier capabilities (**Lite / Pro / Enterprise**).

## Step-by-Step Procedure

### 1. Create `domain/` (Pure Dart Only)
Do not import `package:flutter/...`, `package:material_ui/...`, `flutter_riverpod`, `powersync`, or `dio` in `domain/`.
- `domain/entities/<entity>.dart`:
  - Define `class <Entity>` with `const` constructor, `final` fields, and `String id` (UUID). Include multi-tenant metadata (`tenantId`, `outletId`) where applicable.
- `domain/repositories/<feature>_repository.dart`:
  - Define `abstract interface class <Feature>Repository` exposing `Future<Result<...>>` for commands/queries and `Stream<...>` (`watch*`) for reactive local SQLite UI state.
- `domain/usecases/<verb>_<noun>_usecase.dart` (mandatory when business validation, entitlement checks, or atomic multi-repo/ledger transactions are needed):
  - Define `class <Verb><Noun>UseCase` taking repositories/services via constructor and exposing `Future<Result<...>> call(...)`.

### 2. Create `data/`
- `data/models/<entity>_model.dart`:
  - Define `class <Entity>Model` as a pure DTO matching local SQLite/PowerSync row maps (`fromMap`/`toMap`) or Go backend JSON (`fromJson`/`toJson`), without domain mapping logic.
- `data/mappers/<entity>_mapper.dart`:
  - Implement the **Anti-Corruption Layer (ACL)** (`extension <Entity>Mapper on <Entity>Model` or `abstract final class <Entity>Mapper`) handling `snake_case` → `camelCase` translation, UTC timestamp parsing, safe defaults, and enum conversions.
- `data/datasources/<feature>_local_datasource.dart`:
  - Define `abstract interface class <Feature>LocalDataSource` and `class <Feature>LocalDataSourceImpl implements <Feature>LocalDataSource` operating against local SQLite/PowerSync.
- `data/datasources/<feature>_mock_datasource.dart`:
  - Define `class <Feature>MockDataSourceImpl implements <Feature>LocalDataSource` returning realistic in-memory F&B dummy models/streams for rapid UI development before DB wiring.
- `data/repositories/<feature>_repository_impl.dart`:
  - Define `class <Feature>RepositoryImpl implements <Feature>Repository` mapping models to entities via the ACL mapper and catching data-layer exceptions into typed `Failure` / `Result`.

### 3. Wire Mock Flag, Capability Check & Riverpod Providers
- Add `static const bool <feature> = true;` in `lib/core/config/mock_flags.dart` (until backed by SQLite/PowerSync).
- If the feature is gated by **Pro/Enterprise**, check capabilities via `lib/core/entitlements/` (never hardcode `plan == 'pro'`).
- Create `presentation/providers/<feature>_providers.dart`:
  - Wire `<feature>LocalDataSourceProvider` switching between `<Feature>MockDataSourceImpl` and `<Feature>LocalDataSourceImpl` based on `MockFlags.<feature>`.
  - Wire `<feature>RepositoryProvider`, any `<verb><Noun>UseCaseProvider`, and UI state providers (`NotifierProvider`, `AsyncNotifierProvider`, or `StreamProvider`).
- Create `presentation/providers/<feature>_notifier.dart` when imperative actions/state mutations are needed.

### 4. Create `presentation/` UI (Mobile-First, Thin Page + `R` UI Kit)
- `presentation/pages/<feature>_page.dart`:
  - Import `package:material_ui/material_ui.dart`.
  - Keep `<Feature>Page` thin as an orchestrator (`Scaffold`, `AppBar`, `SafeArea`, responsive/scrollable container) handling `AsyncValue` (`loading`, `data`, `error`, `empty`) and assembling sections.
  - Design for **portrait smartphone ergonomics** first (`>= 48x48` dp tap targets, thumb-friendly bottom actions, tabular numbers for money).
  - Follow zero-jank performance rules from `.agents/rules/mobile-pos-ui-ux.md` and `.agents/rules/dart-flutter-standards.md`: avoid `LayoutBuilder` + `IntrinsicHeight` on keyboard-animated forms, use lazy `ListView.builder`/`Sliver*` for dynamic lists (never `shrinkWrap: true`), wrap shadow/animated cards in `RepaintBoundary`, and scope rebuilds with `ref.watch(...select(...))`.
- `presentation/widgets/<section_name>_section.dart` & `<widget_name>.dart`:
  - Split sections and list items into dedicated `StatelessWidget` / `ConsumerWidget` classes, reusing `R`-prefixed primitives from `lib/shared/widgets/` (`RButton`, `RCard`, `RTextField`, etc.).

### 5. Create Mirrored Tests & Verify
- Add at minimum:
  - `test/features/<feature>/data/mappers/<entity>_mapper_test.dart`
  - `test/features/<feature>/data/repositories/<feature>_repository_impl_test.dart`
  - `test/features/<feature>/presentation/pages/<feature>_page_test.dart` (using `ProviderScope(overrides: [...])`)
- Run:
  ```bash
  dart format .
  flutter analyze
  flutter test
  ```
