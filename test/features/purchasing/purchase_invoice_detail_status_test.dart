import 'package:dartz/dartz.dart';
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
import 'package:accounting_software/app/core/presentation/design_system/theme/app_theme.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoices_repository.dart';
import 'package:accounting_software/app/features/purchasing/invoices/presentation/cubit/purchase_invoice_editor_cubit.dart';
import 'package:accounting_software/app/features/purchasing/invoices/presentation/localization/purchasing_invoice_keys.dart';
import 'package:accounting_software/app/features/purchasing/invoices/presentation/pages/purchase_invoice_details_screen.dart';

import '../../helpers/localized_app.dart';

class _Access implements AccessRepository {
  _Access(this.snapshot);
  final AccessSnapshot snapshot;

  @override
  Future<Either<Failure, AccessSnapshot>> getMyAccess() async =>
      Right(snapshot);
}

class _Invoices extends Fake implements PurchaseInvoicesRepository {
  _Invoices(this.failure);
  final Failure failure;
  int reads = 0;

  @override
  Future<Either<Failure, PurchaseInvoice>> getInvoice(int id) async {
    reads++;
    return Left(failure);
  }
}

void main() {
  for (final width in [360.0, 600.0, 900.0, 1200.0]) {
    for (final rtl in [false, true]) {
      for (final dark in [false, true]) {
        for (final status in [
          PurchasingInvoiceKeys.detailPermissionDenied,
          PurchasingInvoiceKeys.detailBranchDenied,
          PurchasingInvoiceKeys.detailNotFound,
          PurchasingInvoiceKeys.detailLoadFailed,
        ]) {
          testWidgets('$status $width rtl=$rtl dark=$dark', (tester) async {
            final locale = Locale(rtl ? 'ar' : 'en');
            useTranslations(locale);
            setScreenSize(tester, Size(width, 900));
            final snapshot = AccessSnapshot(
              userId: 'user',
              username: 'user',
              email: null,
              isSuperAdmin: false,
              roles: const [],
              permissions: {
                if (status != PurchasingInvoiceKeys.detailPermissionDenied)
                  const Permission('accounting.view'),
              },
              branches: [
                if (status != PurchasingInvoiceKeys.detailBranchDenied)
                  const AccessBranch(
                    id: 1,
                    code: 'A',
                    name: 'A',
                    canView: true,
                    canOperate: false,
                  ),
              ],
              warehouses: const [],
              posTerminals: const [],
            );
            final access = AccessCubit(
              getMyAccess: GetMyAccessUseCase(_Access(snapshot)),
            );
            await access.load();
            addTearDown(access.close);
            final repo = _Invoices(
              status == PurchasingInvoiceKeys.detailNotFound
                  ? const NotFoundFailure()
                  : const NetworkFailure(),
            );
            sl.registerFactory<PurchaseInvoiceEditorCubit>(
              () => PurchaseInvoiceEditorCubit(
                repository: repo,
                readAccess: () => snapshot,
              ),
            );
            addTearDown(() => sl.unregister<PurchaseInvoiceEditorCubit>());
            await tester.pumpWidget(
              buildTestApp(
                locale: locale,
                direction: rtl ? TextDirection.rtl : TextDirection.ltr,
                theme: dark ? AppTheme.dark() : AppTheme.light(),
                home: BlocProvider.value(
                  value: access,
                  child: const Scaffold(
                    body: PurchaseInvoiceDetailsScreen(id: 9),
                  ),
                ),
              ),
            );
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
            expect(find.text(rtl ? status.ar : status.en), findsOneWidget);
            expect(
              find.text(
                rtl
                    ? PurchasingInvoiceKeys.paymentVoucher.ar
                    : PurchasingInvoiceKeys.paymentVoucher.en,
              ),
              findsNothing,
            );
            expect(
              repo.reads,
              status == PurchasingInvoiceKeys.detailNotFound ||
                      status == PurchasingInvoiceKeys.detailLoadFailed
                  ? 1
                  : 0,
            );
          });
        }
      }
    }
  }
}
