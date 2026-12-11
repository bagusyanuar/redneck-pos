---
name: offline-schema-and-sync
description: >-
  Add or update offline-first SQLite tables, PowerSync schemas, ACL mappers,
  and Go backend uploadData mutation handlers for redneck_pos. Use when
  designing database tables, connecting local persistence, or implementing
  PowerSync cloud sync.
---

# Offline Schema & PowerSync Integration

Extend local SQLite persistence and PowerSync/PostgreSQL sync while keeping `domain/` and `presentation/` isolated and preserving zero-server-overhead **Lite** mode.

## Architectural Checklist (Verify Before Coding)
1. **UUID Primary Key**: Table `id` must be a client-generated UUID (`TEXT`), never auto-increment `INTEGER`.
2. **Multi-Tenant & Sync Columns**: Include `tenant_id`, `outlet_id`, `device_id`, `created_at`, and `updated_at` (UTC ISO-8601) from day one so Lite local data upgrades cleanly to Pro sync.
3. **No Direct Stock Overwrites**: Inventory tables must use an append-only **stock movement ledger** (`delta_qty`, `reason`, `reference_id`), never `stock = stock - qty` updates.
4. **Device-Prefixed Receipt Numbers**: Offline order/receipt numbers must include a per-device prefix (e.g., `<DEVICE_CODE>-YYMMDD-XXXX`).
5. **Lite Isolation & `ps_crud` Hygiene**: Ensure Lite tier (`canCloudSync == false`) executes queries solely against local SQLite without opening PowerSync sync connections, WebSockets, or accumulating unbounded `ps_crud` upload delta queues.
6. **Hybrid Upgrade Migration**: Upgrading `local_anonymous` Lite data to Pro must run an idempotent, resumable batch migration (`register-and-claim` preserving `tenant_id`) before connecting PowerSync.

## Step-by-Step Procedure

### 1. Update Local Schema (`lib/core/database/`)
- Add/update the table definition in the local PowerSync/SQLite schema under `lib/core/database/`.
- Add indexes on frequent POS query columns (`tenant_id`, `outlet_id`, `category_id`, `status`, `created_at`).
- Ensure any multi-table POS mutation (e.g., checkout, void, open-bill settlement) runs inside a single atomic `writeTransaction`.

### 2. Update DTO Model & ACL Mapper (`features/<feature>/data/`)
- Update `data/models/<entity>_model.dart` (`fromMap` / `toMap` for SQLite rows and `fromJson` / `toJson` for Go backend `uploadData` payloads).
- Update `data/mappers/<entity>_mapper.dart` (ACL) to translate `snake_case` columns, UTC date strings, and enums safely into `domain/entities/<entity>.dart` without force-unwrapping (`!`).

### 3. Implement `LocalDataSource` & Wire `RepositoryImpl`
- Implement queries and reactive `Stream` watches (`watch*`) in `data/datasources/<feature>_local_datasource.dart`.
- Keep `<Feature>MockDataSourceImpl` aligned with interface changes.
- Catch SQLite/mapping errors in `<Feature>RepositoryImpl` and convert them to typed `Failure` / `Result` values.

### 4. Wire Go Backend `uploadData` & Upgrade Migration (`lib/core/sync/`)
- When the table syncs in **Pro / Enterprise**, map CRUD batch operations inside PowerSync's `BackendConnector.uploadData()` to the Custom Go backend endpoint via `Dio` (`lib/core/network/`).
- Include an **idempotency key** (e.g., transaction/mutation UUID) on write requests and Lite-to-Pro batch migration payloads so retries on unstable networks never duplicate orders or stock deductions.
- Never trust client-only tenant/role assertions; expect the Go backend to validate `tenant_id` and RBAC from the authenticated session token (and prevent unauthorized claims of existing cloud `tenant_id`s).

### 5. Add Tests & Verify
- Add unit tests for:
  - `<Entity>Model` serialization (`fromMap`/`toMap` and `fromJson`/`toJson`) with nullable edge cases.
  - `<Entity>Mapper.toEntity()` conversions.
  - `<Feature>RepositoryImpl` success, stream emission, and failure mapping.
  - Atomic transaction rollback / stock ledger integrity where applicable.
- Run:
  ```bash
  dart format .
  flutter analyze
  flutter test
  ```
