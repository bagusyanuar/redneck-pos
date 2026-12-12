/// Core tenant / store identity persisted locally in Lite (`local_anonymous`)
/// and preserved when upgrading to Pro cloud sync.
class TenantProfile {
  const TenantProfile({
    required this.id,
    required this.storeName,
    required this.planTier,
    required this.authState,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String storeName;
  final String planTier;
  final String authState;
  final DateTime createdAt;
  final DateTime updatedAt;
}
