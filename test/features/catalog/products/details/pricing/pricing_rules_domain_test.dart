import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/data/in_memory_pricing_rules_repository.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/pricing_rule.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/pricing_rule_code_generator.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/pricing_rule_validator.dart';

PricingRuleDraft _draft({
  String name = 'Test rule',
  String status = 'draft',
  bool global = false,
  List<PricingRuleTarget> targets = const [
    PricingRuleTarget(
      targetType: 'product',
      targetId: 7,
      targetName: 'Product 7',
    ),
  ],
  List<PricingRuleLine> lines = const [
    PricingRuleLine(
      priceListId: 1,
      priceListName: 'Retail',
      calculationMethod: 'markup',
      percentage: 20,
      costBasis: 'last_purchase',
    ),
  ],
  DateTime? from,
  DateTime? to,
}) => PricingRuleDraft(
  name: name,
  code: 'TEST',
  status: status,
  priority: 10,
  isForced: false,
  lines: lines,
  targets: targets,
  isGlobalConfirmed: global,
  validFrom: from,
  validTo: to,
);

void main() {
  test('generates stable editable codes from Arabic and Latin names', () {
    expect(pricingRuleCodeFromName('قاعدة أحذية'), 'QAADH-AHDHYH');
    expect(pricingRuleCodeFromName('Football Shoes 2'), 'FOOTBALL-SHOES-2');
  });

  test(
    'sorts forced first, then target specificity, then ascending priority',
    () async {
      final repo = InMemoryPricingRulesRepository();
      final result = await repo.list();
      final rows = result.getOrElse(() => throw StateError('Expected rules'));
      expect(rows.map((rule) => rule.id).toList(), [2, 3, 1]);
      expect(rows.last.isSystem, isTrue);
      expect(rows.first.isForced, isTrue);
      expect(
        rows[1].targets.any((target) => target.targetType == 'product'),
        isTrue,
      );
    },
  );

  test('editor validation requires a name and a price-list line', () {
    expect(validatePricingRuleDraft(_draft(name: '  ')), isNotNull);
    expect(validatePricingRuleDraft(_draft(lines: const [])), isNotNull);
  });

  test('editor validation rejects percentages outside 0..1000', () {
    expect(
      validatePricingRuleDraft(
        _draft(
          lines: const [
            PricingRuleLine(
              priceListId: 1,
              priceListName: 'Retail',
              calculationMethod: 'markup',
              percentage: 1001,
              costBasis: 'average',
            ),
          ],
        ),
      ),
      isNotNull,
    );
    expect(
      validatePricingRuleDraft(
        _draft(
          lines: const [
            PricingRuleLine(
              priceListId: 1,
              priceListName: 'Retail',
              calculationMethod: 'markup',
              percentage: 0,
              costBasis: 'average',
            ),
          ],
        ),
      ),
      isNull,
    );
  });

  test(
    'global rules require explicit confirmation and dates must be ordered',
    () {
      expect(validatePricingRuleDraft(_draft(targets: const [])), isNotNull);
      expect(
        validatePricingRuleDraft(_draft(targets: const [], global: true)),
        isNull,
      );
      expect(
        validatePricingRuleDraft(
          _draft(from: DateTime(2026, 12, 15), to: DateTime(2026, 12, 14)),
        ),
        isNotNull,
      );
    },
  );

  test('fake repository refuses edits and deletes of system rules', () async {
    final repo = InMemoryPricingRulesRepository();
    final system = (await repo.get(
      1,
    )).getOrElse(() => throw StateError('Expected system rule'));
    expect((await repo.setStatus(1, 'disabled')).isLeft(), isTrue);
    expect((await repo.delete(1)).isLeft(), isTrue);
    expect(
      (await repo.save(
        PricingRuleDraft(
          id: system.id,
          name: system.name,
          code: system.code,
          status: 'active',
          priority: 0,
          isForced: true,
          isSystem: true,
          lines: system.lines,
          targets: system.targets,
        ),
      )).isLeft(),
      isTrue,
    );
  });

  test(
    'fake repository saves, updates, changes status and deletes normal rules',
    () async {
      final repo = InMemoryPricingRulesRepository();
      final created = await repo.save(_draft());
      final rule = created.getOrElse(
        () => throw StateError('Expected saved rule'),
      );
      expect(rule.id, greaterThan(3));
      final changed = await repo.setStatus(rule.id, 'disabled');
      expect(
        changed
            .getOrElse(() => throw StateError('Expected status update'))
            .status,
        'disabled',
      );
      expect((await repo.delete(rule.id)).isRight(), isTrue);
      expect((await repo.get(rule.id)).isLeft(), isTrue);
    },
  );
}
