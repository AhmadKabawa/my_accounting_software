import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_chip_select/app_chip_select.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_collapsible/app_collapsible.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_picker_field/app_date_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_divider/app_divider.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icons.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_switch/app_switch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/features/pricing/shared/presentation/pricing_form_layout.dart';
import 'package:accounting_software/app/features/pricing/price_rules/domain/pricing_rule_v2.dart';
import 'package:accounting_software/app/features/pricing/price_rules/domain/pricing_rule_target_guard.dart';
import 'package:accounting_software/app/features/pricing/shared/domain/pricing_repository.dart';
import 'package:accounting_software/app/features/pricing/shared/domain/pricing_rule_failures.dart';
import 'package:accounting_software/app/features/pricing/price_rules/presentation/pricing_rule_v2_form_cubit.dart';
import 'package:accounting_software/app/features/pricing/shared/presentation/localization/pricing_keys.dart';
import 'package:accounting_software/app/features/pricing/price_rules/presentation/pricing_rule_v2_editor_sections.dart';

class PricingRuleV2EditorDialog extends StatefulWidget {
  const PricingRuleV2EditorDialog({super.key, required this.repository, required this.priceLists, required this.lookups, this.rule, this.readOnly = false, this.lockedProductId, this.initialPriceListId, this.initialPriority});
  final PricingRepository repository;
  final List<PricingRulePriceList> priceLists;
  final Map<String, List<PricingLookupOption>> lookups;
  final PricingRule? rule;
  final bool readOnly;
  final int? lockedProductId;
  final int? initialPriceListId;
  final int? initialPriority;
  @override
  State<PricingRuleV2EditorDialog> createState() => _PricingRuleV2EditorDialogState();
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
  bool _saving = false;
  String? _serverError;
  AppKey? _validationKey;
  final _errorAnchor = GlobalKey();
  bool get _system => widget.rule?.isSystem ?? false;
  bool get _readOnly => widget.readOnly || _system;
  bool get _isNew => widget.rule?.id == null;
  static const _targetTypes = ['product', 'category', 'tag', 'brand', 'product_type'];

  @override
  void initState() {
    super.initState();
    _formCubit = PricingRuleV2FormCubit(widget.repository);
    final rule = widget.rule;
    _name = TextEditingController(text: rule?.name ?? '');
    _code = TextEditingController(text: rule?.code ?? '');
    _priority = TextEditingController(text: (rule?.priority ?? widget.initialPriority ?? 0).toString());
    _notes = TextEditingController(text: rule?.notes ?? '');
    _from = rule?.validFrom; _to = rule?.validTo;
    _status = rule?.status ?? 'draft'; _forced = rule?.isForced ?? false;
    for (final list in widget.priceLists) {
      final line = rule?.lines.where((item) => item.priceListId == list.id).firstOrNull;
      _lines[list.id] = PricingRuleV2LineDraft(
        included: line != null || list.id == widget.initialPriceListId, method: line?.calculationMethod ?? 'markup',
        percentage: line?.percentage.toString() ?? '', basis: line?.costBasis ?? 'last_purchase',
        rounding: line?.roundingIncrement?.toString() ?? '', active: line?.isActive ?? true,
      );
    }
    for (final type in _targetTypes) {
      _targets[type] = rule?.targets.where((target) => target.targetType == type).map((target) => target.targetId).toSet() ?? {};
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
    _name, _code, _priority, _notes,
    for (final line in _lines.values) ...[line.percentage, line.rounding],
  ];

  void _onTextChanged() {
    if (mounted) setState(() {});
  }

  bool get _dirty => !_readOnly && _capture().signature != _initial.signature;

  _FormValues _capture() => _FormValues(
    name: _name.text, code: _code.text, priority: _priority.text,
    notes: _notes.text, status: _status, forced: _forced, from: _from, to: _to,
    lines: {
      for (final entry in _lines.entries)
        entry.key: (
          entry.value.included, entry.value.method, entry.value.percentage.text,
          entry.value.basis, entry.value.rounding.text, entry.value.active,
        ),
    },
    targets: {
      for (final entry in _targets.entries) entry.key: {...entry.value},
    },
  );

  void _apply(_FormValues values) {
    _name.text = values.name;
    _code.text = values.code;
    _priority.text = values.priority;
    _notes.text = values.notes;
    for (final entry in values.lines.entries) {
      final line = _lines[entry.key]!;
      final (included, method, percentage, basis, rounding, active) = entry.value;
      line..included = included..method = method..basis = basis..active = active;
      line.percentage.text = percentage;
      line.rounding.text = rounding;
    }
    setState(() {
      _status = values.status;
      _forced = values.forced;
      _from = values.from;
      _to = values.to;
      for (final entry in values.targets.entries) {
        _targets[entry.key] = {...entry.value};
      }
      _validationKey = null;
      _serverError = null;
    });
  }

  VoidCallback _restore() {
    final previous = _capture();
    _apply(_initial);
    return () {
      if (mounted) _apply(previous);
    };
  }

  void _fail(AppKey key) {
    setState(() => _validationKey = key);
    _revealError();
  }

  void _revealError() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final anchor = _errorAnchor.currentContext;
      if (anchor != null) Scrollable.ensureVisible(anchor);
    });
  }

  @override
  void dispose() {
    _name.dispose(); _code.dispose(); _priority.dispose(); _notes.dispose();
    for (final line in _lines.values) { line.dispose(); }
    unawaited(_formCubit.close());
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || _readOnly) return;
    final priority = int.tryParse(_priority.text.trim());
    if (!_system && _name.text.trim().isEmpty) {
      _fail(PricingKeys.required); return;
    }
    if (!_system && priority == null) {
      _fail(PricingKeys.invalidPriority); return;
    }
    if (!_system && _from != null && _to != null && !_to!.isAfter(_from!)) {
      _fail(PricingKeys.ruleDateValidation); return;
    }
    final lines = <PricingRuleLine>[];
    for (final entry in _lines.entries) {
      final draft = entry.value;
      if (!draft.included) continue;
      final percentage = num.tryParse(draft.percentage.text.trim());
      if (percentage == null || percentage < 0 || (draft.method == 'margin' && percentage >= 100)) {
        _fail(PricingKeys.ruleLineValidation); return;
      }
      lines.add(PricingRuleLine(priceListId: entry.key, calculationMethod: draft.method,
        percentage: percentage, costBasis: draft.basis,
        roundingIncrement: num.tryParse(draft.rounding.text.trim()), isActive: draft.active));
    }
    final targets = <PricingRuleTarget>[];
    for (final type in _targetTypes) {
      final options = widget.lookups[_lookupName(type)] ?? const <PricingLookupOption>[];
      for (final id in _targets[type] ?? const <int>{}) {
        final existing = widget.rule?.targets.where((t) => t.targetType == type && t.targetId == id).firstOrNull;
        final label = options.where((o) => o.id == id).firstOrNull?.label ?? existing?.targetName;
        targets.add(PricingRuleTarget(id: existing?.id, targetType: type, targetId: id,
          targetName: label, isActive: existing?.isActive ?? true));
      }
    }
    if (widget.lockedProductId != null) {
      targets.removeWhere((target) => target.targetType != 'product' || target.targetId != widget.lockedProductId);
      if (targets.isEmpty) {
        targets.add(PricingRuleTarget(targetType: 'product', targetId: widget.lockedProductId!));
      }
    }
    final targetBlock = pricingRuleTargetEditBlock(
      isSystem: _system,
      existingTargets: widget.rule?.targets.length ?? 0,
      remainingTargets: targets.length,
    );
    if (targetBlock == PricingRuleTargetEditBlock.systemRule) {
      _fail(PricingKeys.ruleSystemReadOnly); return;
    }
    if (targetBlock == PricingRuleTargetEditBlock.lastTarget) {
      _fail(PricingKeys.ruleLastTargetBlocked); return;
    }
    if (!_system && _status == 'active' && (targets.isEmpty || !lines.any((line) => line.isActive))) {
      _fail(PricingKeys.ruleValidationActive); return;
    }
    setState(() { _saving = true; _serverError = null; _validationKey = null; });
    final previous = widget.rule;
    final draft = PricingRule(
      id: previous?.id, code: _system ? previous?.code : _code.text.trim(),
      name: _system ? previous!.name : _name.text.trim(), notes: _notes.text,
      status: _system ? previous!.status : _status, priority: _system ? previous!.priority : priority!,
      isForced: _system ? previous!.isForced : _forced, isSystem: _system,
      validFrom: _system ? previous!.validFrom : _from, validTo: _system ? previous!.validTo : _to,
      lines: lines, targets: _system ? previous!.targets : targets,
    );
    final result = await _formCubit.save(draft);
    if (!mounted) return;
    result.fold(
      (failure) {
        setState(() {
          _saving = false;
          _serverError = failure is PricingRuleServerFailure ? failure.serverMessage : failure.messageKey.tr(context: context);
        });
        _revealError();
      },
      (savedRule) {
        final savedId = savedRule.id;
        if (savedId == null || savedId <= 0) {
          setState(() {
            _saving = false;
            _serverError = PricingKeys.ruleSaveMissingId.tr(context: context);
          });
          return;
        }
        Navigator.of(context).pop(savedId);
      },
    );
  }

  @override
  Widget build(BuildContext context) => AppFormDialog(
    titleKey: _isNew ? PricingKeys.addRule : PricingKeys.editRule,
    subtitleKey: PricingKeys.subtitle,
    isEditing: !_isNew,
    dirty: _dirty,
    busy: _saving,
    saveEnabled: !_readOnly && !_saving,
    onSave: _save,
    onClearAll: _isNew && !_readOnly ? _restore : null,
    onRestoreOriginal: !_isNew && !_readOnly ? _restore : null,
    child: Padding(
      padding: context.ui.padding.symmetric(vertical: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: context.ui.spacing.md,
        children: [
          if (_validationKey != null || _serverError != null) _error(context),
          if (_system) const Align(
            alignment: AlignmentDirectional.centerStart,
            child: AppBadge(label: PricingKeys.ruleSystem, icon: AppIcons.lock),
          ),
          if (!_system) ..._generalFields(context),
          const AppDivider(),
          PricingRuleV2LinesSection(
            priceLists: widget.priceLists, lines: _lines,
            isSystem: _system, readOnly: _readOnly,
            onChanged: () => setState(() {}),
          ),
          const AppDivider(),
          if (!_system)
            AppCollapsible(
              header: const AppText(PricingKeys.ruleAdvanced),
              showDivider: false,
              child: AppTextField(controller: _code, labelKey: PricingKeys.code, textDirection: TextDirection.ltr, enabled: !_readOnly),
            ),
          AppTextField(controller: _notes, labelKey: PricingKeys.ruleNotes, maxLines: 3, enabled: !_readOnly),
        ],
      ),
    ),
  );

  Widget _error(BuildContext context) => KeyedSubtree(
    key: _errorAnchor,
    child: _validationKey != null
        ? InlineBanner(messageKey: _validationKey!, variant: InlineBannerVariant.error)
        : AppText.raw(_serverError!, color: context.ui.theme.colors.error),
  );

  List<Widget> _generalFields(BuildContext context) => [
    AppTextField(controller: _name, labelKey: PricingKeys.entityName, enabled: !_readOnly),
    const AppText(PricingKeys.status, type: AppTextType.titleMedium),
    AppChipSelect<String>(
      options: [
        AppChipOption(value: 'draft', label: PricingKeys.ruleDraft.tr(context: context)),
        AppChipOption(value: 'active', label: PricingKeys.active.tr(context: context)),
        AppChipOption(value: 'disabled', label: PricingKeys.inactive.tr(context: context)),
      ],
      selected: {_status},
      multiple: false,
      enabled: !_readOnly,
      onChanged: (values) => setState(() => _status = values.firstOrNull ?? _status),
    ),
    AppTextField(controller: _priority, labelKey: PricingKeys.priority,
      keyboardType: TextInputType.number, inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9-]'))], enabled: !_readOnly),
    const AppText(PricingKeys.rulePriorityHint, type: AppTextType.bodySmall),
    AppSwitch(value: _forced, labelKey: PricingKeys.ruleForced, onChanged: _readOnly ? null : (value) => setState(() => _forced = value)),
    const AppText(PricingKeys.ruleForcedHint, type: AppTextType.bodySmall),
    PricingFieldRow(
      first: AppDatePickerField(
        label: PricingKeys.ruleDateFrom, value: _from?.toLocal(),
        firstDate: DateTime(2000), lastDate: DateTime(2100),
        enabled: !_readOnly, clearable: !_readOnly,
        onChanged: (value) => setState(() { _from = value; _validationKey = null; }),
      ),
      second: AppDatePickerField(
        label: PricingKeys.ruleDateTo, value: _to?.toLocal(),
        firstDate: DateTime(2000), lastDate: DateTime(2100),
        enabled: !_readOnly, clearable: !_readOnly,
        onChanged: (value) => setState(() { _to = value; _validationKey = null; }),
      ),
    ),
    const AppText(PricingKeys.ruleDateToHint, type: AppTextType.bodySmall),
    const AppDivider(),
    if (widget.lockedProductId != null)
      AppText.raw(PricingKeys.ruleAssignedProduct.tr(
        context: context,
        namedArgs: {'id': '\u2066${widget.lockedProductId}\u2069'},
      ))
    else
      PricingRuleV2TargetsSection(
        repository: widget.repository, rule: widget.rule, lookups: widget.lookups, selected: _targets,
        readOnly: _readOnly,
        onChanged: (type, values) => setState(() => _targets[type] = values),
      ),
  ];

  String _lookupName(String type) => switch (type) {
    'product' => 'products',
    'category' => 'categories',
    'tag' => 'tags',
    'brand' => 'brands',
    _ => 'product_types',
  };
}

class _FormValues {
  const _FormValues({
    required this.name, required this.code, required this.priority,
    required this.notes, required this.status, required this.forced,
    required this.from, required this.to, required this.lines,
    required this.targets,
  });

  final String name, code, priority, notes, status;
  final bool forced;
  final DateTime? from, to;
  final Map<int, (bool, String, String, String, String, bool)> lines;
  final Map<String, Set<int>> targets;

  /// Comparable form of every value, independent of selection order.
  String get signature => [
    name, code, priority, notes, status, forced, from, to, lines,
    for (final entry in targets.entries) (entry.key, entry.value.toList()..sort()),
  ].toString();
}
