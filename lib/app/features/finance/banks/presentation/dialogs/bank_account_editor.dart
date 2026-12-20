import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/entity_editor/entity_editor.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_section.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_field_row.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/features/finance/banks/domain/bank_models.dart';
import 'package:accounting_software/app/features/finance/banks/presentation/bank_keys.dart';
import 'package:accounting_software/app/features/finance/banks/presentation/bank_list_cubits.dart';
import 'package:accounting_software/app/features/finance/banks/presentation/widgets/bank_reference_picker.dart';

class BankAccountEditor extends StatefulWidget {
  const BankAccountEditor({super.key, required this.cubit, this.original});
  final BankAccountsCubit cubit;
  final BankAccount? original;

  @override
  State<BankAccountEditor> createState() => _BankAccountEditorState();
}

class _BankAccountEditorState extends State<BankAccountEditor> {
  late final TextEditingController _name, _number;
  BankReference? _branch, _currency;
  bool _globalSelected = false;
  Object? get _snapshot => (
    _name.text.trim(),
    _number.text.trim(),
    _branch?.id,
    _currency?.id,
    _globalSelected,
  );
  late final Object? _initial;
  late final _changes = Listenable.merge([_name, _number]);

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.original?.draft.name);
    _number = TextEditingController(text: widget.original?.draft.number);
    _branch = widget.original?.branch;
    _currency = widget.original?.currency;
    _initial = _snapshot;
  }

  @override
  void dispose() {
    _name.dispose();
    _number.dispose();
    super.dispose();
  }

  VoidCallback? _restore() {
    final previous = (
      _name.text,
      _number.text,
      _branch,
      _currency,
      _globalSelected,
    );
    setState(() {
      _name.text = widget.original?.draft.name ?? '';
      _number.text = widget.original?.draft.number ?? '';
      _branch = widget.original?.branch;
      _currency = widget.original?.currency;
      _globalSelected = false;
    });
    return () => setState(() {
      _name.text = previous.$1;
      _number.text = previous.$2;
      _branch = previous.$3;
      _currency = previous.$4;
      _globalSelected = previous.$5;
    });
  }

  Future<EntityEditorOutcome> _save() async {
    final original = widget.original;
    final draft = BankAccountDraft(
      bankId: widget.cubit.bank.id,
      currencyId: original?.draft.currencyId ?? _currency?.id ?? 0,
      branchId: original == null ? _branch?.id : original.draft.branchId,
      name: _name.text,
      number: _number.text,
    );
    if (!draft.isValid ||
        original == null && !_globalSelected && _branch == null) {
      return const EntityEditorFailure(BankKeys.invalid);
    }
    final result = await widget.cubit.save(draft, original: original);
    return result.fold(
      (failure) => EntityEditorFailure(failure.messageKey),
      EntityEditorSuccess.new,
    );
  }

  @override
  Widget build(BuildContext context) {
    final original = widget.original;
    final cubit = widget.cubit;
    return EntityEditor(
      config: EntityEditorConfig(
        titleKey: original == null ? BankKeys.newAccount : BankKeys.edit,
        isEditing: original != null,
        requireDirtyToSave: original != null,
        changes: _changes,
        isDirty: () => _snapshot != _initial,
        canSave: original == null
            ? cubit.bank.active &&
                (cubit.access.manageAccounts ||
                    cubit.access.operatingBranchIds.isNotEmpty)
            : cubit.access.canWriteAccount(original.draft.branchId),
        onRestoreOriginal: original == null ? null : _restore,
        onSave: _save,
        builder: (context, scope) => FormSection(
          children: [
            const InlineBanner(messageKey: BankKeys.accountReferenceHint),
            AppText.raw(cubit.bank.draft.name),
            FormFieldRow(
              children: [
                AppTextField(
                  controller: _name,
                  labelKey: BankKeys.accountName,
                  enabled: !scope.busy,
                  onChanged: (_) => scope.clearFailure(),
                ),
                AppTextField(
                  controller: _number,
                  labelKey: BankKeys.number,
                  fieldWidth: AppFieldWidth.small,
                  enabled: !scope.busy,
                  onChanged: (_) => scope.clearFailure(),
                ),
              ],
            ),
            if (original == null) ...[
              BankReferencePicker(
                repository: cubit.repository,
                access: cubit.access,
                kind: BankReferenceKind.branch,
                selected: _branch,
                enabled: !scope.busy,
                onChanged: (value) {
                  _branch = value;
                  _globalSelected = false;
                  setState(() {});
                  scope.clearFailure();
                  scope.changed();
                },
              ),
              if (cubit.access.manageAccounts)
                AppButton(
                  BankKeys.global,
                  icon: _globalSelected ? AppIcons.check : AppIcons.add,
                  variant: _globalSelected
                      ? AppButtonVariant.primary
                      : AppButtonVariant.outlined,
                  onPressed: scope.busy
                      ? null
                      : () {
                          _globalSelected = !_globalSelected;
                          if (_globalSelected) _branch = null;
                          setState(() {});
                          scope.clearFailure();
                          scope.changed();
                        },
              ),
              BankReferencePicker(
                repository: cubit.repository,
                access: cubit.access,
                kind: BankReferenceKind.currency,
                selected: _currency,
                enabled: !scope.busy,
                onChanged: (value) {
                  _currency = value;
                  setState(() {});
                  scope.clearFailure();
                  scope.changed();
                },
              ),
            ] else ...[
              const AppText(BankKeys.sourceFixed),
              const AppText(BankKeys.branch),
              if (original.draft.branchId == null)
                const AppText(BankKeys.global)
              else if (_branch == null)
                const AppText(BankKeys.unknown)
              else
                AppText.raw(_branch!.name),
              const AppText(BankKeys.currency),
              if (_currency == null)
                const AppText(BankKeys.unknown)
              else
                AppText.raw(_currency!.name),
            ],
          ],
        ),
      ),
    );
  }
}

