import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_scan_input/app_scan_input.dart';
import 'package:accounting_software/app/core/presentation/widgets/entity_editor/entity_editor.dart';
import 'package:accounting_software/app/features/sales/domain/sales_invoice_lookup.dart';
import 'package:accounting_software/app/features/sales/presentation/widgets/sales_invoice_scan.dart';

import '../../core/platform/scan/fake_scan_service.dart';
import '../../helpers/localized_app.dart';

void main() {
  for (final (width, rtl) in [(360.0, true), (1200.0, false)]) {
    testWidgets('exact scan busy guard and reopening at $width / RTL $rtl', (
      tester,
    ) async {
      final locale = Locale(rtl ? 'ar' : 'en');
      useTranslations(locale);
      setScreenSize(tester, Size(width, 900));
      final lookup = _Lookup();
      int? opened;
      var current = true;
      await tester.pumpWidget(
        buildTestApp(
          locale: locale,
          direction: rtl ? TextDirection.rtl : TextDirection.ltr,
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () async {
                  opened = await showAppFormDialog<int>(
                    context,
                    (_) => SalesInvoiceScanDialog(
                      lookup: lookup,
                      scanService: FakeScanService(),
                      branchId: 2,
                      sessionId: 4,
                      isCurrent: () => current,
                    ),
                  );
                },
                child: const Text('Open scanner'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open scanner'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(EntityEditor), findsOneWidget);
      final submit = tester
          .widget<AppScanInput>(find.byType(AppScanInput))
          .onQuerySubmitted!;
      final first = submit(']C1INV-1234');
      expect(await submit('INV-9999'), isFalse);
      expect(lookup.numbers, ['INV-1234']);
      lookup.pending.complete(const Left(NotFoundFailure()));
      expect(await first, isFalse);
      await tester.pumpAndSettle();
      expect(opened, isNull);
      expect(find.byType(SalesInvoiceScanDialog), findsOneWidget);

      // Changing access mid-flight must not open even an exact match.
      lookup.pending = Completer();
      final second = submit('INV-1234');
      current = false;
      lookup.pending.complete(const Right(11));
      expect(await second, isFalse);
      await tester.pumpAndSettle();
      expect(opened, isNull);

      current = true;
      lookup.pending = Completer();
      final third = submit('INV-1234');
      lookup.pending.complete(const Right(11));
      expect(await third, isTrue);
      // A late second scanner event after success cannot submit again.
      expect(await submit('INV-9999'), isFalse);
      expect(lookup.numbers, ['INV-1234', 'INV-1234', 'INV-1234']);
      await tester.pumpAndSettle();
      expect(opened, 11);
      expect(tester.takeException(), isNull);

      // Reopen and submit through the shared editor footer as well.
      lookup.pending = Completer();
      await tester.tap(find.text('Open scanner'));
      await tester.pumpAndSettle();
      final input = tester.widget<AppScanInput>(find.byType(AppScanInput));
      input.onQueryChanged!('INV-5678');
      await tester.pump();
      final editor = tester.widget<AppFormDialog>(find.byType(AppFormDialog));
      expect(editor.saveEnabled, isTrue);
      final opening = editor.onSave();
      expect(lookup.numbers.last, 'INV-5678');
      lookup.pending.complete(const Right(12));
      await opening;
      await tester.pumpAndSettle();
      expect(opened, 12);
      expect(tester.takeException(), isNull);
    });
  }
}

class _Lookup implements SalesInvoiceLookup {
  Completer<Either<Failure, int>> pending = Completer();
  final numbers = <String>[];

  @override
  Future<Either<Failure, int>> find(
    String number, {
    required int branchId,
    int? sessionId,
  }) {
    expect(branchId, 2);
    expect(sessionId, 4);
    numbers.add(number);
    return pending.future;
  }
}
