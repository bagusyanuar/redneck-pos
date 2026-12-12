/// Store outlet belonging to a [TenantProfile].
class OutletProfile {
  const OutletProfile({
    required this.id,
    required this.tenantId,
    required this.name,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String tenantId;
  final String name;
  final DateTime createdAt;
  final DateTime updatedAt;
}
