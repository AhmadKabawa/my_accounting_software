import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_entity_picker/app_entity_picker_adapter.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/features/costs/domain/cost_entry.dart';
import 'package:accounting_software/app/features/costs/domain/cost_input_validator.dart';
import 'package:accounting_software/app/features/costs/presentation/cubit/costs_form_cubit.dart';
import 'package:accounting_software/app/features/costs/presentation/localization/costs_keys.dart';

Future<bool> showCostEditor(BuildContext context, CostEntry row, {bool model = false}) async {
  if (!sl<AccessCubit>().can(Permissions.costs.manage)) return false;
  final result = await showAppFormDialog<bool>(
    context,
    (_) => BlocProvider(
      create: (_) => sl<CostsFormCubit>(),
      child: _CostEditor(row: row, model: model),
    ),
  );
  return result == true;
}

class _CostEditor extends StatefulWidget {
  const _CostEditor({required this.row, this.model = false});
  final CostEntry row;
  final bool model;
  @override
  State<_CostEditor> createState() => _CostEditorState();
}

class _CostEditorState extends State<_CostEditor> {
  late final TextEditingController _cost;
  final _reason = TextEditingController();
  String? _costError;
  String? _reasonError;
  bool _previewRequested = false;
  String? _saveError;
  int? _currencyId;
  StreamSubscription<CostsFormEffect>? _effects;

  @override
  void initState() {
    super.initState();
    _cost = TextEditingController(text: widget.row.averageCost);
    _currencyId = widget.row.currencyId;
    context.read<CostsFormCubit>().loadCurrencies();
    if (widget.model) context.read<CostsFormCubit>().loadModelVariants(widget.row.productId);
    _effects = context.read<CostsFormCubit>().effectStream.listen((effect) {
      if (!mounted) return;
      if (effect is CostsSaved) {
        Navigator.of(context).pop(true);
      } else if (effect is CostsFormFailed) {
        setState(() => _saveError = effect.failure.messageKey.tr(context: context));
      }
    });
  }

  @override
  void dispose() {
    _effects?.cancel();
    _cost.dispose();
    _reason.dispose();
    super.dispose();
  }

  bool get _dirty =>
      _cost.text != widget.row.averageCost || _reason.text.isNotEmpty ||
      _currencyId != widget.row.currencyId;

  Future<void> _preview() async {
    if (widget.model && context.read<CostsFormCubit>().modelVariantIds.isEmpty) {
      setState(() => _saveError = CostsKeys.previewUnavailable.tr(context: context));
      return;
    }
    final matches = context.read<CostsFormCubit>().currencies.where((c) => c.id == _currencyId);
    final selectedCurrency = matches.isEmpty ? null : matches.first;
    if (selectedCurrency == null || !selectedCurrency.isBase) {
      setState(() => _saveError = CostsKeys.previewBaseOnly.tr(context: context));
      return;
    }
    final validCost = CostInputValidator.validateCost(_cost.text);
    if (validCost != null) {
      setState(() => _costError = CostsKeys.invalidCost.tr(context: context));
      return;
    }
    setState(() { _costError = null; _previewRequested = true; });
    final cubit = context.read<CostsFormCubit>();
    if (widget.model) {
      await cubit.previewModel(_cost.text.trim());
    } else {
      await cubit.previewChange([widget.row.variantId], _cost.text.trim());
    }
  }

  Future<void> _save() async {
    final costError = CostInputValidator.validateCost(_cost.text);
    final reasonError = CostInputValidator.validateReason(_reason.text);
    final currencyMissing = context.read<CostsFormCubit>().currencies.every((c) => c.id != _currencyId);
    setState(() {
      _costError = costError == null ? null : CostsKeys.invalidCost.tr(context: context);
      _reasonError = reasonError == null ? null : (reasonError == 'reason_too_long' ? CostsKeys.reasonTooLong.tr(context: context) : CostsKeys.reasonRequired.tr(context: context));
      _saveError = currencyMissing ? CostsKeys.currencyRequired.tr(context: context) : null;
    });
    if (costError != null || reasonError != null || currencyMissing) return;
    final cubit = context.read<CostsFormCubit>();
    if (widget.model) {
      await cubit.saveModel(
        productId: widget.row.productId,
        cost: _cost.text.trim(),
        currencyId: _currencyId!,
        reason: _reason.text.trim(),
      );
    } else {
      await cubit.saveVariant(
        variantId: widget.row.variantId,
        cost: _cost.text.trim(),
        currencyId: _currencyId!,
        reason: _reason.text.trim(),
      );
    }
  }

  @override
  Widget build(BuildContext context) => BlocConsumer<CostsFormCubit, CostsFormStatus>(
    listener: (context, status) {},
    builder: (context, status) {
      final cubit = context.read<CostsFormCubit>();
      return AppFormDialog(
        titleKey: widget.model ? CostsKeys.editModelCost : CostsKeys.editCost,
        isEditing: true,
        dirty: _dirty,
        busy: status != CostsFormStatus.idle,
        saveEnabled: status == CostsFormStatus.idle && _dirty,
        onSave: _save,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppText.raw(widget.row.productName + ' · ' + widget.row.sku),
              CoreEntityPickerField<int>(
                label: CostsKeys.currency.tr(context: context),
                clearable: false,
                options: [
                  for (final currency in cubit.currencies)
                    AppEntityOption<int>(
                      value: currency.id,
                      label: currency.label,
                      code: currency.code,
                    ),
                ],
                selected: _currencyId == null ? const [] : [_currencyId!],
                isLoading: cubit.currencies.isEmpty && cubit.currenciesFailure == null,
                errorText: cubit.currenciesFailure == null ? null : cubit.currenciesFailure!.messageKey.tr(context: context),
                onChanged: (values) => setState(() {
                  if (values.isNotEmpty) _currencyId = values.first;
                  context.read<CostsFormCubit>().clearPreview();
                  _previewRequested = false;
                }),
              ),
              AppTextField(
                controller: _cost,
                labelKey: CostsKeys.averageCost,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                textDirection: TextDirection.ltr,
                inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
                onChanged: (_) {
                  context.read<CostsFormCubit>().clearPreview();
                  setState(() { _costError = null; _previewRequested = false; });
                },
              ),
              if (_costError != null) AppText.raw(_costError!),
              AppTextField(
                controller: _reason,
                labelKey: CostsKeys.reason,
                maxLines: 3,
                onChanged: (_) => setState(() => _reasonError = null),
              ),
              if (_reasonError != null) AppText.raw(_reasonError!),
              if (_saveError != null) AppText.raw(_saveError!),
              if (_currencyId != null && cubit.currencies.where((c) => c.id == _currencyId).any((c) => !c.isBase))
                const AppText(CostsKeys.previewBaseOnly),
              AppButton(
                CostsKeys.preview,
                variant: AppButtonVariant.outlined,
                onPressed: status == CostsFormStatus.idle ? _preview : null,
              ),
              if (widget.model && cubit.modelLookupFailure != null)
                const AppText(CostsKeys.previewUnavailable),
              if (widget.model && cubit.modelVariantIds.isNotEmpty)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const AppText(CostsKeys.affectedVariants),
                    AppText.raw(cubit.modelVariantIds.length.toString()),
                  ],
                ),
              if (_previewRequested && cubit.previewFailure != null)
                const AppText(CostsKeys.previewUnavailable),
              if (cubit.preview.isNotEmpty) ...[
                const AppText(CostsKeys.quantityOnHand),
                for (final item in cubit.preview)
                  AppText.raw(
                    item.quantityOnHand + ' · ' + item.oldAverageCost + ' → ' +
                    item.newAverageCost + ' · ' + item.valuationDelta,
                  ),
              ],
            ],
          ),
        ),
      );
    },
  );
}
