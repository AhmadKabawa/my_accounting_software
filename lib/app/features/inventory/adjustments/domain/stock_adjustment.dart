import 'dart:math';

import 'package:decimal/decimal.dart';
import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/access/permission.dart';

enum CountReason {
  countCorrection('COUNT_CORRECTION'),
  damage('DAMAGE'),
  loss('LOSS'),
  found('FOUND'),
  other('OTHER');

  const CountReason(this.code);
  final String code;
  static CountReason decode(String code) =>
      values.firstWhere((r) => r.code == code);
}

enum CountFilter { all, difference, gain, loss, match, uncounted, missingCost }

enum CountSort { difference, product, recent }

class CountScope {
  const CountScope(this.snapshot);
  final AccessSnapshot? snapshot;
  static const read = Permission(
    'inventory.view|inventory.adjust|accounting.view',
  );
  static const write = Permission('inventory.adjust');
  bool can(Permission p) =>
      snapshot?.permissions.any((a) => a.covers(p)) ?? false;
  bool get canRead => can(read);
  bool get canCosts => can(const Permission('costs.view'));
  List<AccessWarehouse> get warehouses => !canRead
      ? []
      : snapshot!.warehouses
            .where(
              (w) => w.branchId == null || w.type == 'CENTRAL'
                  ? can(const Permission('warehouse.central.access'))
                  : snapshot!.viewableBranches.any((b) => b.id == w.branchId),
            )
            .toList();
  bool operates(int id) =>
      can(write) &&
      warehouses.any(
        (w) =>
            w.id == id &&
            (w.branchId == null ||
                w.type == 'CENTRAL' ||
                snapshot!.branches.any(
                  (b) => b.id == w.branchId && b.canOperate,
                )),
      );
  List<AccessWarehouse> get writable =>
      warehouses.where((w) => operates(w.id)).toList()..sort((a, b) {
        final c = a.name.compareTo(b.name);
        return c == 0 ? a.id.compareTo(b.id) : c;
      });
  String warehouseName(int id) =>
      warehouses.where((w) => w.id == id).firstOrNull?.name ?? '';
}

class StockAdjustment {
  const StockAdjustment({
    required this.id,
    required this.uuid,
    required this.number,
    required this.warehouse,
    required this.date,
    required this.reason,
    required this.status,
    required this.version,
    this.notes,
    this.creator,
    this.postedAt,
    this.reversalOf,
    this.itemCount = 0,
  });
  final int id, warehouse, itemCount;
  final String uuid, number, status, version;
  final DateTime date;
  final CountReason reason;
  final String? notes, creator;
  final DateTime? postedAt;
  final int? reversalOf;
  bool get draft => status == 'DRAFT';
  bool get canReverse => status == 'POSTED' && reversalOf == null;
  factory StockAdjustment.fromJson(Map<String, dynamic> j) => StockAdjustment(
    id: j['id'] as int,
    uuid: j['uuid'] as String,
    number: j['adjustment_number'] as String,
    warehouse: j['warehouse_id'] as int,
    date: CountDates.display(j['adjustment_date'] as String),
    reason: CountReason.decode(j['reason'] as String),
    status: j['status'] as String,
    version: j['updated_at'] as String,
    notes: j['notes'] as String?,
    creator: (j['creator'] as Map?)?['username'] as String?,
    postedAt: DateTime.tryParse(j['posted_at']?.toString() ?? ''),
    reversalOf: j['reversal_of_id'] as int?,
    itemCount:
        ((j['items'] as List?)?.firstOrNull as Map?)?['count'] as int? ?? 0,
  );
}

// Damascus observes UTC+03 year-round for current inventory operations.
abstract final class CountDates {
  static DateTime today() => display(DateTime.now().toUtc().toIso8601String());
  static DateTime display(String iso) {
    final local = DateTime.parse(iso).toUtc().add(const Duration(hours: 3));
    return DateTime(local.year, local.month, local.day);
  }

  static String start(DateTime day) => DateTime.utc(
    day.year,
    day.month,
    day.day,
  ).subtract(const Duration(hours: 3)).toIso8601String();
  static String end(DateTime day) =>
      start(DateTime(day.year, day.month, day.day + 1));
}

class CountLine {
  CountLine({
    required this.variantId,
    required this.expected,
    this.counted,
    this.notes = '',
  });
  final int variantId;
  Decimal expected;
  Decimal? counted, previousExpected, overrideCost;
  String notes;
  bool missingCost = false, invalidCount = false;
  Decimal? get difference => counted == null ? null : counted! - expected;
  void scan() {
    invalidCount = false;
    counted = (counted ?? Decimal.zero) + Decimal.one;
  }

  bool matches(CountFilter filter) => switch (filter) {
    CountFilter.all => true,
    CountFilter.difference => difference != null && difference != Decimal.zero,
    CountFilter.gain => (difference ?? Decimal.zero) > Decimal.zero,
    CountFilter.loss => (difference ?? Decimal.zero) < Decimal.zero,
    CountFilter.match => difference == Decimal.zero,
    CountFilter.uncounted => counted == null,
    CountFilter.missingCost => missingCost,
  };
  void refresh(Decimal value) {
    if (expected != value) {
      previousExpected = expected;
      expected = value;
    }
  }

  factory CountLine.fromJson(Map<String, dynamic> j) => CountLine(
    variantId: j['variant_id'] as int,
    expected: Decimal.parse(j['system_quantity'].toString()),
    counted: Decimal.parse(j['counted_quantity'].toString()),
    notes: j['notes'] as String? ?? '',
  );
  Map<String, Object?> payload({required bool costsAllowed}) => {
    'variant_id': variantId,
    'counted_quantity': counted.toString(),
    'notes': notes.trim().isEmpty ? null : notes.trim(),
    if (costsAllowed && overrideCost != null)
      'unit_cost': overrideCost.toString(),
  };
}

class CountDraft {
  CountDraft({
    required this.uuid,
    required this.warehouse,
    required this.date,
    this.reason = CountReason.countCorrection,
    this.notes = '',
    this.id,
    this.version,
    this.number,
    Iterable<CountLine> initial = const [],
  }) {
    lines.addEntries(initial.map((line) => MapEntry(line.variantId, line)));
  }
  final String uuid;
  int? warehouse, id;
  String? version, number;
  DateTime date;
  CountReason reason;
  String notes;
  final lines = <int, CountLine>{};
  int get uncounted => lines.values.where((l) => l.counted == null).length;
  int get gains =>
      lines.values.where((l) => l.matches(CountFilter.gain)).length;
  int get losses =>
      lines.values.where((l) => l.matches(CountFilter.loss)).length;
  bool get valid =>
      !lines.values.any((l) => l.invalidCount) &&
      warehouse != null &&
      !date.isAfter(CountDates.today()) &&
      (reason != CountReason.other || notes.trim().isNotEmpty);
  bool get canPost => valid && uncounted == 0 && gains + losses > 0;
  Map<String, Object?> payload(bool costsAllowed) => {
    'p_id': id,
    'p_expected_updated_at': version,
    'p_header': {
      'uuid': uuid,
      'warehouse_id': warehouse,
      'adjustment_date': CountDates.start(date),
      'reason': reason.code,
      'notes': notes.trim(),
    },
    'p_items': [
      for (final l in lines.values)
        if (l.counted != null) l.payload(costsAllowed: costsAllowed),
    ],
  };
  // No dependency is needed for RFC 4122 UUIDv4; use the platform CSPRNG.
  static String newUuid() {
    final rng = Random.secure();
    final bytes = List.generate(16, (_) => rng.nextInt(256));
    bytes[6] = (bytes[6] & 15) | 64;
    bytes[8] = (bytes[8] & 63) | 128;
    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }
}
