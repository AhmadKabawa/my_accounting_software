import 'package:dartz/dartz.dart' show Either;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/platform/scan/scan.dart';
import 'package:accounting_software/app/core/presentation/design_system/theme/app_theme.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/features/sales/domain/sales_repository.dart';
import 'package:accounting_software/app/features/sales/domain/sales_return.dart';
import 'package:accounting_software/app/features/sales/presentation/localization/sales_keys.dart';
import 'package:accounting_software/app/features/sales/presentation/pages/sales_return_page.dart';

import '../../core/platform/scan/fake_scan_service.dart';
import '../../helpers/localized_app.dart';
import 'sales_fixtures.dart';

void main() {
  testWidgets('return search is available without quick-create access', (
    tester,
  ) async {
    final repository = _CustomerRepository(
      assignment: (allowed: true, canSearch: true, canQuickAdd: false),
    );
    await _openReturn(tester, repository, rtl: false);
    final picker = _picker(SalesKeys.returnCustomer.en);
    expect(
      tester.widget<AppButton>(_button(SalesKeys.credit)).onPressed,
      isNull,
    );
    await _openPicker(tester, picker);
    expect(find.byTooltip(SalesKeys.quickAddCustomer.en), findsNothing);
    final search = find.descendant(
      of: find.byKey(const ValueKey<String>('app-entity-picker-panel')),
      matching: find.byType(EditableText),
    );
    await tester.enterText(search, 'Customer');
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    expect(repository.searches, ['', 'Customer']);
    final option = find.widgetWithText(ListTile, 'Customer option');
    await tester.ensureVisible(option);
    await tester.tap(option);
    await tester.pumpAndSettle();
    expect(tester.widget<CoreEntityPickerField<int>>(picker).selected, [55]);
    expect(
      tester.widget<AppButton>(_button(SalesKeys.credit)).onPressed,
      isNotNull,
    );
    expect(repository.searches, ['', 'Customer', '']);
    expect(repository.creates, isEmpty);
    expect(repository.context.invoice.customerId, isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('quick-create can select the new ID with no search access', (
    tester,
  ) async {
    final repository = _CustomerRepository(
      assignment: (allowed: true, canSearch: false, canQuickAdd: true),
    );
    await _openReturn(tester, repository, rtl: true);
    final picker = _picker(SalesKeys.returnCustomer.ar);
    await _openPicker(tester, picker);
    await tester.tap(find.byTooltip(SalesKeys.quickAddCustomer.ar));
    await tester.pumpAndSettle();
    await tester.enterText(_input(SalesKeys.customerName), 'سارة');
    await tester.enterText(_input(SalesKeys.customerPhone), '٠٩٩٩٠٠٠٠٠٠');
    await tester.pumpAndSettle();
    expect(
      tester.widget<AppButton>(_button(CommonKeys.save)).onPressed,
      isNotNull,
    );
    await tester.ensureVisible(_button(CommonKeys.save));
    await tester.tap(_button(CommonKeys.save));
    await tester.pumpAndSettle();
    expect(repository.searches, isEmpty);
    expect(repository.creates, [
      (name: 'سارة', phone: '0999000000', canRead: false),
    ]);
    expect(tester.widget<CoreEntityPickerField<int>>(picker).selected, [56]);
    expect(
      tester.widget<AppButton>(_button(SalesKeys.credit)).onPressed,
      isNotNull,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'a named invoice keeps its original customer even with assignment grants',
    (tester) async {
      final repository = _CustomerRepository(
        named: true,
        assignment: (allowed: true, canSearch: true, canQuickAdd: true),
      );
      await _openReturn(tester, repository, rtl: false);
      expect(_picker(SalesKeys.returnCustomer.en), findsNothing);
      expect(find.text('زينة'), findsWidgets);
      expect(repository.searches, isEmpty);
      expect(repository.context.invoice.customerId, 3);
    },
  );
}

Finder _picker(String label) => find.byWidgetPredicate(
  (widget) => widget is CoreEntityPickerField<int> && widget.label == label,
);

Finder _button(AppKey key) => find.byWidgetPredicate(
  (widget) => widget is AppButton && widget.labelKey == key,
);

Finder _input(AppKey key) => find.descendant(
  of: find.byWidgetPredicate(
    (widget) => widget is AppTextField && widget.labelKey == key,
  ),
  matching: find.byType(EditableText),
);

Future<void> _openPicker(WidgetTester tester, Finder picker) async {
  final field = find
      .descendant(of: picker, matching: find.byType(InkWell))
      .first;
  await tester.ensureVisible(field);
  await tester.tap(field);
  await tester.pumpAndSettle();
}

Future<void> _openReturn(
  WidgetTester tester,
  SalesRepository repository, {
  required bool rtl,
}) async {
  final locale = Locale(rtl ? 'ar' : 'en');
  useTranslations(locale);
  setScreenSize(tester, Size(rtl ? 360 : 1200, 900));
  sl.registerSingleton(repository);
  sl.registerSingleton<ScanService>(FakeScanService());
  addTearDown(sl.reset);
  await tester.pumpWidget(
    buildTestApp(
      locale: locale,
      direction: rtl ? TextDirection.rtl : TextDirection.ltr,
      theme: rtl ? AppTheme.dark() : AppTheme.light(),
      home: const Scaffold(body: SalesReturnPage(id: 11)),
    ),
  );
  await tester.pumpAndSettle();
}

class _CustomerRepository extends TestSalesRepository {
  _CustomerRepository({
    required ReturnCustomerAssignment assignment,
    bool named = false,
  }) : super(
         context: salesReturnFixture(
           [
             returnLineFixture(
               5,
               'SKU-1234',
               '01234',
               productId: 1,
               variantId: 4,
             ),
           ],
           assignment: assignment,
           original: named
               ? invoice
               : salesInvoiceFixture(customerId: null, customer: null),
         ),
       );

  final searches = <String>[];
  final creates = <({String name, String phone, bool canRead})>[];

  @override
  Future<Either<Failure, PaginatedResult<ReturnCustomer>>> returnCustomers({
    required String search,
    required int page,
  }) {
    searches.add(search);
    return super.returnCustomers(search: search, page: page);
  }

  @override
  Future<Either<Failure, ReturnCustomer>> quickAddReturnCustomer({
    required String name,
    required String phone,
    required bool canRead,
  }) {
    creates.add((name: name, phone: phone, canRead: canRead));
    return super.quickAddReturnCustomer(
      name: name,
      phone: phone,
      canRead: canRead,
    );
  }
}
