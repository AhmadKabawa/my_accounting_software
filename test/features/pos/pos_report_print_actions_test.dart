import 'dart:async';

import 'package:accounting_software/app/core/platform/print/print.dart';
import 'package:accounting_software/app/features/pos/domain/pos_keys.dart';
import 'package:accounting_software/app/features/pos/presentation/pos_receipt_document.dart';
import 'package:accounting_software/app/features/pos/presentation/pos_report_print_actions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/localized_app.dart';

void main() {
  testWidgets('print retry reuses snapshot, guards duplicate and stale access', (
    tester,
  ) async {
    useTranslations(const Locale('en'));
    var authorized = true;
    final documents = <ComposedDocument>[];
    var pending = Completer<PrintDocumentOutcome>();
    late StateSetter refresh;

    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (_, setState) {
              refresh = setState;
              return PosReportPrintActions(
                canPrint: () => authorized,
                compose: (width) => composePosReceiptDocument(
                  widthMm: width,
                  title: 'X snapshot',
                  lines: const ['snapshot'],
                  invoiceNumber: null,
                ),
                send: (document) {
                  documents.add(document);
                  return pending.future;
                },
              );
            },
          ),
        ),
      ),
    );
    final print = find.text(PosKeys.print80.en);
    await tester.tap(print);
    await tester.pump();
    await tester.tap(print);
    expect(documents, hasLength(1));

    pending.complete(const Unsupported('test'));
    await tester.pumpAndSettle();
    expect(find.text(PosKeys.error.en), findsOneWidget);
    pending = Completer();
    await tester.tap(print);
    await tester.pump();
    expect(documents, hasLength(2));
    expect(
      (documents.first.records.single.elements.single.value as PrintTextValue).value,
      (documents.last.records.single.elements.single.value as PrintTextValue).value,
    );
    pending.complete(const Sent());
    await tester.pumpAndSettle();
    expect(find.text(PosKeys.error.en), findsNothing);

    refresh(() => authorized = false);
    await tester.pumpAndSettle();
    expect(print, findsNothing);
    expect(documents, hasLength(2));
  });
}
