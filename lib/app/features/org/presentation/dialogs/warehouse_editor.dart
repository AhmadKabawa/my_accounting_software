import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_searchable_dropdown/searchable_dropdown.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_switch/app_switch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/features/org/domain/org_models.dart';
import 'package:accounting_software/app/features/org/presentation/org_cubit.dart';
import 'package:accounting_software/app/features/org/presentation/org_keys.dart';

import 'package:accounting_software/app/features/org/presentation/dialogs/org_editor_helpers.dart';

class WarehouseEditor extends StatefulWidget {
  const WarehouseEditor({
    super.key,
    required this.cubit,
    required this.branch,
    this.warehouse,
    this.initialType,
  });

  final OrgCubit cubit;
  final Branch? branch;
  final Warehouse? warehouse;
  final WarehouseType? initialType;

  @override
  State<WarehouseEditor> createState() => _WarehouseEditorState();
}

class _WarehouseEditorState extends State<WarehouseEditor> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _code;
  late final TextEditingController _name;
  late final TextEditingController _address;
  late WarehouseType _type;
  late bool _sellable;
  late bool _online;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final warehouse = widget.warehouse;
    _code = TextEditingController(text: warehouse?.code);
    _name = TextEditingController(text: warehouse?.name);
    _address = TextEditingController(text: warehouse?.address);
    _type = warehouse?.type ?? widget.initialType ??
        (widget.branch == null ? WarehouseType.central : WarehouseType.general);
    _sellable = !_type.forcedNonSellable && (warehouse?.isSellable ?? true);
    _online = warehouse?.isOnlineFulfillment ?? false;
  }

  @override
  void dispose() {
    _code.dispose();
    _name.dispose();
    _address.dispose();
    super.dispose();
  }

  bool get _dirty => _code.text != (widget.warehouse?.code ?? '') ||
      _name.text != (widget.warehouse?.name ?? '') ||
      _address.text != (widget.warehouse?.address ?? '') ||
      _type != widget.warehouse?.type ||
      _sellable != widget.warehouse?.isSellable ||
      _online != widget.warehouse?.isOnlineFulfillment;

  Future<void> _save() async {
    if (_busy || _form.currentState?.validate() != true) return;
    setState(() => _busy = true);
    final original = widget.warehouse;
    if (original != null && original.type == WarehouseType.damaged &&
        _type != WarehouseType.damaged) {
      final risk = await widget.cubit.risksDamagedReceipt(original);
      if (!mounted) return;
      if (risk) {
        final confirmed = await showConfirmDialog(
          context,
          titleKey: OrgKeys.editWarehouse,
          messageKey: OrgKeys.lastDamaged,
          severity: ConfirmDialogSeverity.warning,
        );
        if (!mounted) return;
        if (!confirmed) {
          setState(() => _busy = false);
          return;
        }
      }
    }
    final saved = await widget.cubit.saveWarehouse(
      WarehouseDraft(
        branchId: widget.branch?.id,
        code: _code.text,
        name: _name.text,
        address: _address.text,
        type: _type,
        isSellable: _sellable,
        isOnlineFulfillment: _online,
      ),
      id: widget.warehouse?.id,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (saved != null) Navigator.of(context).pop(saved);
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<OrgCubit, OrgState>(
    bloc: widget.cubit,
    builder: (context, state) => AppFormDialog(
      titleKey: widget.warehouse == null
          ? OrgKeys.addWarehouse : OrgKeys.editWarehouse,
      isEditing: widget.warehouse != null,
      dirty: _dirty,
      busy: _busy || state.saving,
      saveEnabled: !_busy,
      onSave: _save,
      errorKey: state.writeFailure?.messageKey,
      child: Form(
        key: _form,
        onChanged: () => setState(() {}),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const AppText(OrgKeys.branch),
            if (widget.branch == null)
              const AppText(OrgKeys.centralWarehouse)
            else
              AppText.raw(widget.branch!.name),
            context.ui.spacing.gap(AppSpacing.sm),
            AppTextField(
              controller: _code, labelKey: OrgKeys.code,
              validator: (value) => validateOrgText(context, value, 50),
            ),
            AppTextField(
              controller: _name, labelKey: OrgKeys.name,
              validator: (value) => validateOrgText(context, value, 150),
            ),
            SearchableDropdown<WarehouseType>(
              options: widget.branch == null
                  ? const [WarehouseType.central]
                  : WarehouseType.values
                      .where((value) => value != WarehouseType.central)
                      .toList(),
              labelKey: OrgKeys.type,
              optionLabel: (value) =>
                  warehouseTypeLabel(value).tr(context: context),
              value: _type,
              clearable: false,
              showAllOption: false,
              enabled: !_busy && widget.branch != null,
              onChanged: (value) {
                if (value == null) return;
                setState(() {
                  _type = value;
                  if (value.forcedNonSellable) _sellable = false;
                });
              },
            ),
            AppSwitch(
              value: !_type.forcedNonSellable && _sellable,
              labelKey: OrgKeys.sellable,
              onChanged: _type.forcedNonSellable || _busy
                  ? null : (value) => setState(() => _sellable = value),
            ),
            AppSwitch(
              value: _online,
              labelKey: OrgKeys.online,
              onChanged: _busy ? null : (value) => setState(() => _online = value),
            ),
            AppTextField(controller: _address, labelKey: OrgKeys.address),
          ],
        ),
      ),
    ),
  );
}
