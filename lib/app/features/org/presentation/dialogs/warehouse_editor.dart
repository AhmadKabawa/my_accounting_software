import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_searchable_dropdown/searchable_dropdown.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_switch/app_switch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/entity_editor/entity_editor.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_field_row.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_section.dart';
import 'package:accounting_software/app/features/org/domain/org_models.dart';
import 'package:accounting_software/app/features/org/presentation/org_list_cubits.dart';
import 'package:accounting_software/app/features/org/presentation/org_keys.dart';
import 'org_editor_helpers.dart';

Future<Warehouse?> showWarehouseEditor(
  BuildContext context,
  WarehouseListCubit cubit, {
  Branch? branch,
  Warehouse? original,
  bool suggestDamaged = false,
}) {
  final access = context.read<AccessCubit>();
  return showAppFormDialog<Warehouse>(
    context,
    (_) => BlocProvider.value(
      value: access,
      child: WarehouseEditor(
        cubit: cubit,
        branch: branch,
        original: original,
        suggestDamaged: suggestDamaged,
      ),
    ),
  );
}

class WarehouseEditor extends StatefulWidget {
  const WarehouseEditor({
    super.key,
    required this.cubit,
    this.branch,
    this.original,
    this.suggestDamaged = false,
  });
  final WarehouseListCubit cubit;
  final Branch? branch;
  final Warehouse? original;
  final bool suggestDamaged;

  @override
  State<WarehouseEditor> createState() => _WarehouseEditorState();
}

class _WarehouseEditorState extends State<WarehouseEditor> {
  late final _code = TextEditingController(text: widget.original?.code);
  late final _name = TextEditingController(text: widget.original?.name);
  late final _address = TextEditingController(text: widget.original?.address);
  late final _changes = Listenable.merge([_code, _name, _address]);
  late WarehouseType _type;
  late bool _sellable;
  late bool _online;
  late final WarehouseDraft _initial;

  @override
  void initState() {
    super.initState();
    final original = widget.original;
    _type =
        original?.type ??
        (widget.branch == null
            ? WarehouseType.central
            : widget.suggestDamaged
            ? WarehouseType.damaged
            : WarehouseType.general);
    _sellable = !_type.forcedNonSellable && (original?.isSellable ?? true);
    _online = original?.isOnlineFulfillment ?? false;
    _initial = _draft;
  }

  WarehouseDraft get _draft => WarehouseDraft(
    branchId: widget.branch?.id,
    code: _code.text.trim(),
    name: _name.text.trim(),
    address: _address.text.trim(),
    type: _type,
    isSellable: _sellable,
    isOnlineFulfillment: _online,
  );

  @override
  void dispose() {
    for (final controller in [_code, _name, _address]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<EntityEditorOutcome?> _save() async {
    final draft = _draft;
    final original = widget.original;
    if (original != null &&
        original.type == WarehouseType.damaged &&
        draft.type != WarehouseType.damaged &&
        await widget.cubit.risksDamagedReceipt(original)) {
      if (!mounted) return null;
      final confirmed = await showConfirmDialog(
        context,
        titleKey: OrgKeys.editWarehouse,
        messageKey: OrgKeys.lastDamaged,
        severity: ConfirmDialogSeverity.warning,
      );
      if (!confirmed || !mounted) return null;
    }
    if (!mounted) return null;
    return (await widget.cubit.save(
      draft,
      original: original,
    )).fold(orgEditorFailure, EntityEditorSuccess.new);
  }

  void _change(EntityEditorScope scope, VoidCallback update) {
    setState(update);
    scope.clearFailure();
    scope.changed();
  }

  @override
  Widget build(BuildContext context) {
    context.watch<AccessCubit>();
    final original = widget.original;
    final branch = widget.branch;
    return EntityEditor(
      config: EntityEditorConfig(
        titleKey: original == null
            ? OrgKeys.addWarehouse
            : OrgKeys.editWarehouse,
        isEditing: original != null,
        requireDirtyToSave: original != null,
        changes: _changes,
        isDirty: () => _draft != _initial,
        canSave: widget.cubit.canWrite,
        onSave: _save,
        builder: (context, scope) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: context.ui.spacing.mdLg,
          children: [
            FormSection(
              title: OrgKeys.details,
              children: [
                if (branch == null)
                  const AppText(OrgKeys.centralWarehouse)
                else
                  AppText.raw(branch.name, type: AppTextType.titleSmall),
                FormFieldRow(
                  children: [
                    AppTextField(
                      controller: _code,
                      labelKey: OrgKeys.code,
                      readOnly: scope.busy,
                      fieldWidth: AppFieldWidth.small,
                      onChanged: (_) => scope.clearFailure(),
                      validator: (value) =>
                          orgFieldValidation(context, scope, value, 50),
                    ),
                    AppTextField(
                      controller: _name,
                      labelKey: OrgKeys.name,
                      readOnly: scope.busy,
                      validator: (value) =>
                          validateOrgText(context, value, 150),
                    ),
                  ],
                ),
                if (branch != null)
                  SearchableDropdown<WarehouseType>(
                    options: WarehouseType.values
                        .where((type) => type != WarehouseType.central)
                        .toList(),
                    labelKey: OrgKeys.type,
                    optionLabel: (type) =>
                        warehouseTypeLabel(type).tr(context: context),
                    value: _type,
                    clearable: false,
                    showAllOption: false,
                    enabled: !scope.busy,
                    onChanged: (value) {
                      if (value == null) return;
                      _change(scope, () {
                        _type = value;
                        if (value.forcedNonSellable) _sellable = false;
                      });
                    },
                  ),
                AppTextField(
                  controller: _address,
                  labelKey: OrgKeys.address,
                  readOnly: scope.busy,
                ),
              ],
            ),
            FormSection(
              title: OrgKeys.warehouseUsage,
              children: [
                AppSwitch(
                  value: _sellable,
                  labelKey: OrgKeys.sellable,
                  onChanged: scope.busy || _type.forcedNonSellable
                      ? null
                      : (value) => _change(scope, () => _sellable = value),
                ),
                const AppText(OrgKeys.sellableHint, type: AppTextType.bodySmall),
                AppSwitch(
                  value: _online,
                  labelKey: OrgKeys.online,
                  onChanged: scope.busy
                      ? null
                      : (value) => _change(scope, () => _online = value),
                ),
                const AppText(OrgKeys.onlineHint, type: AppTextType.bodySmall),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
