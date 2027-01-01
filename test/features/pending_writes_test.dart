import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/error/exceptions/app_exception.dart';
import 'package:accounting_software/app/core/error/exceptions/api_exception.dart';
import 'pending_writes_fixture.dart';

void main() {
  test('lost response retains the original exact request across reopening', () async {
    final store = MemoryWrites();
    final body = {'amount': '1234567890123456.1234'};
    late String uuid;
    await expectLater(store.open().run<void>('voucher', body, (op) async {
      uuid = op.id;
      expect(op.resuming, isFalse);
      throw ApiException.timeout();
    }), throwsA(isA<ApiException>()));
    store.actor = 'other.1';
    expect(await store.open().read('voucher'), isNull);
    store.actor = 'user.1';
    await store.open().run<void>('voucher', body, (op) async {
      expect(op.id, uuid);
      expect(op.resuming, isTrue);
      expect(op.matches(body), isTrue);
      expect(op.matches({'amount': '1'}), isFalse);
    });
    expect(store.entries, isEmpty);
  });

  test('scope loss during a save cannot release its receipt', () async {
    final store = MemoryWrites();
    await expectLater(store.open().run<void>('transfer', {}, (op) async {
      store.actor = null;
    }), throwsA(isA<PermissionException>()));
    expect(store.entries, hasLength(1));
  });
}
