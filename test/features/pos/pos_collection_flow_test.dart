import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/storage/storage_key.dart';
import 'package:accounting_software/app/core/storage/storage_service.dart';
import 'package:accounting_software/app/features/pos/domain/pos_collection_flow.dart';
import 'package:accounting_software/app/features/pos/domain/pos_collection_models.dart';
import 'package:flutter_test/flutter_test.dart';

class _Store implements StorageService {
  final values = <String, Object?>{};
  bool failWrites = false;
  @override
  Future<void> write<T>(StorageKey key, T value) async {
    if (failWrites) throw StateError('storage failure');
    values[key.value] = value;
  }
  @override
  Future<T?> read<T>(StorageKey key) async => values[key.value] as T?;
  @override
  Future<void> delete(StorageKey key) async { values.remove(key.value); }
  @override
  Future<void> clearAll() async => values.clear();
  @override
  Future<bool> containsKey(StorageKey key) async => values.containsKey(key.value);
}

class _Gateway implements PosCollectionGateway {
  _Gateway(this.store);
  final _Store store;
  int posts = 0;
  bool loseReply = false;
  bool failBeforeCommit = false;
  CollectionReply? outcome;
  @override
  Future<CollectionCustomerPage> collectionCustomers(int session, String query, int offset) =>
      throw UnimplementedError();
  @override
  Future<CollectionContext> collectionContext(int session, int customer) =>
      throw UnimplementedError();
  @override
  Future<CollectionReply> collectionStatus(String id) async => outcome ??
      CollectionReply.fromJson({'request_id': id, 'status': 'NOT_FOUND'});
  @override
  Future<CollectionReply> collectionPost(CollectionRequest request) async {
    expect(store.values, isNotEmpty, reason: 'Must persist before sending');
    posts++;
    if (failBeforeCommit) throw StateError('offline');
    final response = outcome ??= CollectionReply.fromJson({
      ...request.toJson(), 'status': 'POSTED', 'branch_id': 2,
      'payment_id': 77, 'reference': 'voucher', 'customer_name': 'Customer',
      'terminal_name': 'Terminal', 'currency_code': 'USD', 'decimal_places': 2,
      'payment_date': '2026-12-28T12:00:00Z',
      'allocations': [{'invoice_number': 'A', 'amount': request.amount.toPlainString()}],
    });
    if (loseReply) throw StateError('lost reply');
    return response;
  }
  @override
  Future<CollectionReply> collectionCancel(CollectionRequest request) async =>
      outcome ??= CollectionReply.fromJson({
        'request_id': request.id, 'status': 'CANCELLED', 'branch_id': 2,
        'session_id': request.session,
      });
}

void main() {
  late _Store store;
  late _Gateway gateway;
  late CollectionRequest request;
  PosCollectionFlow flow({int branch = 2, String actor = 'cashier', bool Function()? allowed}) =>
      PosCollectionFlow(gateway: gateway, storage: store, actor: actor,
        branch: branch, canUse: allowed ?? () => true);

  setUp(() {
    store = _Store();
    gateway = _Gateway(store);
    request = CollectionRequest(id: 'a', session: 9, customer: 5, account: 4,
      amount: Money.parse('35.00', 1));
  });

  test('lost response survives reopening and never posts a second voucher', () async {
    gateway.loseReply = true;
    final initial = flow();
    await expectLater(initial.start(request), throwsStateError);
    expect(initial.pending?.id, 'a');
    final recovered = flow();
    await recovered.restore();
    expect(recovered.reply?.receipt?.payment, 77);
    expect(gateway.posts, 1);
    await expectLater(recovered.start(request), throwsStateError);
    await recovered.acknowledge();
    expect(store.values, isEmpty);
  });

  test('not found is not permission to discard; cancel durably then acknowledge', () async {
    gateway.failBeforeCommit = true;
    final first = flow();
    await expectLater(first.start(request), throwsStateError);
    final reopened = flow();
    await reopened.restore();
    expect(reopened.reply?.status, CollectionStatus.notFound);
    await expectLater(reopened.acknowledge(), throwsStateError);
    await expectLater(reopened.retry(11), throwsStateError);
    await reopened.cancel();
    expect(reopened.reply?.status, CollectionStatus.cancelled);
    await reopened.acknowledge();
    expect(store.values, isEmpty);
  });

  test('cannot send without persistent storage or permission', () async {
    store.failWrites = true;
    await expectLater(flow().start(request), throwsStateError);
    expect(gateway.posts, 0);
    await expectLater(flow(allowed: () => false).start(request), throwsStateError);
    expect(gateway.posts, 0);
  });

  test('another branch or actor cannot restore a stored request', () async {
    gateway.loseReply = true;
    await expectLater(flow().start(request), throwsStateError);
    await expectLater(flow(branch: 7).restore(), throwsStateError);
    final other = flow(actor: 'other');
    await other.restore();
    expect(other.pending, isNull);
  });

  test('double submit does not issue duplicate requests', () async {
    final active = flow();
    final pending = active.start(request);
    await expectLater(active.start(request), throwsStateError);
    await pending;
    expect(gateway.posts, 1);
  });
}
