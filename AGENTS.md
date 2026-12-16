# AGENTS.md — redneck_pos

Primary development guide for **redneck_pos**, a mobile-first, offline-first **F&B Point of Sale (POS)** application built with Flutter for UMKM (MSMEs).

> Always read [docs/ROADMAP.md](./docs/ROADMAP.md) at the start of a session for current progress, open scope, and the next checkpoint. Read/update [docs/DECISIONS.md](./docs/DECISIONS.md) on-demand whenever locking a new architectural/product decision or checking historical rationale, and keep [docs/ROADMAP.md](./docs/ROADMAP.md) updated as state changes.

## 1. Project Overview
- **Package**: `redneck_pos`
- **Target Domain**: General F&B POS (Dine-in & Takeaway)
- **Primary Form Factor**: Mobile-first (Smartphone / Android primary, responsive-ready for Tablet/Desktop)
- **Architecture**: Feature-First Clean Architecture (`domain`, `data`, `presentation`) with offline-first local persistence
- **Data & Backend Strategy**: Local SQLite + **PowerSync + PostgreSQL** (Pro/Enterprise cloud sync) + **Custom Go (Golang)** backend; **Lite** tier runs purely locally with zero sync-server overhead
- **Tiering**: Capability-based feature flags (**Lite / Pro / Enterprise**)
- **Tech Stack**: Flutter (Dart `^3.14.0`), `flutter_riverpod` (state management & DI), `material_ui`, standard lints via `flutter_lints` (`analysis_options.yaml`)

## 2. Mandatory Verification Commands
Before considering any code change complete, ensure the following commands pass cleanly:
- **Static analysis**: `flutter analyze` (must report `No issues found!`; avoid `// ignore:` without clear justification)
- **Formatting**: `dart format .`
- **Testing**: `flutter test`
- **Dependencies** (whenever `pubspec.yaml` changes): `flutter pub get`

## 3. Modular Rules (`.agents/rules/`)
Detailed rules are split into `.agents/rules/`:
- `dart-flutter-standards.md` — Clean Architecture layers, Riverpod state management/DI (including reactive SQLite streams), `R`-prefixed shared UI kit (`lib/shared/widgets/`), naming, lifecycle, and async safety.
- `offline-first-pos-guardrails.md` — Non-negotiable rules for UUID primary keys, multi-tenant columns, append-only stock ledger, per-device receipt numbering, atomic transactions, capability flags with offline grace period, and zero-cost Lite mode.
- `mobile-pos-ui-ux.md` — Mobile-first POS ergonomics, thumb-zone checkout, tabular numeric formatting, Material 3 surface layering, semantic F&B status accents, and anti-slop UI standards.
- `platform-and-security.md` — Android/iOS configuration, Bluetooth printer permissions, and secret/PII protection.
- `testing-and-dependencies.md` — Mirrored `test/` structure, Riverpod & offline testing standards, and dependency/asset hygiene.
