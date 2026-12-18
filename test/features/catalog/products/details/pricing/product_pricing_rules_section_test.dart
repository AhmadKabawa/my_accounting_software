import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/contracts/pricing/pricing_rule_target_actions.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/presentation/design_system/theme/app_theme.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_row_actions/app_row_actions.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/widgets/catalog_entity_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/data/in_memory_pricing_rules_repository.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/pricing_rules_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/pricing_rules_repository.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/sections/product_pricing_rules_management_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/product_details_entity_picker_factory.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_pricing_lookup.dart';
import '../../../../../helpers/localized_app.dart';

class _RuleTargets implements PricingRuleTargetActions {
  final added = <(int, String, int)>[];

  @override
  Future<Either<Failure, Unit>> addRuleTarget(
    int ruleId,
    String type,
    int id,
  ) async {
    added.add((ruleId, type, id));
    return const Right(unit);
  }

  @override
  Future<Either<Failure, bool>> canRemoveProductTarget(
    int ruleId,
    int productId,
  ) async => const Right(true);

  @override
  Future<Either<Failure, Unit>> removeRuleTarget(
    int ruleId,
    String type,
    int id,
  ) async => const Right(unit);
}

void main() {
  setUp(() async {
    await sl.reset();
    final repository = InMemoryPricingRulesRepository();
    sl.registerSingleton<PricingRulesRepository>(repository);
    sl.registerFactory<PricingRulesCubit>(() => PricingRulesCubit(repository));
    sl.registerLazySingleton<ProductDetailsEntityPickerFactory>(
      ProductDetailsEntityPickerFactoryImpl.new,
    );
  });

  tearDown(() async {
    await sl.reset();
  });

  testWidgets(
    'confirms the count of other targets before linking a shared rule',
    (tester) async {
      useTranslations(const Locale('en'));
      final targets = _RuleTargets();
      sl.registerSingleton<PricingRuleTargetActions>(targets);
      var refreshed = 0;
      await tester.pumpWidget(
        buildTestApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: ProductPricingRulesManagementSection(
                productId: 99,
                priceLists: const [],
                applicableRuleIds: const {},
                assignments: const [],
                canManage: true,
                onRefresh: () async {
                  refreshed++;
                },
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      tester
          .widget<CatalogEntityPickerField<int>>(
            find.byType(CatalogEntityPickerField<int>),
          )
          .onChanged([3]);
      await tester.pump();
      await tester.tap(find.text('Apply to product'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'This rule is shared with 3 other targets. Editing it affects all of them.',
        ),
        findsOneWidget,
      );
      expect(targets.added, isEmpty);
      await tester.tap(find.text('Confirm'));
      await tester.pumpAndSettle();
      expect(targets.added, [(3, 'product', 99)]);
      expect(refreshed, 1);
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('renders pricing rules and keeps the system rule locked', (
    tester,
  ) async {
    useTranslations(const Locale('ar'));
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1200, 1000);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      buildTestApp(
        direction: TextDirection.rtl,
        locale: const Locale('ar'),
        home: const Scaffold(
          body: SingleChildScrollView(
            child: ProductPricingRulesManagementSection(
              productId: 245,
              applicableRuleIds: {2, 3},
              assignments: [
                ProductRuleAssignment(
                  ruleId: 1,
                  hasDirectTarget: false,
                  isSystem: true,
                  priceListIds: [1, 2],
                  winningPriceListIds: [1],
                ),
                ProductRuleAssignment(
                  ruleId: 2,
                  hasDirectTarget: false,
                  matchedVia: ['category'],
                  priceListIds: [1],
                  winningPriceListIds: [1],
                ),
                ProductRuleAssignment(
                  ruleId: 3,
                  hasDirectTarget: true,
                  matchedVia: ['product'],
                  priceListIds: [1, 3],
                  winningPriceListIds: [3],
                ),
              ],
              priceLists: [
                ProductPricingPriceList(
                  id: 1,
                  name: 'مفرق',
                  currencyId: 1,
                  currencyCode: 'USD',
                  currencyName: 'US Dollar',
                  priceType: 'retail',
                  isDefault: true,
                  isActive: true,
                ),
              ],
              canManage: true,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(AppText), findsWidgets);
    expect(find.text('القواعد المنطبقة على هذا المنتج'), findsOneWidget);
    expect(find.text('قاعدة النظام العامة'), findsOneWidget);
    expect(find.text('موروثة'), findsOneWidget);
    expect(find.text('قاعدة عامة'), findsOneWidget);
    expect(find.text('القوائم التي تفوز فيها: مفرق'), findsNWidgets(2));
    expect(find.text('أحذية كرة القدم'), findsOneWidget);
    final mandatoryY = tester
        .getTopLeft(find.text('قاعدة الحد الأدنى الإلزامية').first)
        .dy;
    final productY = tester.getTopLeft(find.text('أحذية كرة القدم')).dy;
    final systemY = tester.getTopLeft(find.text('قاعدة النظام العامة')).dy;
    expect(mandatoryY, lessThan(productY));
    expect(productY, lessThan(systemY));
    expect(find.byType(AppRowActions), findsNWidgets(3));
    expect(tester.takeException(), isNull);

    expect(find.text('ابحث عن قاعدة موجودة'), findsOneWidget);
    expect(find.byType(CatalogEntityPickerField<int>), findsOneWidget);
    expect(find.text('كل القواعد'), findsNothing);
    expect(find.text('تطبيق على المنتج'), findsOneWidget);
    expect(find.text('تعديل'), findsNothing);
    expect(find.text('حذف'), findsNothing);
    expect(find.text('تعطيل'), findsNothing);
  });

  testWidgets(
    'rules section has no overflow across width, direction and theme matrix',
    (tester) async {
      for (final width in [360.0, 600.0, 900.0, 1200.0]) {
        for (final direction in [TextDirection.rtl, TextDirection.ltr]) {
          for (final theme in [AppTheme.light(), AppTheme.dark()]) {
            useTranslations(
              Locale(direction == TextDirection.rtl ? 'ar' : 'en'),
            );
            tester.view.devicePixelRatio = 1;
            tester.view.physicalSize = Size(width, 1200);
            await tester.pumpWidget(
              buildTestApp(
                direction: direction,
                theme: theme,
                locale: Locale(direction == TextDirection.rtl ? 'ar' : 'en'),
                home: const Scaffold(
                  body: SingleChildScrollView(
                    child: ProductPricingRulesManagementSection(
                      productId: 245,
                      priceLists: [],
                      applicableRuleIds: {},
                      assignments: const [],
                      canManage: false,
                    ),
                  ),
                ),
              ),
            );
            await tester.pumpAndSettle();
            expect(
              tester.takeException(),
              isNull,
              reason: 'width $width, direction $direction',
            );
          }
        }
      }
      addTearDown(tester.view.reset);
    },
  );
}
