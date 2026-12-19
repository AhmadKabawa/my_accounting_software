import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_chip_select/app_chip_select.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_switch/app_switch.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/features/pricing/price_rules/domain/pricing_rule_v2.dart';
import 'package:accounting_software/app/features/pricing/shared/domain/pricing_repository.dart';
import 'package:accounting_software/app/features/pricing/shared/presentation/localization/pricing_keys.dart';
import 'package:accounting_software/app/features/pricing/shared/presentation/pricing_form_layout.dart';

class PricingRuleV2LineDraft {
  PricingRuleV2LineDraft({
    required this.included,
    required this.method,
    required String percentage,
    required this.basis,
    required String rounding,
    required this.active,
  }) : percentage = TextEditingController(text: percentage),
       rounding = TextEditingController(text: rounding);
  bool included;
  String method;
  final TextEditingController percentage;
  String basis;
  final TextEditingController rounding;
  bool active;
  void dispose() {
    percentage.dispose();
    rounding.dispose();
  }
}

class PricingRuleV2LinesSection extends StatelessWidget {
  const PricingRuleV2LinesSection({
    super.key,
    required this.priceLists,
    required this.lines,
    required this.isSystem,
    required this.readOnly,
    required this.onChanged,
  });
  final List<PricingRulePriceList> priceLists;
  final Map<int, PricingRuleV2LineDraft> lines;
  final bool isSystem;
  final bool readOnly;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: context.ui.spacing.sm,
    children: [
      const AppText(PricingKeys.rulePriceLists, type: AppTextType.titleMedium),
      const AppText(
        PricingKeys.ruleDisplayCurrencyHint,
        type: AppTextType.bodySmall,
      ),
      if (!isSystem && !readOnly)
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: AppButton(
            PricingKeys.ruleSelectAllLists,
            variant: AppButtonVariant.outlined,
            onPressed: () {
              for (final line in lines.values) {
                line.included = true;
              }
              onChanged();
            },
          ),
        ),
      for (final list in priceLists) _priceLine(context, list),
    ],
  );

  Widget _priceLine(BuildContext context, PricingRulePriceList list) {
    final draft = lines[list.id]!;
    return AppCard(
      padding: AppSpacing.sm,
      selected: draft.included,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: context.ui.spacing.md,
        children: [
          CheckboxListTile(
            value: draft.included,
            onChanged: readOnly
                ? null
                : (value) {
                    draft.included = value ?? false;
                    onChanged();
                  },
            title: AppText.raw(list.name),
            subtitle: AppText.raw(
              '${list.code} · ${PricingKeys.ruleDisplayCurrency.tr(context: context)}: ${list.currencyCode ?? list.currencySymbol ?? ''}',
            ),
            controlAffinity: ListTileControlAffinity.leading,
          ),
          if (draft.included) ...[
            AppChipSelect<String>(
              options: [
                AppChipOption(
                  value: 'markup',
                  label: PricingKeys.markup.tr(context: context),
                ),
                AppChipOption(
                  value: 'margin',
                  label: PricingKeys.margin.tr(context: context),
                ),
              ],
              selected: {draft.method},
              multiple: false,
              enabled: !readOnly,
              onChanged: (values) {
                draft.method = values.firstOrNull ?? 'markup';
                onChanged();
              },
            ),
            PricingFieldRow(
              first: AppTextField(
                controller: draft.percentage,
                labelKey: PricingKeys.percentage,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                enabled: !readOnly,
              ),
              second: AppTextField(
                controller: draft.rounding,
                labelKey: PricingKeys.ruleRounding,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                enabled: !readOnly,
              ),
            ),
            AppChipSelect<String>(
              options: [
                AppChipOption(
                  value: 'last_purchase',
                  label: PricingKeys.lastPurchase.tr(context: context),
                ),
                AppChipOption(
                  value: 'average',
                  label: PricingKeys.average.tr(context: context),
                ),
              ],
              selected: {draft.basis},
              multiple: false,
              enabled: !readOnly,
              onChanged: (values) {
                draft.basis = values.firstOrNull ?? 'last_purchase';
                onChanged();
              },
            ),
            AppSwitch(
              value: draft.active,
              labelKey: PricingKeys.isActive,
              onChanged: readOnly
                  ? null
                  : (value) {
                      draft.active = value;
                      onChanged();
                    },
            ),
          ],
        ],
      ),
    );
  }
}

class PricingRuleV2TargetsSection extends StatefulWidget {
  const PricingRuleV2TargetsSection({
    super.key,
    required this.repository,
    required this.rule,
    required this.lookups,
    required this.selected,
    required this.readOnly,
    required this.onChanged,
  });
  final PricingRepository repository;
  final PricingRule? rule;
  final Map<String, List<PricingLookupOption>> lookups;
  final Map<String, Set<int>> selected;
  final bool readOnly;
  final void Function(String type, Set<int> values) onChanged;
  static const types = ['product', 'category', 'tag', 'brand', 'product_type'];

  @override
  State<PricingRuleV2TargetsSection> createState() =>
      _PricingRuleV2TargetsSectionState();
}

class _PricingRuleV2TargetsSectionState
    extends State<PricingRuleV2TargetsSection> {
  late final Map<String, List<PricingLookupOption>> _options = Map.of(
    widget.lookups,
  );
  final Map<String, bool> _loading = {};
  final Map<String, String?> _errors = {};
  final Map<String, String> _queries = {};

  Future<void> _search(String type, String query) async {
    _queries[type] = query;
    setState(() {
      _loading[type] = true;
      _errors[type] = null;
    });
    final result = await widget.repository.getLookup(
      _lookupName(type),
      search: query,
    );
    if (!mounted) return;
    result.fold(
      (failure) => setState(() {
        _errors[type] = failure.messageKey.tr(context: context);
        _loading[type] = false;
      }),
      (options) => setState(() {
        _options[type] = options;
        _loading[type] = false;
      }),
    );
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: context.ui.spacing.md,
    children: [
      const AppText(PricingKeys.ruleTargets, type: AppTextType.titleMedium),
      const AppText(PricingKeys.ruleTargetsOr, type: AppTextType.bodySmall),
      for (final type in PricingRuleV2TargetsSection.types) ...[
        CoreEntityPickerField<int>(
          label: _label(type).tr(context: context),
          options: _targetOptions(type),
          selected: const [],
          enabled: !widget.readOnly,
          readOnly: widget.readOnly,
          isLoading: _loading[type] ?? false,
          loadError: _errors[type],
          onRetry: () => _search(type, _queries[type] ?? ''),
          onQueryChanged: (query, filters, sortId, direction) =>
              _search(type, query),
          onChanged: (values) {
            if (values.isEmpty) return;
            widget.onChanged(type, {
              ...(widget.selected[type] ?? <int>{}),
              values.first,
            });
          },
        ),
        _selectedChips(context, type),
      ],
    ],
  );

  Widget _selectedChips(BuildContext context, String type) {
    final options = _targetOptions(type);
    final selected = widget.selected[type] ?? const <int>{};
    if (selected.isEmpty) return const SizedBox.shrink();
    return Wrap(
      spacing: context.ui.spacing.sm,
      runSpacing: context.ui.spacing.sm,
      children: selected.map((id) {
        final option = options.where((item) => item.value == id).firstOrNull;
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
          onDeleted: widget.readOnly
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
