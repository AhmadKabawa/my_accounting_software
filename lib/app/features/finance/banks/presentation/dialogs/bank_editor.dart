import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/widgets/entity_editor/entity_editor.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_section.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_field_row.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/features/finance/banks/domain/bank_models.dart';
import 'package:accounting_software/app/features/finance/banks/presentation/bank_keys.dart';
import 'package:accounting_software/app/features/finance/banks/presentation/bank_list_cubits.dart';

class BankEditor extends StatefulWidget {
  const BankEditor({super.key, required this.cubit, this.original});
  final BanksListCubit cubit;
  final Bank? original;

  @override
  State<BankEditor> createState() => _BankEditorState();
}

class _BankEditorState extends State<BankEditor> {
  late final TextEditingController _name, _code;
  Object? get _snapshot => (_name.text.trim(), _code.text.trim());
  late final Object? _initial;
  late final _changes = Listenable.merge([_name, _code]);

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.original?.draft.name);
    _code = TextEditingController(text: widget.original?.draft.code);
    _initial = _snapshot;
  }

  @override
  void dispose() {
    _name.dispose();
    _code.dispose();
    super.dispose();
  }

  VoidCallback? _restore() {
    final previous = (_name.text, _code.text);
    setState(() {
      _name.text = widget.original?.draft.name ?? '';
      _code.text = widget.original?.draft.code ?? '';
    });
    return () => setState(() {
      _name.text = previous.$1;
      _code.text = previous.$2;
    });
  }

  Future<EntityEditorOutcome> _save() async {
    final draft = BankDraft(name: _name.text, code: _code.text);
    if (!draft.isValid) {
      return const EntityEditorFailure(BankKeys.invalid);
    }
    final result = await widget.cubit.save(draft, id: widget.original?.id);
    return result.fold(
      (failure) => EntityEditorFailure(failure.messageKey),
      EntityEditorSuccess.new,
    );
  }

  @override
  Widget build(BuildContext context) => EntityEditor(
    config: EntityEditorConfig(
      titleKey: widget.original == null ? BankKeys.newBank : BankKeys.edit,
      isEditing: widget.original != null,
      requireDirtyToSave: widget.original != null,
      isDirty: () => _snapshot != _initial,
      changes: _changes,
      canSave: widget.cubit.access.manageBanks,
      onRestoreOriginal: widget.original == null ? null : _restore,
      onSave: _save,
      builder: (context, scope) => FormSection(
        children: [
          const InlineBanner(messageKey: BankKeys.bankCodeHint),
          FormFieldRow(
            children: [
              AppTextField(
                controller: _code,
                labelKey: BankKeys.code,
                fieldWidth: AppFieldWidth.small,
                enabled: !scope.busy,
                onChanged: (_) => scope.clearFailure(),
              ),
              AppTextField(
                controller: _name,
                labelKey: BankKeys.name,
                enabled: !scope.busy,
                onChanged: (_) => scope.clearFailure(),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}
