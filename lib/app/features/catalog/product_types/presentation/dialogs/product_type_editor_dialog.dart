import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/foundation/validation/app_validator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_switch/app_switch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_editor/crud_editor.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/entity/product_type.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/entity/product_type_draft.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/cubit/product_type_form/product_type_form_cubit.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/cubit/product_type_form/product_type_form_effect.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/dialogs/product_type_editor_labels.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/localization/product_types_keys.dart';

class ProductTypeEditorDialog extends StatefulWidget {
  const ProductTypeEditorDialog({
    super.key,
    this.productType,
    this.duplicate = false,
    this.initialName,
  });

  final ProductType? productType;
  final bool duplicate;

  final String? initialName;
  @override
  State<ProductTypeEditorDialog> createState() =>
      _ProductTypeEditorDialogState();
}

class _ProductTypeEditorDialogState extends State<ProductTypeEditorDialog> {
  late final CrudEditorFields _fields;
  late final bool _initialActive;
  bool _active = true;

  TextEditingController get _name => _fields['name'];
  TextEditingController get _code => _fields['code'];
  TextEditingController get _description => _fields['description'];
  TextEditingController get _sortOrder => _fields['sortOrder'];

  @override
  void initState() {
    super.initState();
    final item = widget.productType;
    _initialActive = item?.isActive ?? true;
    _active = _initialActive;
    _fields = CrudEditorFields(
      initialValues: {
        'name': item == null
            ? (widget.initialName?.trim().isNotEmpty == true
                  ? widget.initialName!.trim()
                  : '')
            : widget.duplicate
            ? '${item.name} ${ProductTypesKeys.copySuffix.tr(context: context)}'
            : item.name,
        'code': item == null
            ? ''
            : widget.duplicate
            ? '${item.code.length > 45 ? item.code.substring(0, 45) : item.code}_COPY'
            : item.code,
        'description': item?.description ?? '',
        'sortOrder': (item?.sortOrder ?? 0).toString(),
      },
    );
  }

  @override
  void dispose() {
    _fields.dispose();
    super.dispose();
  }

  Future<void> _save() => context.read<ProductTypeFormCubit>().save(
    id: widget.duplicate ? null : widget.productType?.id,
    copyFromProductTypeId: widget.duplicate ? widget.productType?.id : null,
    draft: ProductTypeDraft(
      name: _name.text.trim(),
      code: _code.text.trim(),
      description: _description.text.trim(),
      sortOrder: int.tryParse(_sortOrder.text.trim()) ?? 0,
      isActive:
          widget.duplicate ||
              widget.productType == null ||
              _active != widget.productType!.isActive
          ? _active
          : null,
    ),
  );

  @override
  Widget build(BuildContext context) =>
      CrudEditorDialog<
        ProductTypeFormCubit,
        ProductTypeFormStatus,
        ProductTypeFormEffect
      >(
        cubit: context.read<ProductTypeFormCubit>(),
        fields: _fields,
        mode: widget.duplicate
            ? CrudEditorMode.duplicate
            : widget.productType == null
            ? CrudEditorMode.add
            : CrudEditorMode.edit,
        labels: productTypeEditorLabels,
        isSaving: (status) => status == ProductTypeFormStatus.saving,
        outcome: (effect) => switch (effect) {
          ProductTypeSavedEffect(:final productType) => CrudEditorSuccess(
            productType.id,
          ),
          ProductTypeSaveFailedEffect(:final messageKey) => CrudEditorFailure(
            messageKey,
          ),
        },
        onSave: _save,
        extraDirty: _active != _initialActive,
        onReset: () {
          if (_active != _initialActive) {
            setState(() => _active = _initialActive);
          }
        },
        builder: (context, scope) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppTextField(
              controller: _name,
              labelKey: ProductTypesKeys.nameLabel,
              validator: (value) => AppValidator.validate(
                value,
                [ValidationRule.required, ValidationRule.maxLength],
                params: {ValidationRule.maxLength: 150},
                customKeys: {
                  ValidationRule.maxLength: ProductTypesKeys.nameTooLong,
                },
              ),
              onChanged: (_) => scope.clearFailure(),
              textCapitalization: TextCapitalization.words,
            ),
            AppTextField(
              controller: _code,
              labelKey: ProductTypesKeys.codeLabel,
              helperKey: !widget.duplicate &&
                      (widget.productType?.codeLocked ?? false)
                  ? ProductTypesKeys.codeLocked
                  : null,
              readOnly:
                  !widget.duplicate &&
                  (widget.productType?.codeLocked ?? false),
              validator: (value) => AppValidator.validate(
                value,
                [ValidationRule.required, ValidationRule.maxLength],
                params: {ValidationRule.maxLength: 50},
                customKeys: {
                  ValidationRule.maxLength: ProductTypesKeys.codeTooLong,
                },
              ),
              onChanged: (_) => scope.clearFailure(),
              textDirection: TextDirection.ltr,
              textCapitalization: TextCapitalization.characters,
              inputFormatters: [LengthLimitingTextInputFormatter(50)],
            ),
            AppTextField(
              controller: _description,
              labelKey: ProductTypesKeys.descriptionLabel,
              maxLines: 3,
              onChanged: (_) => scope.clearFailure(),
            ),
            AppTextField(
              controller: _sortOrder,
              labelKey: ProductTypesKeys.sortOrderLabel,
              keyboardType: const TextInputType.numberWithOptions(signed: true),
              validator: (value) => AppValidator.validate(
                value,
                [ValidationRule.required, ValidationRule.pattern],
                params: {ValidationRule.pattern: RegExp(r'^-?[0-9]+$')},
                customKeys: {
                  ValidationRule.pattern: ProductTypesKeys.sortOrderInvalid,
                },
              ),
              onChanged: (_) => scope.clearFailure(),
            ),
            AppSwitch(
              value: _active,
              labelKey: widget.productType == null
                  ? ProductTypesKeys.activeOnCreate
                  : ProductTypesKeys.active,
              onChanged: scope.busy
                  ? null
                  : (value) {
                      setState(() => _active = value);
                      scope.clearFailure();
                    },
            ),
          ],
        ),
      );
}
