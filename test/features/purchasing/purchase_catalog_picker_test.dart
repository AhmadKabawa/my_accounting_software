import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/presentation/design_system/tokens/app_motion.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice_reference_data.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice_reference_repository.dart';
import 'package:accounting_software/app/features/purchasing/invoices/presentation/localization/purchase_entry_keys.dart';
import 'package:accounting_software/app/features/purchasing/invoices/presentation/widgets/form/purchase_product_picker.dart';

import '../../helpers/localized_app.dart';

typedef _ProductPage = Either<Failure, PaginatedResult<PurchaseProductOption>>;

class _Catalog extends Fake implements PurchaseInvoiceReferenceRepository {
  final requests = <(String, int), Completer<_ProductPage>>{};

  @override
  Future<_ProductPage> products({
    required String search,
    required int page,
    Set<int> brandIds = const {},
    Set<int> typeIds = const {},
  }) {
    final pending = Completer<_ProductPage>();
    requests[(search, page)] = pending;
    return pending.future;
  }

  @override
  Future<Either<Failure, PurchaseProductFilters>> productFilters() async =>
      const Right((brands: [], types: []));
}

_ProductPage _page(int page, PurchaseProductOption product) => Right(
  PaginatedResult(
    items: [product],
    totalCount: 2,
    currentPage: page,
    totalPages: 2,
  ),
);

void main() {
  testWidgets('catalog ignores stale searches and retries the same page', (
    tester,
  ) async {
    const locale = Locale('en');
    useTranslations(locale);
    setScreenSize(tester, const Size(600, 900));
    final catalog = _Catalog();
    await tester.pumpWidget(
      buildTestApp(
        locale: locale,
        direction: TextDirection.ltr,
        home: Scaffold(
          body: SingleChildScrollView(
            child: PurchaseProductPicker(
              references: catalog,
              enabled: true,
              onSelected: (_) {},
            ),
          ),
        ),
      ),
    );
    await tester.enterText(find.byType(EditableText), 'Coat');
    await tester.pump(AppMotionDuration.base.value);
    await tester.pump();
    catalog.requests[('Coat', 1)]!.complete(
      _page(1, const PurchaseProductOption(id: 1, name: 'Wool coat')),
    );
    await tester.pumpAndSettle();
    catalog.requests[('', 1)]!.complete(
      _page(1, const PurchaseProductOption(id: 8, name: 'Old search result')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Wool coat'), findsOneWidget);
    expect(find.text('Old search result'), findsNothing);

    await tester.tap(find.text(PurchaseEntryKeys.moreProducts.en));
    await tester.pump();
    final failedPage = catalog.requests[('Coat', 2)]!;
    failedPage.complete(const Left(NetworkFailure()));
    await tester.pumpAndSettle();
    expect(find.text('Wool coat'), findsOneWidget);
    await tester.tap(find.text(CommonKeys.retry.en));
    await tester.pump();
    final retriedPage = catalog.requests[('Coat', 2)]!;
    expect(retriedPage, isNot(same(failedPage)));
    retriedPage.complete(
      _page(2, const PurchaseProductOption(id: 2, name: 'Rain coat')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Wool coat'), findsOneWidget);
    expect(find.text('Rain coat'), findsOneWidget);
    expect(find.text(PurchaseEntryKeys.moreProducts.en), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
