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
  StreamSubscription<CostsFormEffect>? _effects;

  @override
  void initState() {
    super.initState();
    _cost = TextEditingController(text: widget.row.averageCost);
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
      _cost.text != widget.row.averageCost || _reason.text.isNotEmpty;

  Future<void> _preview() async {
    if (widget.model && context.read<CostsFormCubit>().modelVariantIds.isEmpty) {
      setState(() => _saveError = CostsKeys.previewUnavailable.tr(context: context));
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
    setState(() {
      _costError = costError == null ? null : CostsKeys.invalidCost.tr(context: context);
      _reasonError = reasonError == null ? null : (reasonError == 'reason_too_long' ? CostsKeys.reasonTooLong.tr(context: context) : CostsKeys.reasonRequired.tr(context: context));
      _saveError = null;
    });
    if (costError != null || reasonError != null) return;
    final cubit = context.read<CostsFormCubit>();
    if (widget.model) {
      await cubit.saveModel(
        productId: widget.row.productId,
        cost: _cost.text.trim(),
        currencyId: widget.row.currencyId,
        reason: _reason.text.trim(),
      );
    } else {
      await cubit.saveVariant(
        variantId: widget.row.variantId,
        cost: _cost.text.trim(),
        currencyId: widget.row.currencyId,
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
              AppText.raw(widget.row.currencyCode),
              AppTextField(
                controller: _cost,
                labelKey: CostsKeys.averageCost,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                textDirection: TextDirection.ltr,
                inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
                onChanged: (_) => setState(() => _costError = null),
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
              AppButton(
                CostsKeys.preview,
                variant: AppButtonVariant.outlined,
                onPressed: status == CostsFormStatus.idle ? _preview : null,
              ),
              if (widget.model && cubit.modelLookupFailure != null)
                const AppText(CostsKeys.previewUnavailable),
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
