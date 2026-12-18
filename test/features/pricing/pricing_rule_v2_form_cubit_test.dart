import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/error/exceptions/api_exception.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/features/pricing/price_rules/domain/pricing_rule_v2.dart';
import 'package:accounting_software/app/features/pricing/price_rules/presentation/pricing_rule_v2_form_cubit.dart';
import 'package:accounting_software/app/features/pricing/shared/data/pricing_remote_data_source.dart';
import 'package:accounting_software/app/features/pricing/shared/data/pricing_repository_impl.dart';
import 'package:accounting_software/app/features/pricing/shared/domain/pricing_rule_failures.dart';

class _Remote implements PricingRemoteDataSource {
  _Remote(this.result);
  final ApiResult<PricingRule> result;
  bool saveCalled = false;
  PricingRule? savedRule;

  @override
  Future<ApiResult<PricingRule>> savePricingRule(PricingRule rule) async {
    saveCalled = true;
    savedRule = rule;
    return result;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('saves a valid active rule with multiple targets and lines', () async {
    const rule = PricingRule(
      name: 'Seasonal',
      status: 'active',
      priority: 2,
      lines: [
        PricingRuleLine(
          priceListId: 2,
          calculationMethod: 'markup',
          percentage: 15,
          costBasis: 'average',
        ),
      ],
      targets: [
        PricingRuleTarget(targetType: 'product', targetId: 10),
        PricingRuleTarget(targetType: 'brand', targetId: 4),
      ],
    );
    final remote = _Remote(
      const ApiSuccess(
        PricingRule(
          id: 42,
          name: 'Seasonal',
          status: 'active',
          priority: 2,
          lines: [
            PricingRuleLine(
              priceListId: 2,
              calculationMethod: 'markup',
              percentage: 15,
              costBasis: 'average',
            ),
          ],
          targets: [
            PricingRuleTarget(targetType: 'product', targetId: 10),
            PricingRuleTarget(targetType: 'brand', targetId: 4),
          ],
        ),
      ),
    );
    final cubit = PricingRuleV2FormCubit(PricingRepositoryImpl(remote));

    final result = await cubit.save(rule);

    expect(result.isRight(), isTrue);
    expect(
      result.getOrElse(() => throw StateError('Expected saved rule')).id,
      42,
    );
    expect(remote.savedRule?.targets.map((target) => target.targetType), [
      'product',
      'brand',
    ]);
    expect(remote.saveCalled, isTrue);
    expect(cubit.state.isSaving, isFalse);
    await cubit.close();
  });

  test(
    'product-scoped rule persists only the requested product target',
    () async {
      const rule = PricingRule(
        name: 'Product-only',
        status: 'draft',
        priority: -3,
        lines: [
          PricingRuleLine(
            priceListId: 2,
            calculationMethod: 'markup',
            percentage: 10,
            costBasis: 'last_purchase',
          ),
        ],
        targets: [PricingRuleTarget(targetType: 'product', targetId: 77)],
      );
      final remote = _Remote(
        const ApiSuccess(
          PricingRule(
            id: 77,
            name: 'Product-only',
            status: 'draft',
            priority: -3,
            lines: [
              PricingRuleLine(
                priceListId: 2,
                calculationMethod: 'markup',
                percentage: 10,
                costBasis: 'last_purchase',
              ),
            ],
            targets: [PricingRuleTarget(targetType: 'product', targetId: 77)],
          ),
        ),
      );
      final cubit = PricingRuleV2FormCubit(PricingRepositoryImpl(remote));

      final result = await cubit.save(rule);

      expect(result.isRight(), isTrue);
      expect(remote.savedRule?.targets, hasLength(1));
      expect(remote.savedRule?.targets.single.targetType, 'product');
      expect(remote.savedRule?.targets.single.targetId, 77);
      await cubit.close();
    },
  );

  test(
    'keeps the backend ERP22 Arabic message available to the editor',
    () async {
      final remote = _Remote(
        ApiFailure<PricingRule>(
          ApiException.erp(
            errorCode: 'ERP22',
            serverMessage: 'تعذر حفظ قاعدة التسعير',
          ),
        ),
      );
      final cubit = PricingRuleV2FormCubit(PricingRepositoryImpl(remote));
      const rule = PricingRule(name: 'Bad', status: 'draft');

      final result = await cubit.save(rule);
      final failure = result.fold(
        (value) => value,
        (_) => throw StateError('Expected failure'),
      );

      expect(failure, isA<PricingRuleServerFailure>());
      expect(
        (failure as PricingRuleServerFailure).serverMessage,
        'تعذر حفظ قاعدة التسعير',
      );
      expect(remote.saveCalled, isTrue);
      await cubit.close();
    },
  );

  test('ERP16 maps to the localized pricing permission failure', () async {
    final remote = _Remote(
      ApiFailure<PricingRule>(
        ApiException.erp(errorCode: 'ERP16', serverMessage: 'غير مصرح'),
      ),
    );
    final cubit = PricingRuleV2FormCubit(PricingRepositoryImpl(remote));
    const rule = PricingRule(name: 'Draft', status: 'draft');
    final result = await cubit.save(rule);
    expect(result.isLeft(), isTrue);
    expect(remote.saveCalled, isTrue);
    await cubit.close();
  });

  test('fixed system rule may save with no lines or targets', () async {
    const rule = PricingRule(
      id: 1,
      name: 'General',
      status: 'active',
      isSystem: true,
    );
    final remote = _Remote(const ApiSuccess(rule));
    final cubit = PricingRuleV2FormCubit(PricingRepositoryImpl(remote));

    final result = await cubit.save(rule);

    expect(result.isRight(), isTrue);
    expect(remote.saveCalled, isTrue);
    await cubit.close();
  });

  test(
    'active non-system rule is rejected before the repository call',
    () async {
      const rule = PricingRule(name: 'Missing scope', status: 'active');
      final remote = _Remote(const ApiSuccess(rule));
      final cubit = PricingRuleV2FormCubit(PricingRepositoryImpl(remote));

      final result = await cubit.save(rule);

      expect(result.isLeft(), isTrue);
      expect(remote.saveCalled, isFalse);
      await cubit.close();
    },
  );
}
