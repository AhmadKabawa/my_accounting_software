import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/domain/access_repository.dart';
import 'package:accounting_software/app/core/access/domain/get_my_access_usecase.dart';
import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/core/storage/shared_preferences/app_settings_manager.dart';
import 'package:accounting_software/app/features/finance/balance_adjustments/data/adjustment_repository.dart';
import 'package:accounting_software/app/features/finance/balance_adjustments/data/adjustment_lookups.dart';
import 'package:accounting_software/app/features/finance/balance_adjustments/domain/adjustment_query.dart';
import 'package:accounting_software/app/features/finance/balance_adjustments/domain/balance_adjustment.dart';
import 'package:accounting_software/app/features/finance/balance_adjustments/presentation/adjustments_page.dart';
import '../../../helpers/localized_app.dart';

class _Access extends Mock implements AccessRepository {}
class _Settings extends Mock implements AppSettingsManager {}
class _Repository extends Mock implements AdjustmentRepository {}
class _Lookups extends Mock implements AdjustmentLookups {}

void main() {
  setUpAll(() => registerFallbackValue(const AdjustmentQuery()));
  for (final width in [360.0, 600.0, 900.0, 1200.0]) {
    for (final direction in TextDirection.values) {
      testWidgets('adjustments $width $direction', (tester) async {
        setScreenSize(tester, Size(width, 900));
        final locale = direction == TextDirection.rtl ? const Locale('ar') : const Locale('en');
        useTranslations(locale);
        final accessRepo = _Access();
        when(accessRepo.getMyAccess).thenAnswer((_) async => Right(AccessSnapshot(
          userId: 'u', username: 'test', email: null, isSuperAdmin: false,
          roles: [], permissions: {Permissions.finance.view, Permissions.parties.view},
          branches: [], warehouses: [], posTerminals: [],
        )));
        final access = AccessCubit(getMyAccess: GetMyAccessUseCase(accessRepo));
        await access.load();
        final settings = _Settings();
        when(() => settings.getViewMode(any(), deviceClass: any(named: 'deviceClass')))
          .thenAnswer((_) async => null);
        sl.registerSingleton<AppSettingsManager>(settings);
        addTearDown(() async { await sl.unregister<AppSettingsManager>(); await access.close(); });
        final repository = _Repository(), lookups = _Lookups();
        when(() => lookups.parties(activeOnly: false)).thenAnswer((_) async =>
          const Right([AdjustmentOption(1, 'Party A')]));
        when(() => lookups.currencies(activeOnly: false)).thenAnswer((_) async =>
          const Right([AdjustmentCurrency(2, 'USD', 2)]));
        when(() => repository.count(any())).thenAnswer((_) async => const Right(1));
        when(() => repository.list(any(), cancelToken: any(named: 'cancelToken')))
          .thenAnswer((_) async => Right(PaginatedResult(items: [
            BalanceAdjustment(id: 1, number: 'ADJ-1', partyId: 1, partyName: 'Party A',
              currency: const AdjustmentCurrency(2, 'USD', 2), side: AdjustmentSide.debit,
              amount: Money.parse('12', 2), reasonId: 1, reason: 'Reason A',
              status: 'POSTED', date: DateTime(2026, 12, 26)),
          ], totalCount: 1, currentPage: 1, totalPages: 1)));
        await tester.pumpWidget(buildTestApp(locale: locale, direction: direction,
          home: Scaffold(body: AdjustmentsPage(access: access, repository: repository,
            lookups: lookups, messages: FlashMessages()))));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('ADJ-1'), findsWidgets);
        await tester.pumpWidget(const SizedBox.shrink());
      });
    }
  }
}
