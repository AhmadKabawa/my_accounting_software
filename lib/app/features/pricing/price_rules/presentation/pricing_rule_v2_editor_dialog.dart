import 'package:flutter/material.dart';
import 'dart:async';
import 'package:flutter/services.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_entity_picker/app_entity_picker_adapter.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_switch/app_switch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/features/pricing/price_rules/domain/pricing_rule_v2.dart';
import 'package:accounting_software/app/features/pricing/shared/domain/pricing_repository.dart';
import 'package:accounting_software/app/features/pricing/shared/domain/pricing_rule_failures.dart';
import 'package:accounting_software/app/features/pricing/price_rules/presentation/pricing_rule_v2_form_cubit.dart';
import 'package:accounting_software/app/features/pricing/shared/presentation/localization/pricing_keys.dart';

class PricingRuleV2EditorDialog extends StatefulWidget {
  const PricingRuleV2EditorDialog({super.key, required this.repository, required this.priceLists, required this.lookups, this.rule});
  final PricingRepository repository;
  final List<PricingRulePriceList> priceLists;
  final Map<String, List<PricingLookupOption>> lookups;
  final PricingRule? rule;
  @override
  State<PricingRuleV2EditorDialog> createState() => _PricingRuleV2EditorDialogState();
}

class _PricingRuleV2EditorDialogState extends State<PricingRuleV2EditorDialog> {
  late final TextEditingController _name, _code, _priority, _notes, _fromText, _toText;
  late String _status;
  late bool _forced;
  DateTime? _from, _to;
  final Map<int, _PricingLineDraft> _lines = {};
  final Map<String, Set<int>> _targets = {};
  late final PricingRuleV2FormCubit _formCubit;
  bool _saving = false;
  String? _serverError, _validationError;
  bool get _system => widget.rule?.isSystem ?? false;
  bool get _isNew => widget.rule == null;
  static const _targetTypes = ['product', 'category', 'tag', 'brand', 'product_type'];

  @override
  void initState() {
    super.initState();
    _formCubit = PricingRuleV2FormCubit(widget.repository);
    final rule = widget.rule;
    _name = TextEditingController(text: rule?.name ?? '');
    _code = TextEditingController(text: rule?.code ?? '');
    _priority = TextEditingController(text: (rule?.priority ?? 0).toString());
    _notes = TextEditingController(text: rule?.notes ?? '');
    _from = rule?.validFrom; _to = rule?.validTo;
    _fromText = TextEditingController(text: _dateText(_from));
    _toText = TextEditingController(text: _dateText(_to));
    _status = rule?.status ?? 'draft'; _forced = rule?.isForced ?? false;
    for (final list in widget.priceLists) {
      final line = rule?.lines.where((item) => item.priceListId == list.id).firstOrNull;
      _lines[list.id] = _PricingLineDraft(
        included: line != null, method: line?.calculationMethod ?? 'markup',
        percentage: line?.percentage.toString() ?? '', basis: line?.costBasis ?? 'last_purchase',
        rounding: line?.roundingIncrement?.toString() ?? '', active: line?.isActive ?? true,
      );
    }
    for (final type in _targetTypes) {
      _targets[type] = rule?.targets.where((target) => target.targetType == type).map((target) => target.targetId).toSet() ?? {};
    }
  }

  String _dateText(DateTime? date) => date == null ? '' : date.toIso8601String().split('T').first;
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
    if (_saving) return;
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
      (_) => Navigator.of(context).pop(true),
    );
  }

  @override
  Widget build(BuildContext context) => AppFormDialog(
    titleKey: _isNew ? PricingKeys.addRule : PricingKeys.editRule,
    subtitleKey: PricingKeys.subtitle, isEditing: !_isNew, dirty: true,
    busy: _saving, saveEnabled: !_saving, onSave: _save,
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (_system) const AppBadge(label: PricingKeys.ruleSystem),
      if (!_system) ...[
        AppTextField(controller: _name, labelKey: PricingKeys.entityName),
        SegmentedButton<String>(
          segments: [
            ButtonSegment(value: 'draft', label: AppText(PricingKeys.ruleDraft)),
            ButtonSegment(value: 'active', label: AppText(PricingKeys.active)),
            ButtonSegment(value: 'disabled', label: AppText(PricingKeys.inactive)),
          ],
          selected: {_status}, onSelectionChanged: (value) => setState(() => _status = value.first),
        ),
        AppTextField(controller: _priority, labelKey: PricingKeys.priority,
          keyboardType: TextInputType.number, inputFormatters: [FilteringTextInputFormatter.digitsOnly]),
        const AppText(PricingKeys.rulePriorityHint),
        AppSwitch(value: _forced, labelKey: PricingKeys.ruleForced, onChanged: (value) => setState(() => _forced = value)),
        const AppText(PricingKeys.ruleForcedHint),
        AppTextField(controller: _fromText, labelKey: PricingKeys.ruleDateFrom, readOnly: true, onTap: () => _pickDate(start: true)),
        AppTextField(controller: _toText, labelKey: PricingKeys.ruleDateTo, readOnly: true, onTap: () => _pickDate(start: false)),
        ExpansionTile(title: const AppText(PricingKeys.ruleAdvanced),
          children: [AppTextField(controller: _code, labelKey: PricingKeys.code, textDirection: TextDirection.ltr)]),
        _buildTargets(),
      ],
      _buildPriceLines(),
      AppTextField(controller: _notes, labelKey: PricingKeys.ruleNotes, maxLines: 3),
      if (_validationError != null) AppText.raw(_validationError!),
      if (_serverError != null) AppText.raw(_serverError!),
    ]),
  );

  Widget _buildTargets() => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
    const AppText(PricingKeys.ruleTargets), const AppText(PricingKeys.ruleTargetsOr),
    for (final type in _targetTypes) ...[
      AppText(_targetLabel(type)),
      AppEntityPickerAdapter<int>(
        label: _targetLabel(type).tr(context: context), options: _targetOptions(type),
        selected: (_targets[type] ?? {}).toList(),
        onChanged: (values) => setState(() => _targets[type] = values.toSet()),
      ),
    ],
  ]);

  Widget _buildPriceLines() => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
    const AppText(PricingKeys.rulePriceLists),
    if (!_system) Align(alignment: AlignmentDirectional.centerStart,
      child: AppButton(PricingKeys.ruleSelectAllLists, onPressed: () => setState(() {
        for (final line in _lines.values) { line.included = true; }
      }))),
    for (final list in widget.priceLists) _priceLine(list),
  ]);

  Widget _priceLine(PricingRulePriceList list) {
    final draft = _lines[list.id]!;
    return Card(child: Padding(padding: const EdgeInsets.all(12), child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        CheckboxListTile(
          value: draft.included, onChanged: (value) => setState(() => draft.included = value ?? false),
          title: Text(list.name),
          subtitle: Text(list.code + ' · ' + PricingKeys.ruleDisplayCurrency.tr(context: context) + ': ' + (list.currencyCode ?? list.currencySymbol ?? '')),
          controlAffinity: ListTileControlAffinity.leading,
        ),
        if (draft.included) ...[
          DropdownButtonFormField<String>(
            value: draft.method, decoration: InputDecoration(labelText: PricingKeys.calculationMethod.tr(context: context)),
            items: [
              DropdownMenuItem(value: 'markup', child: AppText(PricingKeys.markup)),
              DropdownMenuItem(value: 'margin', child: AppText(PricingKeys.margin)),
            ],
            onChanged: (value) => setState(() => draft.method = value ?? 'markup'),
          ),
          AppTextField(controller: draft.percentage, labelKey: PricingKeys.percentage,
            keyboardType: const TextInputType.numberWithOptions(decimal: true)),
          DropdownButtonFormField<String>(
            value: draft.basis, decoration: InputDecoration(labelText: PricingKeys.costBasis.tr(context: context)),
            items: [
              DropdownMenuItem(value: 'last_purchase', child: AppText(PricingKeys.lastPurchase)),
              DropdownMenuItem(value: 'average', child: AppText(PricingKeys.average)),
            ],
            onChanged: (value) => setState(() => draft.basis = value ?? 'last_purchase'),
          ),
          AppTextField(controller: draft.rounding, labelKey: PricingKeys.ruleRounding,
            keyboardType: const TextInputType.numberWithOptions(decimal: true)),
          AppSwitch(value: draft.active, labelKey: PricingKeys.isActive,
            onChanged: (value) => setState(() => draft.active = value)),
        ],
      ],
    )));
  }

  List<AppEntityOption<int>> _targetOptions(String type) {
    final options = (widget.lookups[_lookupName(type)] ?? []).map((item) => AppEntityOption<int>(
      value: item.id, label: item.label, code: item.code, isActive: item.isActive,
      trailing: item.isActive ? null : const AppBadge(label: PricingKeys.ruleInactiveTarget),
    )).toList();
    for (final target in widget.rule?.targets.where((item) => item.targetType == type) ?? const <PricingRuleTarget>[]) {
      if (options.any((option) => option.value == target.targetId)) continue;
      options.add(AppEntityOption<int>(value: target.targetId,
        label: target.targetName ?? target.targetId.toString(), isActive: target.isActive,
        trailing: target.isActive ? null : const AppBadge(label: PricingKeys.ruleInactiveTarget)));
    }
    return options;
  }

  String _lookupName(String type) => switch (type) {
    'product' => 'products', 'category' => 'categories', 'tag' => 'tags',
    'brand' => 'brands', _ => 'product_types',
  };
  AppKey _targetLabel(String type) => switch (type) {
    'product' => PricingKeys.ruleProducts, 'category' => PricingKeys.ruleCategories,
    'tag' => PricingKeys.ruleTags, 'brand' => PricingKeys.ruleBrands,
    _ => PricingKeys.ruleProductTypes,
  };
}

class _PricingLineDraft {
  _PricingLineDraft({required this.included, required this.method, required String percentage, required this.basis, required String rounding, required this.active})
      : percentage = TextEditingController(text: percentage), rounding = TextEditingController(text: rounding);
  bool included;
  String method;
  final TextEditingController percentage;
  String basis;
  final TextEditingController rounding;
  bool active;
  void dispose() { percentage.dispose(); rounding.dispose(); }
}
