import 'package:accounting_software/app/core/foundation/product_line/product_line_document_adapter.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/line/product_line_document_adapter_impl.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_collapsible/app_collapsible.dart';
import 'package:accounting_software/app/core/presentation/widgets/sticky_summary_bar/sticky_summary_bar.dart';
import 'package:accounting_software/app/features/purchasing/returns/domain/return_access.dart';
import 'package:accounting_software/app/features/purchasing/returns/presentation/pages/return_document_page.dart';
import 'package:accounting_software/app/features/purchasing/returns/presentation/return_editor_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/localized_app.dart';
import '../../../helpers/screen_matrix.dart';
import 'return_fixture.dart';

void main() {
  for (final width in [360.0, 600.0, 900.0, 1200.0]) {
    for (final direction in TextDirection.values) {
      for (final dark in [false, true]) {
        testWidgets('purchase return editor at $width $direction dark=$dark', (
          tester,
        ) async {
          useTranslations(Locale(direction == TextDirection.rtl ? 'ar' : 'en'));
          sl.registerSingleton<ProductLineDocumentAdapter>(
            const ProductLineDocumentAdapterImpl(),
          );
          addTearDown(() => sl.unregister<ProductLineDocumentAdapter>());
          final editor = ReturnEditorCubit(
            ReturnRepositoryFake(),
            () => ReturnAccess(returnSnapshot()),
            invoiceId: 4,
            warehouse: 2,
            variant: 20,
          );
          addTearDown(editor.close);
          await editor.load();
          await pumpScreenMatrix(
            tester,
            width: width,
            direction: direction,
            dark: dark,
            home: Scaffold(
              body: BlocProvider.value(
                value: editor,
                child: const ReturnDocumentView(),
              ),
            ),
          );
          expect(find.byType(StickySummaryBar), findsOneWidget);
          // Returnable quantity must stay visible inside the editor even when
          // the invoice reference is collapsed on a narrow pane.
          final returnable = find.byKey(const ValueKey(('returnable', 10)));
          expect(returnable, findsOneWidget);
          expect(
            find.descendant(of: returnable, matching: find.text('2')),
            findsOneWidget,
          );
          expect(
            find.byType(AppCollapsible),
            width >= 900 ? findsNothing : findsOneWidget,
          );
          expect(find.byType(SingleChildScrollView), findsOneWidget);
          expect(tester.takeException(), isNull);
        });
      }
    }
  }
}
