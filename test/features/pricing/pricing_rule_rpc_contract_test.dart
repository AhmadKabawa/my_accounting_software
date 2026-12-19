import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/pricing/shared/domain/pricing_rule_failures.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/features/pricing/price_rules/domain/pricing_rule_v2.dart';
import 'package:accounting_software/app/features/pricing/shared/data/pricing_remote_data_source.dart';
import 'package:accounting_software/app/features/pricing/shared/data/pricing_repository_impl.dart';

class _Remote implements PricingRemoteDataSource {
  PricingRule? savedRule;

  @override
  Future<ApiResult<PricingRule>> savePricingRule(PricingRule rule) async {
    savedRule = rule;
    return ApiSuccess(
      PricingRule(
        id: 42,
        name: rule.name,
        code: rule.code,
        status: rule.status,
        priority: rule.priority,
        lines: rule.lines,
        targets: rule.targets,
      ),
    );
  }

  @override
  Future<ApiResult<PricingRule>> getPricingRule(int id) async =>
      const ApiSuccess(
        PricingRule(
          id: 42,
          name: 'Category rule',
          code: 'CAT-42',
          status: 'disabled',
          priority: 7,
          lines: [
            PricingRuleLine(
              priceListId: 2,
              calculationMethod: 'markup',
              percentage: 15,
              costBasis: 'average',
              roundingIncrement: 0.05,
              isActive: false,
            ),
          ],
          targets: [
            PricingRuleTarget(
              targetType: 'category',
              targetId: 12,
              targetName: 'Clothing',
            ),
          ],
        ),
      );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('ERP22 pricing server failure keeps the server message verbatim', () {
    const message = 'قوائم الأسعار تُحفظ بالعملة الأساسية فقط';
    final failure = PricingRuleServerFailure(message);
    expect(failure.serverMessage, message);
    expect(failure.messageKey.key, message);
    expect(failure.messageKey.ar, message);
    expect(failure.messageKey.en, message);
  });

  test(
    'v2 save serializes lines and targets in the aggregate RPC payload',
    () async {
      final remote = _Remote();
      final repository = PricingRepositoryImpl(remote);
      const rule = PricingRule(
        name: 'Category rule',
        code: 'CAT-42',
        status: 'active',
        priority: 7,
        lines: [
          PricingRuleLine(
            priceListId: 2,
            calculationMethod: 'markup',
            percentage: 15,
            costBasis: 'average',
            roundingIncrement: 0.05,
            isActive: false,
          ),
        ],
        targets: [PricingRuleTarget(targetType: 'category', targetId: 12)],
      );

      final result = await repository.savePricingRule(rule);

      expect(result.isRight(), isTrue);
      final payload = remote.savedRule!.toSaveJson();
      expect(payload['status'], 'active');
      expect(payload['priority'], 7);
      expect(payload['lines'], [
        {
          'price_list_id': 2,
          'calculation_method': 'markup',
          'percentage': 15,
          'cost_basis': 'average',
          'rounding_increment': 0.05,
          'is_active': false,
        },
      ]);
      expect(payload['targets'], [
        {'target_type': 'category', 'target_id': 12},
      ]);
    },
  );

  test('tag target is serialized as the fifth backend target kind', () async {
    final remote = _Remote();
    final repository = PricingRepositoryImpl(remote);
    const rule = PricingRule(
      name: 'Tagged rule',
      status: 'draft',
      priority: 2,
      targets: [PricingRuleTarget(targetType: 'tag', targetId: 9)],
    );

    await repository.savePricingRule(rule);

    expect(remote.savedRule!.toSaveJson()['targets'], [
      {'target_type': 'tag', 'target_id': 9},
    ]);
  });

  test('v2 detail RPC returns aggregate rule, line and target data', () async {
    final repository = PricingRepositoryImpl(_Remote());

    final result = await repository.getPricingRule(42);

    final rule = result.getOrElse(() => throw StateError('Expected rule'));
    expect(rule.id, 42);
    expect(rule.lines.single.calculationMethod, 'markup');
    expect(rule.lines.single.percentage, 15);
    expect(rule.lines.single.costBasis, 'average');
    expect(rule.targets.single.targetType, 'category');
    expect(rule.targets.single.targetId, 12);
    expect(rule.targets.single.targetName, 'Clothing');
    expect(rule.isSystem, isFalse);
    expect(rule.status, 'disabled');
  });
}
