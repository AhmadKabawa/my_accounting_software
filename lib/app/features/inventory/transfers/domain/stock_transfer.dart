import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:decimal/decimal.dart';

enum TransferStatus {
  draft('DRAFT'),
  approved('APPROVED'),
  inTransit('IN_TRANSIT'),
  received('RECEIVED'),
  cancelled('CANCELLED');

  const TransferStatus(this.code);
  final String code;

  static TransferStatus decode(String code) =>
      values.firstWhere((status) => status.code == code);
}

enum TransferAction { approve, cancel, ship, receive, delete }

enum TransferBlock { permission, warehouse, status, noItems, stock, quantities, damaged }

class TransferScope {
  const TransferScope(this.snapshot);
  final AccessSnapshot? snapshot;
  static const read = Permission(
    'inventory.view|inventory.transfer|inventory.transfer.approve|reports.view',
  );
  static const write = Permission('inventory.transfer');
  static const approve = Permission('inventory.transfer.approve');
  static const cost = Permission('costs.view');

  bool can(Permission permission) =>
      snapshot?.permissions.any((p) => p.covers(permission)) ?? false;

  bool get canRead => can(read);
  bool get canCosts => can(cost);

  List<AccessWarehouse> get warehouses => !canRead
      ? []
      : snapshot!.warehouses.where((w) {
          if (w.branchId == null || w.type == 'CENTRAL') {
            return can(const Permission('warehouse.central.access'));
          }
          return snapshot!.viewableBranches.any((b) => b.id == w.branchId);
        }).toList();

  bool sees(int id) => warehouses.any((w) => w.id == id);

  bool operates(int id) => warehouses.any(
    (w) =>
        w.id == id &&
        (w.branchId == null ||
            w.type == 'CENTRAL' ||
            snapshot!.branches.any((b) => b.id == w.branchId && b.canOperate)),
  );

  List<AccessWarehouse> get writable => can(write)
      ? warehouses.where((w) => operates(w.id)).toList()
      : [];

  String? warehouseName(int id) =>
      warehouses.where((w) => w.id == id).firstOrNull?.name;

  bool canAction(TransferAction action) =>
      can(action == TransferAction.approve ? approve : write);

  TransferBlock? block(
    TransferAction action,
    StockTransfer transfer,
    List<TransferLine> lines, {
    Map<int, Decimal>? available,
  }) {
    if (!canAction(action)) return TransferBlock.permission;
    final warehouse = action == TransferAction.receive ? transfer.to : transfer.from;
    if (!operates(warehouse)) return TransferBlock.warehouse;
    final eligible = switch (action) {
      TransferAction.approve || TransferAction.delete =>
        transfer.status == TransferStatus.draft,
      TransferAction.cancel =>
        transfer.status == TransferStatus.draft ||
            transfer.status == TransferStatus.approved,
      TransferAction.ship => transfer.status == TransferStatus.approved,
      TransferAction.receive => transfer.status == TransferStatus.inTransit,
    };
    if (!eligible) return TransferBlock.status;
    if (action == TransferAction.approve ||
        action == TransferAction.ship ||
        action == TransferAction.receive) {
      if (lines.isEmpty) return TransferBlock.noItems;
    }
    if (action == TransferAction.approve &&
        (available == null ||
            lines.any((line) =>
                available[line.variantId] == null ||
                available[line.variantId]! < line.requested))) {
      return TransferBlock.stock;
    }
    return null;
  }
}

class StockTransfer {
  const StockTransfer({
    required this.id,
    required this.uuid,
    required this.number,
    required this.from,
    required this.to,
    required this.status,
    required this.version,
    this.requestedAt,
    this.approvedAt,
    this.shippedAt,
    this.receivedAt,
    this.creator,
    this.approver,
    this.shipper,
    this.receiver,
    this.notes,
    this.itemCount,
  });

  final int id, from, to;
  final int? itemCount;
  final String uuid, number, version;
  final TransferStatus status;
  final DateTime? requestedAt, approvedAt, shippedAt, receivedAt;
  final String? creator, approver, shipper, receiver, notes;

  factory StockTransfer.fromJson(Map<String, dynamic> j) {
    DateTime? date(String field) =>
        DateTime.tryParse(j[field]?.toString() ?? '');
    String? actor(String field) => (j[field] as Map?)?['username'] as String?;
    return StockTransfer(
      id: j['id'] as int,
      uuid: j['uuid'] as String,
      number: j['transfer_number'] as String,
      from: j['from_warehouse_id'] as int,
      to: j['to_warehouse_id'] as int,
      status: TransferStatus.decode(j['status'] as String),
      version: j['updated_at'] as String,
      requestedAt: date('requested_at'),
      approvedAt: date('approved_at'),
      shippedAt: date('shipped_at'),
      receivedAt: date('received_at'),
      creator: actor('creator'),
      approver: actor('approver'),
      shipper: actor('shipper'),
      receiver: actor('receiver'),
      notes: j['notes'] as String?,
      itemCount: ((j['items'] as List?)?.firstOrNull as Map?)?['count'] as int?,
    );
  }
}

class TransferLine {
  const TransferLine({
    required this.id,
    required this.variantId,
    required this.requested,
    required this.shipped,
    required this.received,
    required this.damaged,
    required this.missing,
  });

  final int id, variantId;
  final Decimal requested, shipped, received, damaged, missing;

  factory TransferLine.fromJson(Map<String, dynamic> j) {
    Decimal quantity(String key) => Decimal.parse(j[key].toString());
    return TransferLine(
      id: j['id'] as int,
      variantId: j['variant_id'] as int,
      requested: quantity('quantity_requested'),
      shipped: quantity('quantity_shipped'),
      received: quantity('quantity_received'),
      damaged: quantity('quantity_damaged'),
      missing: quantity('quantity_missing'),
    );
  }
}

bool validQuantity(Decimal value) => value >= Decimal.zero && value.scale <= 4;
