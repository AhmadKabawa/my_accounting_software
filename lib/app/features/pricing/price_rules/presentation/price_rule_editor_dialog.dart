import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/foundation/validation/app_validator.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_entity_picker/app_entity_picker_adapter.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stepper/app_stepper.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_switch/app_switch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_searchable_dropdown/searchable_dropdown.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_editor/crud_editor.dart';
import 'package:accounting_software/app/features/pricing/price_rules/domain/price_rule.dart';
import 'package:accounting_software/app/features/pricing/price_rules/presentation/widgets/price_rule_preview.dart';
import 'package:accounting_software/app/features/pricing/price_rules/presentation/price_rule_form_cubit.dart';
import 'package:accounting_software/app/features/pricing/shared/domain/pricing_repository.dart';
import 'package:accounting_software/app/features/pricing/shared/presentation/localization/pricing_keys.dart';
class PriceRuleEditorDialog extends StatefulWidget {
  const PriceRuleEditorDialog({super.key, this.item, this.seed, required this.duplicate, required this.lookups, required this.repository, this.productId, this.priceListId, this.suggestedPriority});
  final PriceRule? item;
  final PriceRule? seed;
  final bool duplicate;
  final Map<String, List<PricingLookupOption>> lookups;
  final PricingRepository repository;
  final int? productId;
  final int? priceListId;
  final int? suggestedPriority;
  @override
  State<PriceRuleEditorDialog> createState() => _PriceRuleEditorDialogState();
}
class _PriceRuleEditorDialogState extends State<PriceRuleEditorDialog> {
  late final CrudEditorFields _fields;
  int _step = 0;
  late PricingScopeType _scope;
  int? _productTypeId, _categoryId, _brandId, _productId, _tagId;
  int? _priceListId;
  late String _method, _costBasis;
  late bool _active;
  final Map<String, String> _errors = {};
  bool _conflictWarning = false;
  bool _conflictAcknowledged = false;
  CrudEditorScope? _currentScope;
  PriceRule? get _source => widget.item ?? widget.seed;
  PricingLookupOption? get _selectedList {
    for (final option in widget.lookups['price_lists'] ?? []) {
      if (option.id == _priceListId) return option;
    }
    return null;
  }
  int? get _targetId => switch (_scope) {
    PricingScopeType.productType => _productTypeId,
    PricingScopeType.category => _categoryId,
    PricingScopeType.brand => _brandId,
    PricingScopeType.tag => _tagId,
    PricingScopeType.product => _productId,
    _ => null,
  };
  @override
  void initState() {
    super.initState();
    final source = _source;
    _fields = CrudEditorFields(initialValues: {
      'name': source?.name ?? '', 'code': widget.duplicate ? '' : source?.code ?? '',
      'percentage': source?.percentage ?? '0', 'priority': (widget.suggestedPriority ?? source?.priority ?? 0).toString(),
    });
    _scope = widget.productId != null ? PricingScopeType.product : source?.scopeType ?? PricingScopeType.all;
    _productTypeId = source?.productTypeId; _categoryId = source?.categoryId;
    _brandId = source?.brandId; _productId = widget.productId ?? source?.productId;
    _tagId = source?.tagId;
    _priceListId = widget.priceListId ?? source?.priceListId;
    _method = source?.calculationMethod ?? 'markup';
    _costBasis = source?.costBasis ?? 'last_purchase';
    _active = source?.isActive ?? true;
  }
  @override
  void dispose() { _fields.dispose(); super.dispose(); }
  bool get _extraDirty {
    final s = _source;
    return _scope != (s?.scopeType ?? PricingScopeType.all) ||
      _productTypeId != s?.productTypeId || _categoryId != s?.categoryId ||
      _brandId != s?.brandId || _productId != (widget.productId ?? s?.productId) ||
      _tagId != s?.tagId ||
      _priceListId != (widget.priceListId ?? s?.priceListId) ||
      _method != (s?.calculationMethod ?? 'markup') ||
      _costBasis != (s?.costBasis ?? 'last_purchase') || _active != (s?.isActive ?? true);
  }
  void _changeScope(PricingScopeType value) {
    if (widget.productId != null) return;
    setState(() {
      _scope = value; _productTypeId = null; _categoryId = null;
      _brandId = null; _productId = null; _tagId = null; _errors.remove('scope');
      _conflictWarning = false; _conflictAcknowledged = false;
    });
  }
  void _setTarget(int? id) {
    setState(() {
      _productTypeId = _scope == PricingScopeType.productType ? id : null;
      _categoryId = _scope == PricingScopeType.category ? id : null;
      _brandId = _scope == PricingScopeType.brand ? id : null;
      _productId = _scope == PricingScopeType.product ? (widget.productId ?? id) : null;
      _tagId = _scope == PricingScopeType.tag ? id : null;
      _errors.remove('scope'); _conflictWarning = false; _conflictAcknowledged = false;
    });
  }
  VoidCallback? _clearExtra() {
    final step = _step;
    final scope = _scope;
    final productTypeId = _productTypeId;
    final categoryId = _categoryId;
    final brandId = _brandId;
    final productId = _productId;
    final tagId = _tagId;
    final priceListId = _priceListId;
    final method = _method;
    final costBasis = _costBasis;
    final active = _active;
    final errors = Map<String, String>.from(_errors);
    final conflictWarning = _conflictWarning;
    final conflictAcknowledged = _conflictAcknowledged;
    setState(() {
      _step = 0;
      _scope = widget.productId == null ? PricingScopeType.all : PricingScopeType.product;
      _productTypeId = null;
      _categoryId = null;
      _brandId = null;
      _productId = widget.productId;
      _tagId = null;
      _priceListId = widget.priceListId;
      _method = 'markup';
      _costBasis = 'last_purchase';
      _active = true;
      _errors.clear();
      _conflictWarning = false;
      _conflictAcknowledged = false;
    });
    return () => setState(() {
      _step = step;
      _scope = scope;
      _productTypeId = productTypeId;
      _categoryId = categoryId;
      _brandId = brandId;
      _productId = productId;
      _tagId = tagId;
      _priceListId = priceListId;
      _method = method;
      _costBasis = costBasis;
      _active = active;
      _errors
        ..clear()
        ..addAll(errors);
      _conflictWarning = conflictWarning;
      _conflictAcknowledged = conflictAcknowledged;
    });
  }
  void _resetExtra() {
    final s = _source;
    setState(() {
      _step = 0; _scope = widget.productId != null ? PricingScopeType.product : s?.scopeType ?? PricingScopeType.all;
      _productTypeId = s?.productTypeId; _categoryId = s?.categoryId;
      _brandId = s?.brandId; _productId = widget.productId ?? s?.productId;
      _tagId = s?.tagId;
      _priceListId = widget.priceListId ?? s?.priceListId;
      _method = s?.calculationMethod ?? 'markup';
      _costBasis = s?.costBasis ?? 'last_purchase'; _active = s?.isActive ?? true;
      _errors.clear(); _conflictWarning = false; _conflictAcknowledged = false;
    });
  }
  Future<void> _save(CrudEditorScope scope) async {
    if (_step < 2) {
      if (scope.formKey.currentState?.validate() != true) return;
      setState(() => _step++);
      return;
    }
    if (scope.formKey.currentState?.validate() != true) return;
    if (_scope != PricingScopeType.all && _scope != PricingScopeType.multiple && _targetId == null) {
      setState(() => _errors['scope'] = PricingKeys.noScopeTarget.tr(context: context));
      return;
    }
    final priority = int.tryParse(_fields['priority'].text.trim());
    if (priority == null) { setState(() => _errors['priority'] = PricingKeys.invalidPriority.tr(context: context)); return; }
    final draft = PriceRuleDraft(
      name: _fields['name'].text, code: _fields['code'].text,
      calculationMethod: _method, percentage: _fields['percentage'].text,
      costBasis: _costBasis, priority: priority, isActive: _active,
      productTypeId: _productTypeId, categoryId: _categoryId, brandId: _brandId,
      productId: widget.productId ?? _productId,
      tagId: _tagId,
      priceListId: widget.priceListId ?? _priceListId,
      targetCurrencyId: null,
      isSystem: widget.duplicate ? false : (_source?.isSystem ?? false),
      status: _active ? 'active' : (_source?.status ?? 'disabled'),
      roundingIncrement: _priceListId == _source?.priceListId ? _source?.roundingIncrement : null,
      lineIsActive: _active ? true : (_source?.lineIsActive ?? true),
    );
    if ((_source?.targetsCount ?? 0) > 1 || (_source?.linesCount ?? 0) > 1) {
      setState(() => _errors['scope'] = PricingKeys.complexRuleReadOnly.tr(context: context));
      return;
    }
    await context.read<PriceRuleFormCubit>().save(id: widget.item?.id, draft: draft);
  }
  List<AppEntityOption<int>> _options(String key) => [
    for (final item in widget.lookups[key] ?? [])
      AppEntityOption(value: item.id, label: item.label, code: item.code, isActive: item.isActive),
  ];
  @override
  Widget build(BuildContext context) => CrudEditorDialog<PriceRuleFormCubit, PriceRuleFormStatus, PriceRuleFormEffect>(
    cubit: context.read<PriceRuleFormCubit>(), fields: _fields,
    mode: widget.duplicate ? CrudEditorMode.duplicate : widget.item == null ? CrudEditorMode.add : CrudEditorMode.edit,
    labels: CrudEditorLabels(addTitle: PricingKeys.addRule, editTitle: PricingKeys.editRule,
      duplicateTitle: PricingKeys.duplicateTitle, subtitle: PricingKeys.subtitle,
      save: PricingKeys.save, cancel: PricingKeys.cancel),
    isSaving: (s) => s == PriceRuleFormStatus.saving,
    outcome: (e) => switch (e) {
      PriceRuleSavedEffect(:final item) => CrudEditorSuccess(item.id),
      PriceRuleSaveFailedEffect(:final failure) => CrudEditorFailure(failure.messageKey),
    },
    onFailure: (e) { if (e is PriceRuleSaveFailedEffect && e.field != null) setState(() => _errors[e.field!] = e.failure.messageKey.tr(context: context)); },
    onSave: () => _save(_currentScope!),
    extraDirty: _extraDirty,
    onReset: _resetExtra,
    onClearAll: _clearExtra,
    saveLabelBuilder: () => _step == 2 ? PricingKeys.save : PricingKeys.next,
    builder: (context, scope) { _currentScope = scope; return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      AppStepper(steps: const [
        AppStep(label: PricingKeys.basic), AppStep(label: PricingKeys.calculation), AppStep(label: PricingKeys.application),
      ], currentIndex: _step, onStepTap: (v) {
        if (v <= _step) { setState(() => _step = v); return; }
        if (scope.formKey.currentState?.validate() == true) setState(() => _step++);
      }),
      if (_step == 0) ...[
        AppTextField(controller: _fields['name'], labelKey: PricingKeys.entityName,
          onChanged: (_) => setState(() { _errors.remove('name'); }),
          validator: (v) => _errors['name'] ?? AppValidator.validate(v, [ValidationRule.required, ValidationRule.maxLength], params: {ValidationRule.maxLength: 150})),
        AppTextField(controller: _fields['code'], labelKey: PricingKeys.code, textDirection: TextDirection.ltr,
          onChanged: (_) => setState(() { _errors.remove('code'); }),
          validator: (v) => _errors['code'] ?? AppValidator.validate(v, [ValidationRule.required, ValidationRule.maxLength], params: {ValidationRule.maxLength: 50})),
        AppSwitch(value: _active, labelKey: PricingKeys.isActive, onChanged: (v) => setState(() { _active = v; _conflictAcknowledged = false; _conflictWarning = false; })),
      ] else if (_step == 1) ...[
        SearchableDropdown<String>(options: const ['markup','margin'], labelKey: PricingKeys.calculationMethod,
          value: _method, optionLabel: (v) => (v == 'markup' ? PricingKeys.markup : PricingKeys.margin).tr(context: context),
          onChanged: (v) { if (v != null) setState(() { _method = v; _conflictWarning = false; _conflictAcknowledged = false; }); }),
        AppTextField(controller: _fields['percentage'], labelKey: PricingKeys.percentage,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,4}'))],
          onChanged: (_) => setState(() { _conflictWarning = false; _conflictAcknowledged = false; }),
          validator: (v) {
            final p = double.tryParse(v?.trim() ?? '');
            if (p == null || p < 0 || (_method == 'margin' && p >= 100)) return PricingKeys.percentageInvalid.tr(context: context);
            return null;
          }),
        SearchableDropdown<String>(options: const ['last_purchase','average'], labelKey: PricingKeys.costBasis,
          value: _costBasis, optionLabel: (v) => (v == 'average' ? PricingKeys.average : PricingKeys.lastPurchase).tr(context: context),
          onChanged: (v) { if (v != null) setState(() { _costBasis = v; _conflictWarning = false; _conflictAcknowledged = false; }); }),
      ] else ...[
        if (widget.productId == null)
          SearchableDropdown<PricingScopeType>(
            options: const [PricingScopeType.all, PricingScopeType.productType, PricingScopeType.category, PricingScopeType.brand, PricingScopeType.tag, PricingScopeType.product],
            labelKey: PricingKeys.scope, value: _scope == PricingScopeType.multiple ? null : _scope,
            optionLabel: (v) => _scopeKey(v).tr(context: context),
            onChanged: (v) { if (v != null) _changeScope(v); })
        else
          AppText(PricingKeys.product),
        if ((_source?.targetsCount ?? 0) > 1 || (_source?.linesCount ?? 0) > 1)
          const AppText(PricingKeys.complexRuleReadOnly),
        if (_scope == PricingScopeType.multiple) ...[
          const AppText(PricingKeys.multipleScope),
          AppText.raw((_source?.scopeLabels ?? []).join(' · ')),
        ] else if (_scope != PricingScopeType.all && widget.productId == null) ...[
          AppEntityPickerAdapter<int>(label: _scopeKey(_scope).tr(context: context),
            options: _options(_tableForScope(_scope)),
            selected: _targetId == null ? const [] : [_targetId!],
            errorText: _errors['scope'],
            onChanged: (values) => _setTarget(values.isEmpty ? null : values.first)),
        ],
        if (widget.priceListId == null)
          AppEntityPickerAdapter<int>(label: PricingKeys.priceList.tr(context: context),
            options: _options('price_lists'), selected: _priceListId == null ? const [] : [_priceListId!], errorText: _errors['priceList'],
            onChanged: (values) => setState(() { _priceListId = values.isEmpty ? null : values.first; _errors.remove('priceList'); _conflictWarning = false; _conflictAcknowledged = false; }))
        else
          AppText.raw(_selectedList?.label ?? PricingKeys.priceList.tr(context: context)),
        AppTextField(controller: _fields['priority'], labelKey: PricingKeys.priority,
          keyboardType: TextInputType.number, inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          onChanged: (_) => setState(() { _errors.remove('priority'); _conflictAcknowledged = false; _conflictWarning = false; }),
          validator: (v) => _errors['priority'] ?? (int.tryParse(v?.trim() ?? '') == null ? PricingKeys.invalidPriority.tr(context: context) : null)),
        if (_errors['scope'] != null) AppText.raw(_errors['scope']!),
        PriceRulePreview(method: _method, percentage: _fields['percentage'].text,
          roundingIncrement: double.tryParse(
            _priceListId == _source?.priceListId
                ? (_source?.roundingIncrement ?? _selectedList?.roundingIncrement ?? '')
                : (_selectedList?.roundingIncrement ?? ''),
          ),
          decimalPlaces: _selectedList?.decimalPlaces),
        const AppText(PricingKeys.scopePriorityWarning),
        const AppText(PricingKeys.missingCostBehavior),
        const AppText(PricingKeys.roundingMethodGap),
        if (_conflictWarning) const AppText(PricingKeys.conflictWarning),
      ],
      if (_step > 0) Align(alignment: AlignmentDirectional.centerStart,
        child: AppButton(PricingKeys.back, onPressed: () => setState(() => _step--), variant: AppButtonVariant.outlined)),
    ]); },
  );
  AppKey _scopeKey(PricingScopeType v) => switch (v) {
    PricingScopeType.all => PricingKeys.allScope, PricingScopeType.productType => PricingKeys.productType,
    PricingScopeType.category => PricingKeys.category, PricingScopeType.brand => PricingKeys.brand,
    PricingScopeType.tag => PricingKeys.tag, PricingScopeType.product => PricingKeys.product, PricingScopeType.multiple => PricingKeys.multipleScope,
  };
  String _tableForScope(PricingScopeType v) => switch (v) {
    PricingScopeType.productType => 'product_types', PricingScopeType.category => 'categories',
    PricingScopeType.brand => 'brands', PricingScopeType.tag => 'tags',
    PricingScopeType.product => 'products', _ => '',
  };
}
