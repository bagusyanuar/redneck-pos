/// Pure DTO matching the `staff_profiles` SQLite table and Go backend JSON
/// payloads.
class StaffProfileModel {
  const StaffProfileModel({
    required this.id,
    required this.tenantId,
    required this.outletId,
    required this.name,
    required this.role,
    required this.pinHash,
    required this.pinSalt,
    required this.recoveryKeyHash,
    required this.recoveryKeySalt,
    required this.failedPinAttempts,
    required this.pinLockedUntil,
    required this.createdAt,
    required this.updatedAt,
  });

  factory StaffProfileModel.fromMap(Map<String, Object?> map) {
    return StaffProfileModel(
      id: map['id'] as String? ?? '',
      tenantId: map['tenant_id'] as String? ?? '',
      outletId: map['outlet_id'] as String? ?? '',
      name: map['name'] as String? ?? 'Owner',
      role: map['role'] as String? ?? 'owner',
      pinHash: map['pin_hash'] as String? ?? '',
      pinSalt: map['pin_salt'] as String? ?? '',
      recoveryKeyHash: map['recovery_key_hash'] as String? ?? '',
      recoveryKeySalt: map['recovery_key_salt'] as String? ?? '',
      failedPinAttempts: (map['failed_pin_attempts'] as num?)?.toInt() ?? 0,
      pinLockedUntil: map['pin_locked_until'] as String?,
      createdAt: map['created_at'] as String? ?? '',
      updatedAt: map['updated_at'] as String? ?? '',
    );
  }

  factory StaffProfileModel.fromJson(Map<String, dynamic> json) =>
      StaffProfileModel.fromMap(json.cast<String, Object?>());

  final String id;
  final String tenantId;
  final String outletId;
  final String name;
  final String role;
  final String pinHash;
  final String pinSalt;
  final String recoveryKeyHash;
  final String recoveryKeySalt;
  final int failedPinAttempts;
  final String? pinLockedUntil;
  final String createdAt;
  final String updatedAt;

  Map<String, Object?> toMap() => {
    'id': id,
    'tenant_id': tenantId,
    'outlet_id': outletId,
    'name': name,
    'role': role,
    'pin_hash': pinHash,
    'pin_salt': pinSalt,
    'recovery_key_hash': recoveryKeyHash,
    'recovery_key_salt': recoveryKeySalt,
    'failed_pin_attempts': failedPinAttempts,
    'pin_locked_until': pinLockedUntil,
    'created_at': createdAt,
    'updated_at': updatedAt,
  };

  Map<String, dynamic> toJson() => toMap();
}
