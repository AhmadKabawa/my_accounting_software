import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_chip_select/app_chip_select.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_collapsible/app_collapsible.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_picker_field/app_date_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_divider/app_divider.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icons.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/keys/template_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/message_view_widgets.dart';
import 'package:accounting_software/app/core/presentation/widgets/entity_editor/entity_editor.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_switch/app_switch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/features/pricing/shared/presentation/pricing_form_layout.dart';
import 'package:accounting_software/app/features/pricing/price_rules/domain/pricing_rule_v2.dart';
import 'package:accounting_software/app/features/pricing/price_rules/domain/pricing_rule_target_guard.dart';
import 'package:accounting_software/app/features/pricing/shared/domain/pricing_repository.dart';
import 'package:accounting_software/app/features/pricing/price_rules/presentation/pricing_rule_v2_form_cubit.dart';
import 'package:accounting_software/app/features/pricing/shared/domain/pricing_failure_keys.dart';
import 'package:accounting_software/app/features/pricing/shared/presentation/localization/pricing_keys.dart';
import 'package:accounting_software/app/features/pricing/price_rules/presentation/pricing_rule_v2_editor_sections.dart';
import 'package:accounting_software/app/features/pricing/price_rules/presentation/pricing_rule_v2_targets_section.dart';

part 'pricing_rule_v2_editor_dialog_form.part.dart';
part 'pricing_rule_v2_editor_dialog_fields.part.dart';

class PricingRuleV2EditorDialog extends StatefulWidget {
  const PricingRuleV2EditorDialog({
    super.key,
    required this.repository,
    required this.priceLists,
    required this.lookups,
    this.rule,
    this.embedded = false,
    this.readOnly = false,
    this.lockedProductId,
    this.initialPriceListId,
    this.initialPriority,
  });
  final PricingRepository repository;
  final List<PricingRulePriceList> priceLists;
  final Map<String, List<PricingLookupOption>> lookups;
  final PricingRule? rule;
  final bool embedded;
  final bool readOnly;
  final int? lockedProductId;
  final int? initialPriceListId;
  final int? initialPriority;
  @override
  State<PricingRuleV2EditorDialog> createState() =>
      _PricingRuleV2EditorDialogState();
}

class _PricingRuleV2EditorDialogState extends State<PricingRuleV2EditorDialog> {
  late final TextEditingController _name, _code, _priority, _notes;
  late final _FormValues _initial;
  late String _status;
  late bool _forced;
  DateTime? _from, _to;
  final Map<int, PricingRuleV2LineDraft> _lines = {};
  final Map<String, Set<int>> _targets = {};
  late final PricingRuleV2FormCubit _formCubit;
  bool get _system => widget.rule?.isSystem ?? false;
  bool get _readOnly => widget.readOnly || _system;
  bool get _isNew => widget.rule?.id == null;
  static const _targetTypes = [
    'product',
    'category',
    'tag',
    'brand',
    'product_type',
  ];

  @override
  void initState() {
    super.initState();
    _formCubit = PricingRuleV2FormCubit(widget.repository);
    final rule = widget.rule;
    _name = TextEditingController(text: rule?.name ?? '');
    _code = TextEditingController(text: rule?.code ?? '');
    _priority = TextEditingController(
      text: (rule?.priority ?? widget.initialPriority ?? 0).toString(),
    );
    _notes = TextEditingController(text: rule?.notes ?? '');
    _from = rule?.validFrom;
    _to = rule?.validTo;
    _status = rule?.status ?? 'draft';
    _forced = rule?.isForced ?? false;
    for (final list in widget.priceLists) {
      final line = rule?.lines
          .where((item) => item.priceListId == list.id)
          .firstOrNull;
      _lines[list.id] = PricingRuleV2LineDraft(
        included: line != null || list.id == widget.initialPriceListId,
        method: line?.calculationMethod ?? 'markup',
        percentage: line?.percentage.toString() ?? '',
        basis: line?.costBasis ?? 'last_purchase',
        rounding: line?.roundingIncrement?.toString() ?? '',
        active: line?.isActive ?? true,
      );
    }
    for (final type in _targetTypes) {
      _targets[type] =
          rule?.targets
              .where((target) => target.targetType == type)
              .map((target) => target.targetId)
              .toSet() ??
          {};
    }
    if (widget.lockedProductId != null) {
      _targets['product'] = {widget.lockedProductId!};
    }
    _initial = _capture();
    for (final controller in _controllers) {
      controller.addListener(_onTextChanged);
    }
  }

  Iterable<TextEditingController> get _controllers => [
    _name,
    _code,
    _priority,
    _notes,
    for (final line in _lines.values) ...[line.percentage, line.rounding],
  ];

  void _onTextChanged() {
    if (mounted) setState(() {});
  }

  bool get _dirty => !_system && _capture().signature != _initial.signature;

  @override
  void dispose() {
    _name.dispose();
    _code.dispose();
    _priority.dispose();
    _notes.dispose();
    for (final line in _lines.values) {
      line.dispose();
    }
    unawaited(_formCubit.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => EntityEditor(
    config: EntityEditorConfig(
      presentation: widget.embedded
          ? EntityEditorPresentation.page
          : EntityEditorPresentation.dialog,
      titleKey: _isNew ? PricingKeys.addRule : PricingKeys.editRule,
      subtitleKey: PricingKeys.subtitle,
      isEditing: !_isNew,
      isDirty: () => _dirty,
      canSave: !_readOnly,
      onSave: _save,
      onClearAll: _isNew && !_readOnly ? () => _restore(setState) : null,
      onRestoreOriginal: !_isNew && !_readOnly ? () => _restore(setState) : null,
      builder: (context, scope) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: context.ui.spacing.md,
        children: [
          if (widget.embedded && !_readOnly)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: AppButton(
                _isNew ? TemplateKeys.clearAllFields : TemplateKeys.restoreOriginalValues,
                variant: AppButtonVariant.outlined,
                onPressed: !scope.busy && _dirty ? () {
                  final undo = _restore(setState);
                  scope.clearFailure();
                  MessageViewWidgets.showMessage(
                    context,
                    messageKey: _isNew ? TemplateKeys.fieldsCleared : TemplateKeys.valuesRestored,
                    type: MessageType.success,
                    actionKey: CommonKeys.undo,
                    onAction: undo,
                  );
                } : null,
              ),
            ),
          if (_system)
            const Align(
              alignment: AlignmentDirectional.centerStart,
              child: AppBadge(label: PricingKeys.ruleSystem, icon: AppIcons.lock),
            ),
          if (!_system) ..._generalFields(context, scope, setState),
          const AppDivider(),
          PricingRuleV2LinesSection(
            priceLists: widget.priceLists,
            lines: _lines,
            isSystem: _system,
            readOnly: scope.busy,
            onChanged: () => setState(() {}),
          ),
          const AppDivider(),
          if (!_system)
            AppCollapsible(
              header: const AppText(PricingKeys.ruleAdvanced),
              showDivider: false,
              child: AppTextField(
                controller: _code,
                labelKey: PricingKeys.code,
                textDirection: TextDirection.ltr,
                enabled: !scope.busy,
              ),
            ),
          AppTextField(
            controller: _notes,
            labelKey: PricingKeys.ruleNotes,
            maxLines: 3,
            enabled: !scope.busy,
          ),
        ],
      ),
    ),
  );
}

class _FormValues {
  const _FormValues({
    required this.name,
    required this.code,
    required this.priority,
    required this.notes,
    required this.status,
    required this.forced,
    required this.from,
    required this.to,
    required this.lines,
    required this.targets,
  });

  final String name, code, priority, notes, status;
  final bool forced;
  final DateTime? from, to;
  final Map<int, (bool, String, String, String, String, bool)> lines;
  final Map<String, Set<int>> targets;

  /// Comparable form of every value, independent of selection order.
  String get signature => [
    name,
    code,
    priority,
    notes,
    status,
    forced,
    from,
    to,
    lines,
    for (final entry in targets.entries)
      (entry.key, entry.value.toList()..sort()),
  ].toString();
}
