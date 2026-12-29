import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_chip_select/app_chip_select.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/features/pricing/price_rules/domain/pricing_rule_v2.dart';
import 'package:accounting_software/app/features/pricing/shared/domain/pricing_repository.dart';
import 'package:accounting_software/app/features/pricing/shared/presentation/localization/pricing_keys.dart';

class PricingRuleV2TargetsSection extends StatefulWidget {
  const PricingRuleV2TargetsSection({
    super.key,
    required this.repository,
    required this.rule,
    required this.lookups,
    required this.selected,
    required this.readOnly,
    required this.onChanged,
    this.enabled = true,
  });
  final PricingRepository repository;
  final PricingRule? rule;
  final Map<String, List<PricingLookupOption>> lookups;
  final Map<String, Set<int>> selected;
  final bool readOnly;
  final bool enabled;
  final void Function(String type, Set<int> values) onChanged;
  static const types = ['product', 'category', 'tag', 'brand', 'product_type'];

  @override
  State<PricingRuleV2TargetsSection> createState() =>
      _PricingRuleV2TargetsSectionState();
}

class _PricingRuleV2TargetsSectionState
    extends State<PricingRuleV2TargetsSection> {
  late final _options = {
    for (final type in PricingRuleV2TargetsSection.types)
      type: widget.lookups[_lookupName(type)] ?? <PricingLookupOption>[],
  };
  late Set<String> _visibleTypes = {
    for (final type in PricingRuleV2TargetsSection.types)
      if (widget.selected[type]?.isNotEmpty ?? false) type,
  };
  final _pending = <String, Object>{};
  final _selectedOptions = <String, Map<int, AppEntityOption<int>>>{};
  final Map<String, String?> _errors = {};
  final Map<String, String> _queries = {};

  Future<void> _search(String type, String query) async {
    final request = Object();
    _queries[type] = query;
    setState(() {
      _pending[type] = request;
      _errors[type] = null;
    });
    final result = await widget.repository.getLookup(
      _lookupName(type),
      search: query,
    );
    if (!mounted || _pending[type] != request) return;
    setState(() {
      _pending.remove(type);
      result.fold(
        (failure) => _errors[type] = failure.messageKey.tr(context: context),
        (options) => _options[type] = options,
      );
    });
  }

  void _selectTypes(Set<String> types) {
    final opened = types.difference(_visibleTypes);
    setState(() => _visibleTypes = types);
    for (final type in opened) {
      if (_options[type]!.isEmpty && !_queries.containsKey(type)) {
        _search(type, '');
      }
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: context.ui.spacing.md,
    children: [
      const AppText(PricingKeys.ruleTargets, type: AppTextType.titleMedium),
      const AppText(PricingKeys.ruleTargetsOr, type: AppTextType.bodySmall),
      if (!widget.readOnly)
        AppChipSelect<String>(
          options: [
            for (final type in PricingRuleV2TargetsSection.types)
              AppChipOption(value: type, label: _label(type).tr(context: context)),
          ],
          selected: _visibleTypes,
          enabled: widget.enabled,
          onChanged: _selectTypes,
        ),
      for (final type in PricingRuleV2TargetsSection.types) ...[
        if (!widget.readOnly && _visibleTypes.contains(type)) _picker(context, type),
        _selectedChips(context, type),
      ],
    ],
  );

  Widget _picker(BuildContext context, String type) {
    final options = _targetOptions(type);
    return CoreEntityPickerField<int>.fromSource(
      key: ValueKey(type),
      label: _label(type).tr(context: context),
      selected: const [],
      enabled: widget.enabled,
      source: EntityPickerSource(
        options: options,
        isLoading: _pending.containsKey(type),
        loadError: _errors[type],
        onRetry: () => _search(type, _queries[type] ?? ''),
        onQueryChanged: (query, filters, sortId, direction) => _search(type, query),
      ),
      onChanged: (values) {
        if (values.isEmpty) return;
        final id = values.first;
        final option = options.where((item) => item.value == id).firstOrNull;
        if (option != null) (_selectedOptions[type] ??= {})[id] = option;
        widget.onChanged(type, {...?widget.selected[type], id});
      },
    );
  }

  Widget _selectedChips(BuildContext context, String type) {
    final options = _targetOptions(type);
    final selected = widget.selected[type] ?? const <int>{};
    if (selected.isEmpty) return const SizedBox.shrink();
    return Wrap(
      spacing: context.ui.spacing.sm,
      runSpacing: context.ui.spacing.sm,
      children: selected.map((id) {
        final option = options.where((item) => item.value == id).firstOrNull ??
            _selectedOptions[type]?[id];
        final isActive = option?.isActive ?? true;
        return InputChip(
          label: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppText.raw(option?.label ?? id.toString()),
              if (!isActive)
                const AppBadge(label: PricingKeys.ruleInactiveTarget),
            ],
          ),
          onDeleted: widget.readOnly || !widget.enabled
              ? null
              : () {
                  final next = {...selected}..remove(id);
                  widget.onChanged(type, next);
                },
        );
      }).toList(),
    );
  }

  List<AppEntityOption<int>> _targetOptions(String type) {
    final options = (_options[type] ?? [])
        .map(
          (item) => AppEntityOption<int>(
            value: item.id,
            label: item.label,
            code: item.code,
            isActive: item.isActive,
            trailing: item.isActive
                ? null
                : const AppBadge(label: PricingKeys.ruleInactiveTarget),
          ),
        )
        .toList();
    for (final target
        in widget.rule?.targets.where((item) => item.targetType == type) ??
            const <PricingRuleTarget>[]) {
      if (options.any((option) => option.value == target.targetId)) continue;
      options.add(
        AppEntityOption<int>(
          value: target.targetId,
          label: target.targetName ?? target.targetId.toString(),
          isActive: target.isActive,
          trailing: target.isActive
              ? null
              : const AppBadge(label: PricingKeys.ruleInactiveTarget),
        ),
      );
    }
    return options;
  }

  String _lookupName(String type) => switch (type) {
    'product' => 'products',
    'category' => 'categories',
    'tag' => 'tags',
    'brand' => 'brands',
    _ => 'product_types',
  };
  AppKey _label(String type) => switch (type) {
    'product' => PricingKeys.ruleProducts,
    'category' => PricingKeys.ruleCategories,
    'tag' => PricingKeys.ruleTags,
    'brand' => PricingKeys.ruleBrands,
    _ => PricingKeys.ruleProductTypes,
  };
}
