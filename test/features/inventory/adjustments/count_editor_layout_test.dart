import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/domain/access_repository.dart';
import 'package:accounting_software/app/core/access/domain/get_my_access_usecase.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/foundation/product_line/product_line_document_adapter.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/platform/scan/adapters/keyboard_only_scan_service.dart';
import 'package:accounting_software/app/core/platform/scan/scan.dart';
import 'package:accounting_software/app/core/routing/unsaved_changes_guard.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_scan_input/app_scan_input.dart';
import 'package:accounting_software/app/core/presentation/widgets/sticky_summary_bar/sticky_summary_bar.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/line/product_line_document_adapter_impl.dart';
import 'package:accounting_software/app/features/inventory/adjustments/data/count_repository.dart';
import 'package:accounting_software/app/features/inventory/adjustments/domain/count_catalog.dart';
import 'package:accounting_software/app/features/inventory/adjustments/domain/stock_adjustment.dart';
import 'package:accounting_software/app/features/inventory/adjustments/presentation/count_editor_cubit.dart';
import 'package:accounting_software/app/features/inventory/adjustments/presentation/count_editor_page.dart';
import 'package:dartz/dartz.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import '../../../helpers/localized_app.dart';
import '../../../helpers/screen_matrix.dart';
import 'count_domain_test.dart' show fixtureScope;

class _Access extends Mock implements AccessRepository {}

class _Api extends Fake implements IApiClient {}

void main() {
  for (final width in [360.0, 600.0, 900.0, 1200.0]) {
    for (final direction in TextDirection.values) {
      for (final dark in [false, true]) {
        testWidgets('B7 editor $width $direction dark=$dark', (tester) async {
          useTranslations(Locale(direction == TextDirection.rtl ? 'ar' : 'en'));
          final repo = _Access();
          when(
            repo.getMyAccess,
          ).thenAnswer((_) async => Right(fixtureScope().snapshot!));
          final access = AccessCubit(getMyAccess: GetMyAccessUseCase(repo));
          await access.load();
          sl.registerSingleton<ScanService>(const KeyboardOnlyScanService());
          sl.registerSingleton<ProductLineDocumentAdapter>(
            const ProductLineDocumentAdapterImpl(),
          );
          const catalog = CountCatalog(
            {
              1: CountVariant(
                id: 1,
                product: 1,
                sku: 'LONG-SKU-001',
                name: 'Variant',
                active: true,
                unitId: 1,
                unit: 'pcs',
              ),
              2: CountVariant(
                id: 2,
                product: 1,
                sku: 'LONG-SKU-002',
                name: 'Variant',
                active: true,
                unitId: 2,
                unit: 'kg',
              ),
            },
            {1: 'Counted product'},
            {},
            {},
          );
          final editor = CountEditorCubit(
            CountRepository(_Api()),
            access,
            catalog,
            CountDraft(
              uuid: CountDraft.newUuid(),
              warehouse: 1,
              date: CountDates.today(),
              initial: [
                CountLine(
                  variantId: 1,
                  expected: Decimal.one,
                  counted: Decimal.zero,
                ),
                CountLine(
                  variantId: 2,
                  expected: Decimal.one,
                  counted: Decimal.parse('2'),
                ),
              ],
            ),
          )..balancesReady = true;
          final guard = UnsavedChangesGuard();
          addTearDown(() async {
            await editor.close();
            await access.close();
            await sl.reset();
          });
          await pumpScreenMatrix(
            tester,
            width: width,
            direction: direction,
            dark: dark,
            home: Scaffold(
              body: UnsavedChangesGuardScope(
                guard: guard,
                activeBranchIndex: 4,
                child: CountEditorPage(
                  editor: editor,
                  onSaved: (_, _) {},
                  onDelete: (_) async => null,
                ),
              ),
            ),
          );
          expect(find.byType(AppScanInput), findsOneWidget);
          expect(find.byType(StickySummaryBar), findsOneWidget);
          editor.setBusy(true);
          await tester.pump();
          expect(guard.dirtyBranches, {4});
          expect(await guard.confirmBranch(4), isFalse);
          editor.setBusy(false);
          await tester.pump();
          expect(guard.dirtyBranches, isEmpty);
          await tester.pumpWidget(const SizedBox.shrink());
          guard.dispose();
        });
      }
    }
  }
}
