/// Authorization and grouping are the responsibility of get_product_activity.
/// Legacy events may not have a batch; their stable eventId remains distinct.
class ProductActivity {
  ProductActivity({
    required this.module,
    required this.eventId,
    required this.scope,
    required this.occurredAt,
    required this.variantCount,
    required this.changes,
    this.batchId,
    this.actorId,
    this.reason,
  });
  final String module;
  final String eventId;
  final String? batchId;
  final Map<String, Object?> scope;
  final DateTime occurredAt;
  final String? actorId;
  final String? reason;
  final int variantCount;
  final List<Map<String, Object?>> changes;
}
