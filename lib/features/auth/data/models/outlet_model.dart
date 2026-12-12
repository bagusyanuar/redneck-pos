/// Pure DTO matching the `outlets` SQLite table and Go backend JSON payloads.
class OutletModel {
  const OutletModel({
    required this.id,
    required this.tenantId,
    required this.name,
    required this.createdAt,
    required this.updatedAt,
  });

  factory OutletModel.fromMap(Map<String, Object?> map) {
    return OutletModel(
      id: map['id'] as String? ?? '',
      tenantId: map['tenant_id'] as String? ?? '',
      name: map['name'] as String? ?? 'Outlet Utama',
      createdAt: map['created_at'] as String? ?? '',
      updatedAt: map['updated_at'] as String? ?? '',
    );
  }

  factory OutletModel.fromJson(Map<String, dynamic> json) =>
      OutletModel.fromMap(json.cast<String, Object?>());

  final String id;
  final String tenantId;
  final String name;
  final String createdAt;
  final String updatedAt;

  Map<String, Object?> toMap() => {
    'id': id,
    'tenant_id': tenantId,
    'name': name,
    'created_at': createdAt,
    'updated_at': updatedAt,
  };

  Map<String, dynamic> toJson() => toMap();
}
