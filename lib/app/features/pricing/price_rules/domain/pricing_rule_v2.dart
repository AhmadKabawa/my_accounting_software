import 'package:equatable/equatable.dart';

class PricingRuleLine extends Equatable {
  const PricingRuleLine({
    this.id,
    required this.priceListId,
    this.priceListCode,
    required this.calculationMethod,
    required this.percentage,
    required this.costBasis,
    this.roundingIncrement,
    this.isActive = true,
  });
  final int? id;
  final int priceListId;
  final String? priceListCode;
  final String calculationMethod;
  final num percentage;
  final String costBasis;
  final num? roundingIncrement;
  final bool isActive;
  factory PricingRuleLine.fromJson(Map<String, dynamic> json) =>
      PricingRuleLine(
        id: _int(json['id']),
        priceListId: _int(json['price_list_id']) ?? 0,
        priceListCode: json['price_list_code']?.toString(),
        calculationMethod: (json['calculation_method'] ?? 'markup').toString(),
        percentage: _num(json['percentage']) ?? 0,
        costBasis: (json['cost_basis'] ?? 'last_purchase').toString(),
        roundingIncrement: _num(json['rounding_increment']),
        isActive: json['is_active'] as bool? ?? true,
      );
  Map<String, dynamic> toSaveJson() => {
    'price_list_id': priceListId,
    'calculation_method': calculationMethod,
    'percentage': percentage,
    'cost_basis': costBasis,
    if (roundingIncrement != null) 'rounding_increment': roundingIncrement,
    'is_active': isActive,
  };
  @override
  List<Object?> get props => [
    id,
    priceListId,
    priceListCode,
    calculationMethod,
    percentage,
    costBasis,
    roundingIncrement,
    isActive,
  ];
}

class PricingRuleTarget extends Equatable {
  const PricingRuleTarget({
    this.id,
    required this.targetType,
    required this.targetId,
    this.targetName,
    this.isActive = true,
  });
  final int? id;
  final String targetType;
  final int targetId;
  final String? targetName;
  final bool isActive;
  factory PricingRuleTarget.fromJson(Map<String, dynamic> json) =>
      PricingRuleTarget(
        id: _int(json['id']),
        targetType: (json['target_type'] ?? '').toString(),
        targetId: _int(json['target_id']) ?? 0,
        targetName: json['target_name']?.toString(),
        isActive: json['is_active'] as bool? ?? true,
      );
  Map<String, dynamic> toSaveJson() => {
    'target_type': targetType,
    'target_id': targetId,
  };
  @override
  List<Object?> get props => [id, targetType, targetId, targetName, isActive];
}

class PricingRule extends Equatable {
  const PricingRule({
    this.id,
    this.code,
    required this.name,
    this.notes,
    this.status = 'draft',
    this.priority = 0,
    this.isForced = false,
    this.isSystem = false,
    this.validFrom,
    this.validTo,
    this.updatedAt,
    this.lines = const [],
    this.targets = const [],
  });
  final int? id;
  final String? code;
  final String name;
  final String? notes;
  final String status;
  final int priority;
  final bool isForced;
  final bool isSystem;
  final DateTime? validFrom;
  final DateTime? validTo;
  final DateTime? updatedAt;
  final List<PricingRuleLine> lines;
  final List<PricingRuleTarget> targets;

  factory PricingRule.fromJson(Map<String, dynamic> json) {
    final head = json['rule'] is Map<String, dynamic>
        ? json['rule'] as Map<String, dynamic>
        : json;
    return PricingRule(
      id: _int(head['id'] ?? head['rule_id']),
      code: head['code']?.toString(),
      name: (head['name'] ?? '').toString(),
      notes: head['notes']?.toString(),
      status: (head['status'] ?? 'draft').toString(),
      priority: _int(head['priority']) ?? 0,
      isForced: head['is_forced'] as bool? ?? false,
      isSystem: head['is_system'] as bool? ?? false,
      validFrom: _localDate(head['valid_from']),
      validTo: _localInclusiveEndDate(head['valid_to']),
      updatedAt: DateTime.tryParse(head['updated_at']?.toString() ?? ''),
      lines: (json['lines'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(PricingRuleLine.fromJson)
          .toList(),
      targets: (json['targets'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(PricingRuleTarget.fromJson)
          .toList(),
    );
  }

  Map<String, dynamic> toSaveJson() => {
    if (id != null) 'id': id,
    if (code != null && code!.trim().isNotEmpty) 'code': code!.trim(),
    'name': name.trim(),
    'status': status,
    'priority': priority,
    'is_forced': isForced,
    'valid_from': _utcStartOfLocalDay(validFrom)?.toIso8601String(),
    'valid_to': _utcStartOfNextLocalDay(validTo)?.toIso8601String(),
    if (notes != null) 'notes': notes,
    'lines': lines.map((line) => line.toSaveJson()).toList(),
    'targets': targets.map((target) => target.toSaveJson()).toList(),
  };
  @override
  List<Object?> get props => [
    id,
    code,
    name,
    notes,
    status,
    priority,
    isForced,
    isSystem,
    validFrom,
    validTo,
    updatedAt,
    lines,
    targets,
  ];
}

class PricingRuleSummary extends Equatable {
  const PricingRuleSummary({
    required this.ruleId,
    required this.name,
    required this.code,
    required this.status,
    required this.priority,
    required this.isForced,
    required this.isSystem,
    this.validFrom,
    this.validTo,
    this.notes,
    this.linesCount = 0,
    this.activeLinesCount = 0,
    this.priceListIds = const [],
    this.targetsCount = 0,
    this.targetsSummary = const {},
    this.updatedAt,
    this.totalCount = 0,
  });
  final int ruleId;
  final String name;
  final String code;
  final String status;
  final int priority;
  final bool isForced;
  final bool isSystem;
  final DateTime? validFrom;
  final DateTime? validTo;
  final String? notes;
  final int linesCount;
  final int activeLinesCount;
  final List<int> priceListIds;
  final int targetsCount;
  final Map<String, int> targetsSummary;
  final DateTime? updatedAt;
  final int totalCount;
  factory PricingRuleSummary.fromJson(Map<String, dynamic> json) =>
      PricingRuleSummary(
        ruleId: _int(json['rule_id'] ?? json['id']) ?? 0,
        name: (json['name'] ?? '').toString(),
        code: (json['code'] ?? '').toString(),
        status: (json['status'] ?? 'draft').toString(),
        priority: _int(json['priority']) ?? 0,
        isForced: json['is_forced'] as bool? ?? false,
        isSystem: json['is_system'] as bool? ?? false,
        validFrom: _localDate(json['valid_from']),
        validTo: _localInclusiveEndDate(json['valid_to']),
        notes: json['notes']?.toString(),
        linesCount: _int(json['lines_count']) ?? 0,
        activeLinesCount: _int(json['active_lines_count']) ?? 0,
        priceListIds: (json['price_list_ids'] as List<dynamic>? ?? const [])
            .map(_int)
            .whereType<int>()
            .toList(),
        targetsCount: _int(json['targets_count']) ?? 0,
        targetsSummary: _stringIntMap(json['targets_summary']),
        updatedAt: DateTime.tryParse(json['updated_at']?.toString() ?? ''),
        totalCount: _int(json['total_count']) ?? 0,
      );
  @override
  List<Object?> get props => [
    ruleId,
    name,
    code,
    status,
    priority,
    isForced,
    isSystem,
    validFrom,
    validTo,
    notes,
    linesCount,
    activeLinesCount,
    priceListIds,
    targetsCount,
    targetsSummary,
    updatedAt,
    totalCount,
  ];
}

class PricingRulePriceList extends Equatable {
  const PricingRulePriceList({
    required this.id,
    required this.name,
    required this.code,
    this.currencyCode,
    this.currencySymbol,
  });
  final int id;
  final String name;
  final String code;
  final String? currencyCode;
  final String? currencySymbol;
  @override
  List<Object?> get props => [id, name, code, currencyCode, currencySymbol];
}

Map<String, int> _stringIntMap(dynamic value) {
  if (value is! Map) return const {};
  return value.map((key, item) => MapEntry(key.toString(), _int(item) ?? 0));
}

int? _int(dynamic value) =>
    value == null ? null : int.tryParse(value.toString());
num? _num(dynamic value) =>
    value is num ? value : num.tryParse(value?.toString() ?? '');

/// Converts a server timestamp to the corresponding local calendar date.
/// The UI edits date-only values, so retaining the timestamp's time component
/// would cause off-by-one-day errors around timezone boundaries.
DateTime? _localDate(dynamic value) {
  final parsed = DateTime.tryParse(value?.toString() ?? '');
  if (parsed == null) return null;
  final local = parsed.toLocal();
  return DateTime(local.year, local.month, local.day);
}

/// The backend stores valid_to exclusively; the editor exposes the last
/// inclusive local calendar day.
DateTime? _localInclusiveEndDate(dynamic value) {
  final local = _localDate(value);
  if (local == null) return null;
  // Use calendar arithmetic rather than subtracting 24 hours: a local day
  // can be 23 or 25 hours across daylight-saving transitions.
  return DateTime(local.year, local.month, local.day - 1);
}

DateTime? _utcStartOfLocalDay(DateTime? value) =>
    value == null ? null : DateTime(value.year, value.month, value.day).toUtc();

DateTime? _utcStartOfNextLocalDay(DateTime? value) => value == null
    ? null
    : DateTime(value.year, value.month, value.day + 1).toUtc();
