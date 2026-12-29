import 'package:accounting_software/app/core/foundation/product_line/product_line_document_adapter.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/line/product_line_document_adapter_impl.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/tasks/product_task_keys.dart';
import 'package:accounting_software/app/core/presentation/design_system/theme/app_theme.dart';
import 'package:dartz/dartz.dart' show Either, Right;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/domain/access_repository.dart';
import 'package:accounting_software/app/core/access/domain/get_my_access_usecase.dart';
import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/platform/scan/scan.dart';
import 'package:accounting_software/app/core/platform/scan/scan_service_factory.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/storage/shared_preferences/app_settings_manager.dart';
import 'package:accounting_software/app/features/sales/domain/sales_repository.dart';
import 'package:accounting_software/app/features/sales/presentation/localization/sales_keys.dart';
import 'package:accounting_software/app/features/sales/presentation/pages/sales_history_page.dart';
import 'package:accounting_software/app/features/sales/presentation/pages/sales_return_page.dart';

import '../../helpers/localized_app.dart';
import '../../helpers/memory_storage.dart';
import 'sales_fixtures.dart';

void main() {
  testWidgets('S80-AC1 sends invoice number to the paged search', (
    tester,
  ) async {
    const locale = Locale('en');
    useTranslations(locale);
    setScreenSize(tester, const Size(1200, 900));
    final repository = TestSalesRepository();
    sl.registerSingleton<SalesRepository>(repository);
    sl.registerSingleton<FlashMessages>(FlashMessages());
    sl.registerSingleton<AppSettingsManager>(
      AppSettingsManager(storage: MemoryStorage()),
    );
    addTearDown(() async {
      await sl.unregister<AppSettingsManager>();
      await sl.unregister<FlashMessages>();
      await sl.unregister<SalesRepository>();
    });
    final access = AccessCubit(getMyAccess: GetMyAccessUseCase(_SalesAccess()));
    await access.load();
    addTearDown(access.close);
    await tester.pumpWidget(
      buildTestApp(
        locale: locale,
        direction: TextDirection.ltr,
        home: BlocProvider.value(
          value: access,
          child: const Scaffold(body: SalesHistoryPage()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final search = find.descendant(
      of: find.byWidgetPredicate(
        (w) => w is AppTextField && w.hintKey == SalesKeys.searchInvoice,
      ),
      matching: find.byType(EditableText),
    );
    await tester.enterText(search, 'INV-1234');
    await tester.pump(searchDebounceDuration);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(
      repository.searchQueries.any(
        (query) =>
            query.search == 'INV-1234' && !query.returns && query.page == 1,
      ),
      isTrue,
    );
    expect(find.text('INV-1234'), findsWidgets);
  });

  for (final width in [360.0, 600.0, 900.0, 1200.0]) {
    for (final rtl in [false, true]) {
      for (final dark in [false, true]) {
        testWidgets(
          'scan reveals a variant and retains its reason at $width rtl=$rtl dark=$dark',
          (tester) async {
            final locale = Locale(rtl ? 'ar' : 'en');
            useTranslations(locale);
            setScreenSize(tester, Size(width, 900));
            sl.registerSingleton<SalesRepository>(
              TestSalesRepository(
                context: salesReturnFixture([
                  returnLineFixture(
                    5,
                    'SKU-1234',
                    '01234',
                    productId: 10,
                    variantId: 11,
                  ),
                  returnLineFixture(
                    6,
                    'SKU-5678',
                    '05678',
                    productId: 10,
                    variantId: 12,
                  ),
                ]),
              ),
            );
            sl.registerSingleton<ScanService>(ScanServiceFactory.create());
            sl.registerSingleton<ProductLineDocumentAdapter>(
              const ProductLineDocumentAdapterImpl(),
            );
            addTearDown(() async {
              await sl.unregister<ScanService>();
              await sl.unregister<ProductLineDocumentAdapter>();
              await sl.unregister<SalesRepository>();
            });
            await tester.pumpWidget(
              buildTestApp(
                locale: locale,
                theme: dark ? AppTheme.dark() : AppTheme.light(),
                direction: rtl ? TextDirection.rtl : TextDirection.ltr,
                home: const Scaffold(body: SalesReturnPage(id: 11)),
              ),
            );
            await tester.pumpAndSettle();
            final scan = find.descendant(
              of: find.byWidgetPredicate(
                (w) => w is AppTextField && w.labelKey == SalesKeys.barcode,
              ),
              matching: find.byType(EditableText),
            );
            final reason = find.byWidgetPredicate(
              (w) => w is AppTextField && w.labelKey == SalesKeys.reason,
            );
            expect(reason, findsNothing);

            Future<void> scanVariant() async {
              await tester.ensureVisible(scan);
              await tester.enterText(scan, '05678');
              await tester.testTextInput.receiveAction(TextInputAction.done);
              await tester.pumpAndSettle();
            }

            await scanVariant();
            expect(reason, findsOneWidget);
            final input = find.descendant(
              of: reason,
              matching: find.byType(EditableText),
            );
            await tester.ensureVisible(input);
            await tester.enterText(input, 'Customer changed size');
            final collapse = find.byTooltip(
              rtl
                  ? ProductTaskKeys.collapseVariants.ar
                  : ProductTaskKeys.collapseVariants.en,
            );
            await tester.ensureVisible(collapse);
            await tester.tap(collapse);
            await tester.pumpAndSettle();
            expect(reason, findsNothing);
            await scanVariant();
            expect(
              tester.widget<EditableText>(input).controller.text,
              'Customer changed size',
            );
            expect(tester.takeException(), isNull);
          },
        );
      }
    }
  }
}

class _SalesAccess implements AccessRepository {
  @override
  Future<Either<Failure, AccessSnapshot>> getMyAccess() async => const Right(
    AccessSnapshot(
      userId: 'cashier',
      username: 'cashier',
      email: null,
      isSuperAdmin: false,
      roles: [],
      permissions: {Permission('sales.view'), Permission('sales.return')},
      branches: [
        AccessBranch(
          id: 2,
          code: 'DM',
          name: 'Damascus',
          canView: true,
          canOperate: true,
        ),
      ],
      warehouses: [],
      posTerminals: [],
    ),
  );
}
