/// POS terminal identity carrying [deviceCode] for offline-safe receipt
/// prefixes (`<DEVICE_CODE>-YYMMDD-XXXX`).
class DeviceProfile {
  const DeviceProfile({
    required this.id,
    required this.tenantId,
    required this.outletId,
    required this.deviceCode,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String tenantId;
  final String outletId;
  final String deviceCode;
  final DateTime createdAt;
  final DateTime updatedAt;
}
