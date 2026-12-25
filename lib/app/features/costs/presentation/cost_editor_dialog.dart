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
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/entity_editor/entity_editor.dart';
import 'package:accounting_software/app/features/costs/domain/cost_entry.dart';
import 'package:accounting_software/app/features/costs/domain/cost_input_validator.dart';
import 'package:accounting_software/app/features/costs/presentation/cubit/costs_form_cubit.dart';
import 'package:accounting_software/app/features/costs/presentation/localization/costs_keys.dart';

Future<bool> showCostEditor(
  BuildContext context,
  CostEntry row, {
  bool model = false,
}) async {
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
  late final Listenable _changes;
  bool _previewRequested = false;
  String? _previewError;
  int? _currencyId;
  StreamSubscription<CostsFormEffect>? _effects;
  Completer<EntityEditorOutcome>? _saveCompleter;

  bool get _dirty =>
      _cost.text.trim() != widget.row.averageCost.trim() ||
      _reason.text.isNotEmpty ||
      _currencyId != widget.row.currencyId;

  @override
  void initState() {
    super.initState();
    _cost = TextEditingController(text: widget.row.averageCost);
    _currencyId = widget.row.currencyId;
    _changes = Listenable.merge([_cost, _reason]);
    final cubit = context.read<CostsFormCubit>();
    cubit.loadCurrencies();
    if (widget.model) cubit.loadModelVariants(widget.row.productId);
    _effects = cubit.effectStream.listen(_handleEffect);
  }

  void _handleEffect(CostsFormEffect effect) {
    if (!mounted) return;
    if (effect is CostsSaved) {
      final completer = _saveCompleter;
      _saveCompleter = null;
      if (completer != null && !completer.isCompleted) {
        completer.complete(const EntityEditorSuccess(true));
      }
    } else if (effect is CostsFormFailed) {
      final completer = _saveCompleter;
      if (completer != null && !completer.isCompleted) {
        _saveCompleter = null;
        completer.complete(EntityEditorFailure(effect.failure.messageKey));
      } else {
        setState(() {
          _previewError = effect.failure.messageKey.tr(context: context);
        });
      }
    }
  }

  @override
  void dispose() {
    _effects?.cancel();
    _cost.dispose();
    _reason.dispose();
    super.dispose();
  }

  Future<void> _preview() async {
    final cubit = context.read<CostsFormCubit>();
    if (widget.model && cubit.modelVariantIds.isEmpty) {
      setState(() {
        _previewError = CostsKeys.previewUnavailable.tr(context: context);
      });
      return;
    }
    final matchingCurrencies = cubit.currencies
        .where((currency) => currency.id == _currencyId);
    final selectedCurrency = matchingCurrencies.isEmpty
        ? null
        : matchingCurrencies.first;
    if (selectedCurrency == null || !selectedCurrency.isBase) {
      setState(() {
        _previewError = CostsKeys.previewBaseOnly.tr(context: context);
      });
      return;
    }
    if (CostInputValidator.validateCost(_cost.text) != null) {
      setState(() {
        _previewError = CostsKeys.invalidCost.tr(context: context);
      });
      return;
    }
    setState(() {
      _previewError = null;
      _previewRequested = true;
    });
    if (widget.model) {
      await cubit.previewModel(_cost.text.trim());
    } else {
      await cubit.previewChange([widget.row.variantId], _cost.text.trim());
    }
  }

  Future<EntityEditorOutcome?> _save() async {
    final cubit = context.read<CostsFormCubit>();
    final costError = CostInputValidator.validateCost(_cost.text);
    final reasonError = CostInputValidator.validateReason(_reason.text);
    final currencyExists = cubit.currencies.any(
      (currency) => currency.id == _currencyId,
    );
    if (costError != null) {
      return const EntityEditorFailure(CostsKeys.invalidCost);
    }
    if (reasonError != null) {
      return EntityEditorFailure(
        reasonError == 'reason_too_long'
            ? CostsKeys.reasonTooLong
            : CostsKeys.reasonRequired,
      );
    }
    if (!currencyExists || _currencyId == null) {
      return const EntityEditorFailure(CostsKeys.currencyRequired);
    }

    final completer = Completer<EntityEditorOutcome>();
    _saveCompleter = completer;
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
    return completer.future;
  }

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<CostsFormCubit, CostsFormStatus>(
        builder: (context, status) {
          final cubit = context.read<CostsFormCubit>();
          final matchingCurrencies = cubit.currencies
              .where((currency) => currency.id == _currencyId);
          final selectedCurrency = matchingCurrencies.isEmpty
              ? null
              : matchingCurrencies.first;
          final busy = status != CostsFormStatus.idle;
          return EntityEditor(
            config: EntityEditorConfig(
              titleKey: widget.model
                  ? CostsKeys.editModelCost
                  : CostsKeys.editCost,
              isEditing: true,
              requireDirtyToSave: true,
              changes: _changes,
              isDirty: () => _dirty,
              saving: busy,
              canSave: !busy,
              legacyColumnSpacing: true,
              onSave: _save,
              builder: (context, scope) => SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AppText.raw(
                      '${widget.row.productName} · ${widget.row.sku}',
                    ),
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
                      isLoading: cubit.currencies.isEmpty &&
                          cubit.currenciesFailure == null,
                      errorText: cubit.currenciesFailure?.messageKey.tr(
                        context: context,
                      ),
                      onChanged: (values) {
                        if (scope.busy || values.isEmpty) return;
                        setState(() {
                          _currencyId = values.first;
                          _previewError = null;
                          _previewRequested = false;
                          cubit.clearPreview();
                        });
                        scope.clearFailure();
                        scope.changed();
                      },
                    ),
                    AppTextField(
                      controller: _cost,
                      labelKey: CostsKeys.averageCost,
                      enabled: !scope.busy,
                      validator: (value) =>
                          CostInputValidator.validateCost(value ?? '') == null
                              ? null
                              : CostsKeys.invalidCost.tr(context: context),
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      textDirection: TextDirection.ltr,
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                      ],
                      onChanged: (_) {
                        cubit.clearPreview();
                        setState(() {
                          _previewError = null;
                          _previewRequested = false;
                        });
                        scope.clearFailure();
                      },
                    ),
                    AppTextField(
                      controller: _reason,
                      labelKey: CostsKeys.reason,
                      enabled: !scope.busy,
                      maxLines: 3,
                      validator: (value) {
                        final error = CostInputValidator.validateReason(
                          value ?? '',
                        );
                        if (error == null) return null;
                        return error == 'reason_too_long'
                            ? CostsKeys.reasonTooLong.tr(context: context)
                            : CostsKeys.reasonRequired.tr(context: context);
                      },
                      onChanged: (_) => scope.clearFailure(),
                    ),
                    if (selectedCurrency != null && !selectedCurrency.isBase)
                      const AppText(CostsKeys.previewBaseOnly),
                    if (_previewError != null)
                      AppText.raw(_previewError!),
                    AppButton(
                      CostsKeys.preview,
                      variant: AppButtonVariant.outlined,
                      onPressed: busy ? null : _preview,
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
                          '${item.quantityOnHand} · ${item.oldAverageCost} → '
                          '${item.newAverageCost} · ${item.valuationDelta}',
                        ),
                    ],
                  ],
                ),
              ),
            ),
          );
        },
      );
}
