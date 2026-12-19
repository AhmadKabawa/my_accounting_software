import 'package:equatable/equatable.dart';

class PricingRuleLine extends Equatable {
  const PricingRuleLine({
    this.id,
    required this.priceListId,
    required this.priceListName,
    required this.calculationMethod,
    required this.percentage,
    required this.costBasis,
    this.roundingIncrement,
    this.isActive = true,
  });

  final int? id;
  final int priceListId;
  final String priceListName;
  final String calculationMethod;
  final num percentage;
  final String costBasis;
  final num? roundingIncrement;
  final bool isActive;

  PricingRuleLine copyWith({
    int? id,
    int? priceListId,
    String? priceListName,
    String? calculationMethod,
    num? percentage,
    String? costBasis,
    num? roundingIncrement,
    bool? isActive,
  }) => PricingRuleLine(
    id: id ?? this.id,
    priceListId: priceListId ?? this.priceListId,
    priceListName: priceListName ?? this.priceListName,
    calculationMethod: calculationMethod ?? this.calculationMethod,
    percentage: percentage ?? this.percentage,
    costBasis: costBasis ?? this.costBasis,
    roundingIncrement: roundingIncrement ?? this.roundingIncrement,
    isActive: isActive ?? this.isActive,
  );

  @override
  List<Object?> get props => [
    id,
    priceListId,
    priceListName,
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
    required this.targetName,
  });

  final int? id;
  final String targetType;
  final int targetId;
  final String targetName;

  PricingRuleTarget copyWith({
    int? id,
    String? targetType,
    int? targetId,
    String? targetName,
  }) => PricingRuleTarget(
    id: id ?? this.id,
    targetType: targetType ?? this.targetType,
    targetId: targetId ?? this.targetId,
    targetName: targetName ?? this.targetName,
  );

  @override
  List<Object?> get props => [id, targetType, targetId, targetName];
}

class PricingRule extends Equatable {
  PricingRule({
    required this.id,
    required this.name,
    required this.code,
    required this.status,
    required this.priority,
    required this.isForced,
    required this.isSystem,
    this.validFrom,
    this.validTo,
    this.notes,
    List<PricingRuleLine> lines = const [],
    List<PricingRuleTarget> targets = const [],
  }) : lines = List.unmodifiable(lines),
       targets = List.unmodifiable(targets);

  final int id;
  final String name;
  final String code;
  final String status;
  final int priority;
  final bool isForced;
  final bool isSystem;
  final DateTime? validFrom;
  final DateTime? validTo;
  final String? notes;
  final List<PricingRuleLine> lines;
  final List<PricingRuleTarget> targets;

  PricingRule copyWith({
    int? id,
    String? name,
    String? code,
    String? status,
    int? priority,
    bool? isForced,
    bool? isSystem,
    DateTime? validFrom,
    DateTime? validTo,
    String? notes,
    List<PricingRuleLine>? lines,
    List<PricingRuleTarget>? targets,
    bool clearValidFrom = false,
    bool clearValidTo = false,
    bool clearNotes = false,
  }) => PricingRule(
    id: id ?? this.id,
    name: name ?? this.name,
    code: code ?? this.code,
    status: status ?? this.status,
    priority: priority ?? this.priority,
    isForced: isForced ?? this.isForced,
    isSystem: isSystem ?? this.isSystem,
    validFrom: clearValidFrom ? null : validFrom ?? this.validFrom,
    validTo: clearValidTo ? null : validTo ?? this.validTo,
    notes: clearNotes ? null : notes ?? this.notes,
    lines: lines ?? this.lines,
    targets: targets ?? this.targets,
  );

  @override
  List<Object?> get props => [
    id,
    name,
    code,
    status,
    priority,
    isForced,
    isSystem,
    validFrom,
    validTo,
    notes,
    lines,
    targets,
  ];
}

class PricingRuleDraft extends Equatable {
  PricingRuleDraft({
    this.id,
    required this.name,
    required this.code,
    required this.status,
    required this.priority,
    required this.isForced,
    this.validFrom,
    this.validTo,
    this.notes,
    required List<PricingRuleLine> lines,
    required List<PricingRuleTarget> targets,
    this.isSystem = false,
    this.isGlobalConfirmed = false,
  }) : lines = List.unmodifiable(lines),
       targets = List.unmodifiable(targets);

  final int? id;
  final String name, code, status;
  final int priority;
  final bool isForced, isSystem, isGlobalConfirmed;
  final DateTime? validFrom, validTo;
  final String? notes;
  final List<PricingRuleLine> lines;
  final List<PricingRuleTarget> targets;

  @override
  List<Object?> get props => [
    id,
    name,
    code,
    status,
    priority,
    isForced,
    isSystem,
    isGlobalConfirmed,
    validFrom,
    validTo,
    notes,
    lines,
    targets,
  ];

  PricingRule toEntity(int id) => PricingRule(
    id: id,
    name: name.trim(),
    code: code.trim(),
    status: status,
    priority: priority,
    isForced: isForced,
    isSystem: isSystem,
    validFrom: validFrom,
    validTo: validTo,
    notes: notes,
    lines: lines,
    targets: targets,
  );
}
