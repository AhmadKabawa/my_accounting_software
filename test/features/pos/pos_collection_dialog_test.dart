import 'dart:convert';

import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';
import 'package:accounting_software/app/core/storage/storage_key.dart';
import 'package:accounting_software/app/features/pos/data/pos_repository.dart';
import 'package:accounting_software/app/features/pos/domain/pos_models.dart';
import 'package:accounting_software/app/features/pos/domain/pos_keys.dart';
import 'package:accounting_software/app/features/pos/presentation/localization/pos_collection_keys.dart';
import 'package:accounting_software/app/features/pos/presentation/pos_collection_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/localized_app.dart';
import 'pos_cashier_test_fixture.dart';

class _Api extends Mock implements IApiClient {}

class _Repository extends PosRepository {
  _Repository() : super(_Api());
  final calls = <String>[];
  static const request = {
    'request_id': 'recovery-test',
    'session_id': 7,
    'customer_id': 5,
    'currency_id': 3,
    'account_id': 4,
    'amount': '25',
  };
  @override
  Future<PosJson> rpc(String name, PosJson args) async {
    calls.add(name);
    if (name != 'pos_collection_status') throw StateError('Unexpected operation');
    expect(args, {'p_request_id': 'recovery-test'});
    return {
      ...request, 'status': 'POSTED', 'branch_id': 1,
      'payment_id': 77, 'reference': 'voucher-77', 'customer_name': 'Customer',
      'terminal_name': 'Till', 'currency_code': 'BASE', 'decimal_places': 2,
      'payment_date': '2026-12-28T12:00:00Z',
      'allocations': [{'invoice_number': 'A', 'amount': '25'}],
    };
  }
}

void main() {
  setUpAll(() => registerFallbackValue(const Permission('test')));
  for (final scenario in [
    (locale: const Locale('ar'), size: const Size(360, 850), direction: TextDirection.rtl),
    (locale: const Locale('en'), size: const Size(1200, 900), direction: TextDirection.ltr),
  ]) {
    testWidgets('closed-shift recovery and print retry: $scenario', (tester) async {
      useTranslations(scenario.locale);
      setScreenSize(tester, scenario.size);
      final repository = _Repository();
      final c = cashierController(repository: repository, lineCount: 0);
      const key = StorageKey('pos.collection.v80.cashier');
      await c.storage.write(key, jsonEncode({
        'branch': 1, 'request': _Repository.request,
      }));
      final printed = <ComposedDocument>[];
      await tester.pumpWidget(buildTestApp(
        locale: scenario.locale, direction: scenario.direction,
        home: Scaffold(body: Builder(builder: (context) => TextButton(
          onPressed: () => showPosCollection(context,
            gateway: repository, storage: c.storage, access: c.access,
            session: null, sendPrint: (document) async {
              printed.add(document);
              return printed.length == 1 ? const Unsupported('test') : const Sent();
            }),
          child: const Text('Open'),
        ))),
      ));
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      final en = scenario.locale.languageCode == 'en';
      String label(PosCollectionKeys key) => en ? key.en : key.ar;
      expect(find.text(label(PosCollectionKeys.posted)), findsOneWidget);
      expect(find.text('voucher-77'), findsOneWidget);
      final print = find.text(en ? PosKeys.print80.en : PosKeys.print80.ar);
      await tester.ensureVisible(print);
      await tester.tap(print);
      await tester.pumpAndSettle();
      expect(printed.length, 1);
      expect(find.text(label(PosCollectionKeys.printFailure)), findsOneWidget);
      await tester.ensureVisible(print);
      await tester.tap(print);
      await tester.pumpAndSettle();
      expect(printed.length, 2);
      expect(repository.calls, List.filled(3, 'pos_collection_status'));
      expect(await c.storage.read<String>(key), isNotNull);
      final ack = find.text(label(PosCollectionKeys.acknowledge));
      await tester.ensureVisible(ack);
      await tester.tap(ack);
      await tester.pumpAndSettle();
      expect(await c.storage.read<String>(key), isNull);
      expect(tester.takeException(), isNull);
    });
  }
}
