/// Local staff / owner profile storing salted cryptographic hashes and
/// persisted brute-force lockout state.
class StaffProfile {
  const StaffProfile({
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
  final DateTime? pinLockedUntil;
  final DateTime createdAt;
  final DateTime updatedAt;
}
