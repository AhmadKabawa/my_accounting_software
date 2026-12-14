import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icons.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_switch/app_switch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/features/pricing/price_rules/domain/pricing_rule_v2.dart';
import 'package:accounting_software/app/features/pricing/price_rules/domain/pricing_rule_target_guard.dart';
import 'package:accounting_software/app/features/pricing/shared/domain/pricing_repository.dart';
import 'package:accounting_software/app/features/pricing/shared/domain/pricing_rule_failures.dart';
import 'package:accounting_software/app/features/pricing/price_rules/presentation/pricing_rule_v2_form_cubit.dart';
import 'package:accounting_software/app/features/pricing/shared/presentation/localization/pricing_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/localization/product_pricing_keys.dart';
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
  late final TextEditingController _name, _code, _priority, _notes, _fromText, _toText;
  late String _status;
  late bool _forced;
  DateTime? _from, _to;
  final Map<int, PricingRuleV2LineDraft> _lines = {};
  final Map<String, Set<int>> _targets = {};
  late final PricingRuleV2FormCubit _formCubit;
  bool _saving = false;
  String? _serverError, _validationError;
  bool get _system => widget.rule?.isSystem ?? false;
  bool get _readOnly => widget.readOnly || _system;
  bool get _isNew => widget.rule == null;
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
    _fromText = TextEditingController(text: _dateText(_from));
    _toText = TextEditingController(text: _dateText(_to));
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
  }

  String _dateText(DateTime? date) {
    if (date == null) return '';
    final local = date.toLocal();
    return DateTime(local.year, local.month, local.day).toIso8601String().split('T').first;
  }
  @override
  void dispose() {
    _name.dispose(); _code.dispose(); _priority.dispose(); _notes.dispose();
    _fromText.dispose(); _toText.dispose();
    for (final line in _lines.values) { line.dispose(); }
    unawaited(_formCubit.close());
    super.dispose();
  }

  Future<void> _pickDate({required bool start}) async {
    final initial = (start ? _from : _to) ?? DateTime.now();
    final value = await showDatePicker(context: context, initialDate: initial, firstDate: DateTime(2000), lastDate: DateTime(2100));
    if (!mounted || value == null) return;
    setState(() {
      if (start) { _from = value; _fromText.text = _dateText(value); }
      else { _to = value; _toText.text = _dateText(value); }
      _validationError = null;
    });
  }

  Future<void> _save() async {
    if (_saving || _readOnly) return;
    final priority = int.tryParse(_priority.text.trim());
    if (!_system && _name.text.trim().isEmpty) {
      setState(() => _validationError = PricingKeys.required.tr(context: context)); return;
    }
    if (!_system && priority == null) {
      setState(() => _validationError = PricingKeys.invalidPriority.tr(context: context)); return;
    }
    if (!_system && _from != null && _to != null && !_to!.isAfter(_from!)) {
      setState(() => _validationError = PricingKeys.ruleDateValidation.tr(context: context)); return;
    }
    final lines = <PricingRuleLine>[];
    for (final entry in _lines.entries) {
      final draft = entry.value;
      if (!draft.included) continue;
      final percentage = num.tryParse(draft.percentage.text.trim());
      if (percentage == null || percentage < 0 || (draft.method == 'margin' && percentage >= 100)) {
        setState(() => _validationError = PricingKeys.ruleLineValidation.tr(context: context)); return;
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
      setState(() => _validationError = ProductPricingKeys.directTargetSystemBlocked.tr(context: context)); return;
    }
    if (targetBlock == PricingRuleTargetEditBlock.lastTarget) {
      setState(() => _validationError = ProductPricingKeys.directTargetLastBlocked.tr(context: context)); return;
    }
    if (!_system && _status == 'active' && (targets.isEmpty || !lines.any((line) => line.isActive))) {
      setState(() => _validationError = PricingKeys.ruleValidationActive.tr(context: context)); return;
    }
    setState(() { _saving = true; _serverError = null; _validationError = null; });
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
      (failure) => setState(() {
        _saving = false;
        _serverError = failure is PricingRuleServerFailure ? failure.serverMessage : failure.messageKey.tr(context: context);
      }),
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
    subtitleKey: PricingKeys.subtitle, isEditing: !_isNew, dirty: !_readOnly,
    busy: _saving, saveEnabled: !_readOnly && !_saving, onSave: _save,
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (_system) const AppBadge(label: PricingKeys.ruleSystem, icon: AppIcons.lock),
      if (!_system) ...[
        AppTextField(controller: _name, labelKey: PricingKeys.entityName, enabled: !_readOnly),
        SegmentedButton<String>(
          segments: [
            ButtonSegment(value: 'draft', label: AppText(PricingKeys.ruleDraft)),
            ButtonSegment(value: 'active', label: AppText(PricingKeys.active)),
            ButtonSegment(value: 'disabled', label: AppText(PricingKeys.inactive)),
          ],
          selected: {_status}, onSelectionChanged: _readOnly ? null : (value) => setState(() => _status = value.first),
        ),
        AppTextField(controller: _priority, labelKey: PricingKeys.priority,
          keyboardType: TextInputType.number, inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9-]'))], enabled: !_readOnly),
        const AppText(PricingKeys.rulePriorityHint),
        AppSwitch(value: _forced, labelKey: PricingKeys.ruleForced, onChanged: _readOnly ? null : (value) => setState(() => _forced = value)),
        const AppText(PricingKeys.ruleForcedHint),
        AppTextField(controller: _fromText, labelKey: PricingKeys.ruleDateFrom, readOnly: true, enabled: !_readOnly, onTap: _readOnly ? null : () => _pickDate(start: true)),
        AppTextField(controller: _toText, labelKey: PricingKeys.ruleDateTo, readOnly: true, enabled: !_readOnly, onTap: _readOnly ? null : () => _pickDate(start: false)),
        const AppText(PricingKeys.ruleDateToHint),
        ExpansionTile(title: const AppText(PricingKeys.ruleAdvanced),
          children: [AppTextField(controller: _code, labelKey: PricingKeys.code, textDirection: TextDirection.ltr, enabled: !_readOnly)]),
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
      ],
      PricingRuleV2LinesSection(
        priceLists: widget.priceLists, lines: _lines, isSystem: _system, readOnly: _readOnly,
        onChanged: () => setState(() {}),
      ),
      AppTextField(controller: _notes, labelKey: PricingKeys.ruleNotes, maxLines: 3, enabled: !_readOnly),
      if (_validationError != null) AppText.raw(_validationError!),
      if (_serverError != null) AppText.raw(_serverError!),
    ]),
  );
  String _lookupName(String type) => switch (type) {
    'product' => 'products',
    'category' => 'categories',
    'tag' => 'tags',
    'brand' => 'brands',
    _ => 'product_types',
  };
}
