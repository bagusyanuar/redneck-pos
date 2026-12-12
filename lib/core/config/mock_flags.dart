/// Feature-level switches between in-memory mock data sources and real
/// local SQLite / remote implementations.
abstract final class MockFlags {
  /// Uses real local Drift + sqlite_async persistence for auth & local accounts.
  static const bool auth = false;
}
