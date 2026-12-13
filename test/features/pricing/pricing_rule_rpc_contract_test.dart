import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/features/pricing/shared/data/pricing_remote_data_source.dart';
import 'package:accounting_software/app/features/pricing/shared/data/pricing_repository_impl.dart';
import 'package:accounting_software/app/features/pricing/shared/domain/pricing_repository.dart';

class _Remote implements PricingRemoteDataSource {
  Map<String, dynamic>? savedBody;

  @override
  Future<ApiResult<PricingRuleRow>> savePriceRule({
    int? id,
    required Map<String, dynamic> body,
  }) async {
    savedBody = body;
    return const ApiSuccess(PricingRuleRow({
      'rule': {
        'id': 42,
        'name': 'Category rule',
        'code': 'CAT-42',
        'status': 'active',
        'priority': 7,
        'is_system': false,
      },
      'lines': [
        {
          'price_list_id': 2,
          'calculation_method': 'markup',
          'percentage': 15,
          'cost_basis': 'average',
          'rounding_increment': 0.05,
          'is_active': false,
        },
      ],
      'targets': [
        {
          'target_type': 'category',
          'target_id': 12,
          'target_name': 'Clothing',
          'is_active': true,
        },
      ],
    }));
  }

  @override
  Future<ApiResult<PricingRuleRow>> getPriceRuleDetail(int id) async =>
      const ApiSuccess(PricingRuleRow({
        'rule': {
          'id': 42,
          'name': 'Category rule',
          'code': 'CAT-42',
          'status': 'disabled',
          'priority': 7,
          'is_system': false,
        },
        'lines': [
          {
            'price_list_id': 2,
            'price_list_code': 'RETAIL',
            'calculation_method': 'markup',
            'percentage': 15,
            'cost_basis': 'average',
            'rounding_increment': 0.05,
            'is_active': false,
          },
        ],
        'targets': [
          {
            'target_type': 'category',
            'target_id': 12,
            'target_name': 'Clothing',
            'is_active': true,
          },
        ],
      }));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('save rule builds the current lines and targets RPC payload', () async {
    final remote = _Remote();
    final repository = PricingRepositoryImpl(remote);
    const draft = PriceRuleDraft(
      name: 'Category rule',
      code: 'CAT-42',
      calculationMethod: 'markup',
      percentage: '15',
      costBasis: 'average',
      priority: 7,
      isActive: true,
      productTypeId: null,
      categoryId: 12,
      brandId: null,
      productId: null,
      priceListId: 2,
      targetCurrencyId: null,
    );

    final result = await repository.savePriceRule(draft: draft);

    expect(result.isRight(), isTrue);
    expect(remote.savedBody?['status'], 'active');
    expect(remote.savedBody?['priority'], 7);
    expect(remote.savedBody?['lines'], [
      {
        'price_list_id': 2,
        'calculation_method': 'markup',
        'percentage': '15',
        'cost_basis': 'average',
        'rounding_increment': null,
        'is_active': true,
      },
    ]);
    expect(remote.savedBody?['targets'], [
      {'target_type': 'category', 'target_id': 12},
    ]);
    expect(remote.savedBody?.containsKey('product_id'), isFalse);
    expect(remote.savedBody?.containsKey('price_list_id'), isFalse);
    expect(remote.savedBody?.containsKey('is_active'), isFalse);
  });

  test('tag target is encoded using the fifth backend target kind', () async {
    final remote = _Remote();
    final repository = PricingRepositoryImpl(remote);
    const draft = PriceRuleDraft(
      name: 'Tagged rule',
      code: 'TAG-9',
      calculationMethod: 'markup',
      percentage: '10',
      costBasis: 'last_purchase',
      priority: 2,
      isActive: true,
      productTypeId: null,
      categoryId: null,
      brandId: null,
      productId: null,
      priceListId: 2,
      targetCurrencyId: null,
      tagId: 9,
    );

    await repository.savePriceRule(draft: draft);

    expect(remote.savedBody?['targets'], [
      {'target_type': 'tag', 'target_id': 9},
    ]);
  });

  test('rule detail RPC response maps line and target identifiers', () async {
    final repository = PricingRepositoryImpl(_Remote());

    final result = await repository.getPriceRuleDetail(42);

    final rule = result.getOrElse(() => throw StateError('Expected rule'));
    expect(rule.id, 42);
    expect(rule.calculationMethod, 'markup');
    expect(rule.percentage, '15');
    expect(rule.costBasis, 'average');
    expect(rule.priceListId, 2);
    expect(rule.productTypeId, isNull);
    expect(rule.categoryId, 12);
    expect(rule.scopeLabels, ['Clothing']);
    expect(rule.isSystem, isFalse);
    expect(rule.isActive, isFalse);
    expect(rule.roundingIncrement, '0.05');
    expect(rule.lineIsActive, isFalse);
  });
}
