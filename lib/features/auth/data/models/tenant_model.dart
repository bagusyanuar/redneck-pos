/// Pure DTO matching the `tenants` SQLite table and Go backend JSON payloads.
class TenantModel {
  const TenantModel({
    required this.id,
    required this.storeName,
    required this.planTier,
    required this.authState,
    required this.createdAt,
    required this.updatedAt,
  });

  factory TenantModel.fromMap(Map<String, Object?> map) {
    return TenantModel(
      id: map['id'] as String? ?? '',
      storeName: map['store_name'] as String? ?? '',
      planTier: map['plan_tier'] as String? ?? 'lite',
      authState: map['auth_state'] as String? ?? 'local_anonymous',
      createdAt: map['created_at'] as String? ?? '',
      updatedAt: map['updated_at'] as String? ?? '',
    );
  }

  factory TenantModel.fromJson(Map<String, dynamic> json) =>
      TenantModel.fromMap(json.cast<String, Object?>());

  final String id;
  final String storeName;
  final String planTier;
  final String authState;
  final String createdAt;
  final String updatedAt;

  Map<String, Object?> toMap() => {
    'id': id,
    'store_name': storeName,
    'plan_tier': planTier,
    'auth_state': authState,
    'created_at': createdAt,
    'updated_at': updatedAt,
  };

  Map<String, dynamic> toJson() => toMap();
}
