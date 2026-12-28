import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/features/inventory/transfers/domain/stock_transfer.dart';
import 'package:accounting_software/app/features/inventory/transfers/domain/transfer_draft.dart';
import 'package:accounting_software/app/features/inventory/transfers/domain/transfer_query.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';

TransferScope fixtureScope({
  bool write = true,
  bool approve = true,
  bool sender = true,
  bool receiver = false,
  bool central = false,
}) => TransferScope(AccessSnapshot(
  userId: 'fixture', username: 'operator', email: null, isSuperAdmin: false,
  roles: const [],
  permissions: {
    const Permission('inventory.view'),
    if (write) const Permission('inventory.transfer'),
    if (approve) const Permission('inventory.transfer.approve'),
    if (central) const Permission('warehouse.central.access'),
  },
  branches: [
    AccessBranch(id: 1, code: 'A', name: 'Sender', canView: true, canOperate: sender),
    AccessBranch(id: 2, code: 'B', name: 'Receiver', canView: true, canOperate: receiver),
  ],
  warehouses: const [
    AccessWarehouse(id: 1, code: 'A', name: 'Source', type: 'GENERAL', branchId: 1, isSellable: true),
    AccessWarehouse(id: 2, code: 'B', name: 'Target', type: 'GENERAL', branchId: 2, isSellable: true),
    AccessWarehouse(id: 3, code: 'C', name: 'Central', type: 'CENTRAL', branchId: null, isSellable: true),
  ],
  posTerminals: const [],
));

StockTransfer transfer(TransferStatus status) => StockTransfer(
  id: 8, uuid: 'uuid', number: 'TR-8', from: 1, to: 2, status: status, version: 'version',
);

TransferLine line(int id, {String requested = '4', String shipped = '3'}) => TransferLine(
  id: id, variantId: id, requested: Decimal.parse(requested), shipped: Decimal.parse(shipped),
  received: Decimal.zero, damaged: Decimal.zero, missing: Decimal.zero,
);

void main() {
  test('status, permission and warehouse action matrix', () {
    for (final status in TransferStatus.values) {
      for (final write in [false, true]) {
        for (final approve in [false, true]) {
          for (final sender in [false, true]) {
            for (final receiver in [false, true]) {
              final scope = fixtureScope(write: write, approve: approve, sender: sender, receiver: receiver);
              for (final action in TransferAction.values) {
                final expected = switch (action) {
                  TransferAction.approve => approve && sender && status == TransferStatus.draft,
                  TransferAction.delete => write && sender && status == TransferStatus.draft,
                  TransferAction.cancel => write && sender && [TransferStatus.draft, TransferStatus.approved].contains(status),
                  TransferAction.ship => write && sender && status == TransferStatus.approved,
                  TransferAction.receive => write && receiver && status == TransferStatus.inTransit,
                };
                expect(scope.block(action, transfer(status), [line(1)], available: {1: Decimal.parse('4')}) == null,
                  expected, reason: '$status $action $write $approve $sender $receiver');
              }
            }
          }
        }
      }
    }
  });

  test('central warehouse and unknown stock fail closed', () {
    expect(fixtureScope().sees(3), isFalse);
    expect(fixtureScope(central: true).sees(3), isTrue);
    expect(fixtureScope().block(TransferAction.approve, transfer(TransferStatus.draft), [line(1)]), TransferBlock.stock);
    expect(fixtureScope().block(TransferAction.approve, transfer(TransferStatus.draft), [], available: {}), TransferBlock.noItems);
  });

  test('draft scan merges variants and save payload has version and decimal strings', () {
    final draft = TransferDraft(uuid: 'uuid', id: 8, from: 1, to: 2, version: 'version');
    draft.scan(1);
    draft.scan(1);
    draft.setQuantity(2, Decimal.parse('1.25'));
    expect(draft.total, Decimal.parse('3.25'));
    expect(draft.payload(), {
      'p_transfer_id': 8,
      'p_header': {'uuid': 'uuid', 'from_warehouse_id': 1, 'to_warehouse_id': 2, 'updated_at': 'version', 'notes': ''},
      'p_items': [
        {'variant_id': 1, 'quantity_requested': '2'},
        {'variant_id': 2, 'quantity_requested': '1.25'},
      ],
    });
    draft.from = 2;
    expect(draft.valid, isFalse);
    expect(draft.quantities.length, 2);
  });

  test('shipping cannot exceed requested and must ship a positive total', () {
    final lines = [line(1), line(2)];
    final shipment = Shipment(lines);
    expect(shipment.valid(lines), isTrue);
    shipment.quantities[1] = Decimal.parse('5');
    expect(shipment.valid(lines), isFalse);
    shipment.quantities[1] = Decimal.zero;
    shipment.quantities[2] = Decimal.zero;
    expect(shipment.valid(lines), isFalse);
    shipment.quantities[2] = Decimal.one;
    expect(shipment.valid(lines), isTrue);
    expect(shipment.payload(), [
      {'item_id': 1, 'quantity_shipped': '0'},
      {'item_id': 2, 'quantity_shipped': '1'},
    ]);
  });

  test('receipt validates every line and sends all three amounts', () {
    final lines = [line(1), line(2)];
    final receipt = Receipt(lines);
    expect(receipt.valid(lines), isTrue);
    receipt.quantities[1] = ReceiptQuantity(Decimal.one, Decimal.one, Decimal.one);
    expect(receipt.valid(lines), isTrue);
    expect(receipt.hasDamage, isTrue);
    expect(receipt.payload().first, {
      'item_id': 1, 'quantity_received': '1', 'quantity_damaged': '1', 'quantity_missing': '1',
    });
    receipt.quantities[1] = ReceiptQuantity(Decimal.zero, Decimal.one, Decimal.one);
    receipt.quantities[2] = ReceiptQuantity(Decimal.parse('4'), Decimal.zero, Decimal.zero);
    expect(receipt.total, Decimal.parse('6'));
    expect(receipt.valid(lines), isFalse);
  });

  test('query filters round trip through URL', () {
    final q = TransferQuery(status: TransferStatus.cancelled, direction: TransferDirection.incoming,
      from: 1, to: 2, start: DateTime(2026, 12, 20), end: DateTime(2026, 12, 21),
      search: 'TR-', sort: TransferSort.number, ascending: true);
    expect(TransferQuery.fromUri(q.uriParameters), q);
    expect(q.cleared().hasActiveFilters, isFalse);
  });
}
