import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/features/pricing/price_rules/domain/price_rule_query.dart';
import 'package:accounting_software/app/features/pricing/price_rules/domain/pricing_rule_v2.dart';
import 'package:accounting_software/app/features/pricing/price_rules/presentation/price_rule_list_cubit.dart';
import 'package:accounting_software/app/features/pricing/shared/domain/pricing_repository.dart';
import 'package:accounting_software/app/features/pricing/shared/presentation/pricing_filter_pickers.dart';
import '../../helpers/screen_matrix.dart';
import '../../helpers/localized_app.dart';

class _Repository implements PricingRepository {
  final searches = <String>[];

  @override
  Future<Either<Failure, List<PricingLookupOption>>> getLookup(
    String table, {
    String search = '',
  }) async {
    searches.add(search);
    return Right([
      const PricingLookupOption(id: 7, label: 'Retail', code: 'RTL'),
    ]);
  }

  @override
  Future<Either<Failure, List<PricingRulePriceList>>>
  getActivePricingRuleLists() async => const Right([]);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets('price-list filter preserves remote search through Core picker', (
    tester,
  ) async {
    final repository = _Repository();
    sl.registerSingleton<PricingRepository>(repository);
    final cubit = PriceRuleListCubit(
      repository: repository,
      flashMessages: FlashMessages(),
    );

    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(
          body: PriceRulePriceListFilter(
            query: const PriceRuleQuery(),
            cubit: cubit,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(repository.searches, ['']);
    final picker = tester.widget<CoreEntityPickerField<int>>(
      find.byType(CoreEntityPickerField<int>),
    );
    expect(picker.onQueryChanged, isNotNull);
    picker.onQueryChanged!(
      'retail',
      const {},
      null,
      AppEntitySortDirection.ascending,
    );
    await tester.pumpAndSettle();
    expect(repository.searches, ['', 'retail']);

    await tester.pumpWidget(const SizedBox.shrink());
    await cubit.close();
    await sl.unregister<PricingRepository>();
  });

  testWidgets('pricing filter fits all responsive themes and directions', (
    tester,
  ) async {
    for (final width in [360.0, 600.0, 900.0, 1200.0]) {
      for (final direction in [TextDirection.rtl, TextDirection.ltr]) {
        for (final dark in [false, true]) {
          final repository = _Repository();
          sl.registerSingleton<PricingRepository>(repository);
          final cubit = PriceRuleListCubit(
            repository: repository,
            flashMessages: FlashMessages(),
          );
          await pumpScreenMatrix(
            tester,
            width: width,
            direction: direction,
            dark: dark,
            home: Scaffold(
              body: PriceRulePriceListFilter(
                query: const PriceRuleQuery(),
                cubit: cubit,
              ),
            ),
          );
          expect(find.byType(CoreEntityPickerField<int>), findsOneWidget);
          await tester.pumpWidget(const SizedBox.shrink());
          await cubit.close();
          await sl.unregister<PricingRepository>();
        }
      }
    }
  });
}
