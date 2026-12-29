import 'package:accounting_software/app/core/foundation/product_line/product_line_document_adapter.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/line/product_line_document_adapter_impl.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/domain/access_repository.dart';
import 'package:accounting_software/app/core/access/domain/get_my_access_usecase.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/platform/scan/adapters/keyboard_only_scan_service.dart';
import 'package:accounting_software/app/core/platform/scan/scan.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_scan_input/app_scan_input.dart';
import 'package:accounting_software/app/core/presentation/widgets/sticky_summary_bar/sticky_summary_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/entity_editor/entity_editor.dart';
import 'package:accounting_software/app/features/inventory/adjustments/data/count_repository.dart';
import 'package:accounting_software/app/features/inventory/adjustments/domain/count_catalog.dart';
import 'package:accounting_software/app/features/inventory/transfers/data/transfer_repository.dart';
import 'package:accounting_software/app/features/inventory/transfers/domain/transfer_draft.dart';
import 'package:accounting_software/app/features/inventory/transfers/presentation/transfer_editor_cubit.dart';
import 'package:accounting_software/app/features/inventory/transfers/presentation/transfer_editor_page.dart';
import 'package:accounting_software/app/features/inventory/transfers/presentation/transfer_operation.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import '../../../helpers/localized_app.dart';
import '../../../helpers/screen_matrix.dart';
import 'transfer_domain_test.dart';

class _Access extends Mock implements AccessRepository {}

class _Api extends Fake implements IApiClient {}

const catalog = CountCatalog(
  {
    1: CountVariant(
      id: 1,
      product: 1,
      sku: 'SKU-001',
      name: 'Variant',
      active: true,
    ),
  },
  {1: 'Test product'},
  {},
  {},
);

void main() {
  setUp(
    () => sl.registerSingleton<ProductLineDocumentAdapter>(
      const ProductLineDocumentAdapterImpl(),
    ),
  );
  tearDown(() async => sl.reset());
  for (final width in [360.0, 600.0, 900.0, 1200.0]) {
    for (final direction in TextDirection.values) {
      for (final dark in [false, true]) {
        testWidgets('transfer editor $width $direction dark=$dark', (
          tester,
        ) async {
          useTranslations(Locale(direction == TextDirection.rtl ? 'ar' : 'en'));
          final repo = _Access();
          when(
            repo.getMyAccess,
          ).thenAnswer((_) async => Right(fixtureScope().snapshot!));
          final access = AccessCubit(getMyAccess: GetMyAccessUseCase(repo));
          await access.load();
          sl.registerSingleton<ScanService>(const KeyboardOnlyScanService());
          final api = _Api();
          final editor = TransferEditorCubit(
            TransferRepository(api, CountRepository(api)),
            access,
            catalog,
            TransferDraft(uuid: 'test', from: 1, to: 2)..scan(1),
          );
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
              body: TransferEditorPage(editor: editor, onSaved: (_) {}),
            ),
          );
          expect(find.byType(AppScanInput), findsOneWidget);
          expect(find.byType(StickySummaryBar), findsOneWidget);
          expect(tester.takeException(), isNull);
        });

        for (final receiving in [false, true]) {
          testWidgets(
            'transfer operation $receiving $width $direction dark=$dark',
            (tester) async {
              useTranslations(
                Locale(direction == TextDirection.rtl ? 'ar' : 'en'),
              );
              await pumpScreenMatrix(
                tester,
                width: width,
                direction: direction,
                dark: dark,
                home: Scaffold(
                  body: Builder(
                    builder: (context) => TextButton(
                      child: const Text('Open operation'),
                      onPressed: () => showTransferOperation(
                        context,
                        lines: [line(1)],
                        catalog: catalog,
                        receiving: receiving,
                        damagedAvailable: true,
                        submit: (_, _) async => const EntityEditorSuccess(true),
                      ),
                    ),
                  ),
                ),
              );
              await tester.tap(find.text('Open operation'));
              await tester.pumpAndSettle();
              expect(find.byType(EntityEditor), findsOneWidget);
              expect(find.byType(StickySummaryBar), findsOneWidget);
              expect(tester.takeException(), isNull);
            },
          );
        }
      }
    }
  }
}
