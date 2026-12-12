/// Pure DTO matching the `devices` SQLite table and Go backend JSON payloads.
class DeviceModel {
  const DeviceModel({
    required this.id,
    required this.tenantId,
    required this.outletId,
    required this.deviceCode,
    required this.createdAt,
    required this.updatedAt,
  });

  factory DeviceModel.fromMap(Map<String, Object?> map) {
    return DeviceModel(
      id: map['id'] as String? ?? '',
      tenantId: map['tenant_id'] as String? ?? '',
      outletId: map['outlet_id'] as String? ?? '',
      deviceCode: map['device_code'] as String? ?? 'K1',
      createdAt: map['created_at'] as String? ?? '',
      updatedAt: map['updated_at'] as String? ?? '',
    );
  }

  factory DeviceModel.fromJson(Map<String, dynamic> json) =>
      DeviceModel.fromMap(json.cast<String, Object?>());

  final String id;
  final String tenantId;
  final String outletId;
  final String deviceCode;
  final String createdAt;
  final String updatedAt;

  Map<String, Object?> toMap() => {
    'id': id,
    'tenant_id': tenantId,
    'outlet_id': outletId,
    'device_code': deviceCode,
    'created_at': createdAt,
    'updated_at': updatedAt,
  };

  Map<String, dynamic> toJson() => toMap();
}
