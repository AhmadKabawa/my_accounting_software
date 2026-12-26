import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/domain/access_repository.dart';
import 'package:accounting_software/app/core/access/domain/get_my_access_usecase.dart';
import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/entity_editor/entity_editor.dart';
import 'package:accounting_software/app/features/finance/balance_adjustments/presentation/adjustment_editor.dart';
import 'package:accounting_software/app/features/finance/balance_adjustments/presentation/adjustment_keys.dart';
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
      testWidgets('adjustment editor defaults $width $direction', (
        tester,
      ) async {
        setScreenSize(tester, Size(width, 900));
        final locale = direction == TextDirection.rtl
            ? const Locale('ar')
            : const Locale('en');
        useTranslations(locale);
        final repo = _Access();
        when(repo.getMyAccess).thenAnswer(
          (_) async => Right(
            AccessSnapshot(
              userId: 'u',
              username: 'test',
              email: null,
              isSuperAdmin: false,
              roles: [],
              permissions: {
                const Permission('balance.adjust'),
                Permissions.parties.view,
              },
              branches: [],
              warehouses: [],
              posTerminals: [],
            ),
          ),
        );
        final access = AccessCubit(getMyAccess: GetMyAccessUseCase(repo));
        await access.load();
        final repository = _Repository(), lookups = _Lookups();
        when(() => lookups.parties(activeOnly: true)).thenAnswer(
          (_) async => const Right([AdjustmentOption(1, 'Party A')]),
        );
        when(() => lookups.currencies(activeOnly: true)).thenAnswer(
          (_) async => const Right([
            AdjustmentCurrency(2, 'USD', 2),
            AdjustmentCurrency(3, 'EUR', 2),
          ]),
        );
        when(() => lookups.reasons()).thenAnswer(
          (_) async => const Right([AdjustmentOption(4, 'Reason A')]),
        );
        when(() => lookups.lastReason('u')).thenAnswer((_) async => null);
        await tester.pumpWidget(
          buildTestApp(
            locale: locale,
            direction: direction,
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () => showAdjustmentEditor(
                    context,
                    access: access,
                    repository: repository,
                    lookups: lookups,
                  ),
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Open'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.byType(EntityEditor), findsOneWidget);
        final editor = tester.widget<EntityEditor>(find.byType(EntityEditor));
        expect(editor.config.canSave, isFalse);
        final pickers = tester.widgetList<CoreEntityPickerField<int>>(
          find.byType(CoreEntityPickerField<int>),
        );
        final currency = pickers.singleWhere(
          (p) => p.label == AdjustmentKeys.currency.tr(),
        );
        final party = pickers.singleWhere(
          (p) => p.label == AdjustmentKeys.party.tr(),
        );
        final reason = pickers.singleWhere(
          (p) => p.label == AdjustmentKeys.reason.tr(),
        );
        expect(currency.selected, isEmpty);
        expect(party.selected, isEmpty);
        expect(reason.selected, [4]);
        final amount = tester
            .widgetList<AppTextField>(find.byType(AppTextField))
            .singleWhere((f) => f.labelKey == AdjustmentKeys.amount);
        expect(amount.controller.text, isEmpty);
        final sides = tester
            .widgetList<AppButton>(find.byType(AppButton))
            .where(
              (button) =>
                  button.labelKey == AdjustmentKeys.debit ||
                  button.labelKey == AdjustmentKeys.credit,
            )
            .toList();
        expect(sides, hasLength(2));
        expect(
          sides.every((button) => button.variant == AppButtonVariant.outlined),
          isTrue,
        );
        verifyZeroInteractions(repository);
        await tester.pumpWidget(const SizedBox.shrink());
        await access.close();
      });

      testWidgets('adjustments $width $direction', (tester) async {
        setScreenSize(tester, Size(width, 900));
        final locale = direction == TextDirection.rtl
            ? const Locale('ar')
            : const Locale('en');
        useTranslations(locale);
        final accessRepo = _Access();
        when(accessRepo.getMyAccess).thenAnswer(
          (_) async => Right(
            AccessSnapshot(
              userId: 'u',
              username: 'test',
              email: null,
              isSuperAdmin: false,
              roles: [],
              permissions: {Permissions.finance.view, Permissions.parties.view},
              branches: [],
              warehouses: [],
              posTerminals: [],
            ),
          ),
        );
        final access = AccessCubit(getMyAccess: GetMyAccessUseCase(accessRepo));
        await access.load();
        final settings = _Settings();
        when(
          () => settings.getViewMode(
            any(),
            deviceClass: any(named: 'deviceClass'),
          ),
        ).thenAnswer((_) async => null);
        sl.registerSingleton<AppSettingsManager>(settings);
        addTearDown(() async {
          await sl.unregister<AppSettingsManager>();
          await access.close();
        });
        final repository = _Repository(), lookups = _Lookups();
        when(() => lookups.parties(activeOnly: false)).thenAnswer(
          (_) async => const Right([AdjustmentOption(1, 'Party A')]),
        );
        when(() => lookups.currencies(activeOnly: false)).thenAnswer(
          (_) async => const Right([AdjustmentCurrency(2, 'USD', 2)]),
        );
        when(
          () => repository.count(any()),
        ).thenAnswer((_) async => const Right(1));
        when(
          () => repository.list(any(), cancelToken: any(named: 'cancelToken')),
        ).thenAnswer(
          (_) async => Right(
            PaginatedResult(
              items: [
                BalanceAdjustment(
                  id: 1,
                  number: 'ADJ-1',
                  partyId: 1,
                  partyName: 'Party A',
                  currency: const AdjustmentCurrency(2, 'USD', 2),
                  side: AdjustmentSide.debit,
                  amount: Money.parse('12', 2),
                  reasonId: 1,
                  reason: 'Reason A',
                  status: 'POSTED',
                  date: DateTime(2026, 12, 26),
                ),
              ],
              totalCount: 1,
              currentPage: 1,
              totalPages: 1,
            ),
          ),
        );
        await tester.pumpWidget(
          buildTestApp(
            locale: locale,
            direction: direction,
            home: Scaffold(
              body: AdjustmentsPage(
                access: access,
                repository: repository,
                lookups: lookups,
                messages: FlashMessages(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('ADJ-1'), findsWidgets);
        await tester.pumpWidget(const SizedBox.shrink());
      });
    }
  }
}
