import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/pricing_rule.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/pricing_rules_repository.dart';

class InMemoryPricingRulesRepository implements PricingRulesRepository {
  InMemoryPricingRulesRepository()
      : _rules = [
          PricingRule(
            id: 1, name: 'قاعدة النظام العامة', code: 'SYSTEM-ALL',
            status: 'active', priority: -2147483648, isForced: false,
            isSystem: true,
            lines: const [
              PricingRuleLine(priceListId: 1, priceListName: 'مفرق', calculationMethod: 'markup', percentage: 30, costBasis: 'last_purchase'),
              PricingRuleLine(priceListId: 2, priceListName: 'جملة', calculationMethod: 'markup', percentage: 15, costBasis: 'average'),
            ],
          ),
          PricingRule(
            id: 2, name: 'قاعدة الحد الأدنى الإلزامية', code: 'MINIMUM-MARGIN',
            status: 'active', priority: -100, isForced: true, isSystem: false,
            lines: const [
              PricingRuleLine(priceListId: 1, priceListName: 'مفرق', calculationMethod: 'margin', percentage: 20, costBasis: 'average'),
            ],
            targets: const [
              PricingRuleTarget(targetType: 'category', targetId: 12, targetName: 'الأحذية'),
            ],
          ),
          PricingRule(
            id: 3, name: 'أحذية كرة القدم', code: 'FOOTBALL-SHOES',
            status: 'active', priority: 20, isForced: false, isSystem: false,
            lines: const [
              PricingRuleLine(priceListId: 1, priceListName: 'مفرق', calculationMethod: 'markup', percentage: 35, costBasis: 'last_purchase'),
              PricingRuleLine(priceListId: 3, priceListName: 'تجاري', calculationMethod: 'markup', percentage: 18, costBasis: 'average'),
            ],
            targets: const [
              PricingRuleTarget(targetType: 'product_type', targetId: 7, targetName: 'أحذية رياضية'),
              PricingRuleTarget(targetType: 'brand', targetId: 4, targetName: 'Nike'),
              PricingRuleTarget(targetType: 'product', targetId: 245, targetName: 'حذاء كرة قدم'),
            ],
          ),
        ];

  final List<PricingRule> _rules;
  int _nextId = 4;

  @override
  Future<Either<Failure, List<PricingRule>>> list({int? productId}) async {
    final rows = _rules.where((rule) {
      if (productId == null) return true;
      return rule.targets.isEmpty ||
          rule.targets.any((target) => target.targetType != 'product' || target.targetId == productId);
    }).toList()
      ..sort(comparePricingRules);
    return Right(List.unmodifiable(rows));
  }

  @override
  Future<Either<Failure, PricingRule>> get(int id) async {
    final index = _rules.indexWhere((rule) => rule.id == id);
    if (index < 0) return Left(const ValidationFailure());
    return Right(_rules[index]);
  }

  @override
  Future<Either<Failure, PricingRule>> save(PricingRuleDraft draft) async {
    final validation = validatePricingRuleDraft(draft);
    if (validation != null) return Left(ValidationFailure(messageKey: validation));
    if (draft.isSystem) return Left(const ValidationFailure());
    final id = draft.id ?? _nextId++;
    final saved = draft.toEntity(id);
    final index = _rules.indexWhere((rule) => rule.id == id);
    if (index < 0) {
      _rules.add(saved);
    } else {
      if (_rules[index].isSystem) return Left(const ValidationFailure());
      _rules[index] = saved;
    }
    return Right(saved);
  }

  @override
  Future<Either<Failure, PricingRule>> setStatus(int id, String status) async {
    if (!const {'draft', 'active', 'disabled'}.contains(status)) {
      return Left(const ValidationFailure());
    }
    final index = _rules.indexWhere((rule) => rule.id == id);
    if (index < 0 || _rules[index].isSystem) return Left(const ValidationFailure());
    _rules[index] = _rules[index].copyWith(status: status);
    return Right(_rules[index]);
  }

  @override
  Future<Either<Failure, Unit>> delete(int id) async {
    final index = _rules.indexWhere((rule) => rule.id == id);
    if (index < 0 || _rules[index].isSystem) return Left(const ValidationFailure());
    _rules.removeAt(index);
    return Right(unit);
  }
}

int comparePricingRules(PricingRule a, PricingRule b) {
  if (a.isForced != b.isForced) return a.isForced ? -1 : 1;
  final specificity = _specificity(b).compareTo(_specificity(a));
  if (specificity != 0) return specificity;
  final priority = a.priority.compareTo(b.priority);
  if (priority != 0) return priority;
  return a.id.compareTo(b.id);
}

int _specificity(PricingRule rule) {
  if (rule.targets.isEmpty) return 0;
  return rule.targets.map((target) => switch (target.targetType) {
    'product' => 5,
    'product_type' => 4,
    'category' || 'brand' => 3,
    'tag' => 2,
    _ => 0,
  }).fold<int>(0, (a, b) => a > b ? a : b);
}

String? validatePricingRuleDraft(PricingRuleDraft draft) {
  if (draft.name.trim().isEmpty) return 'name_required';
  if (draft.lines.isEmpty) return 'line_required';
  if (draft.targets.isEmpty && !draft.isGlobalConfirmed) return 'target_required';
  if (draft.lines.any((line) => line.percentage < 0 || line.percentage > 1000)) return 'percentage_invalid';
  if (draft.validFrom != null && draft.validTo != null && !draft.validTo!.isAfter(draft.validFrom!)) return 'date_invalid';
  return null;
}
