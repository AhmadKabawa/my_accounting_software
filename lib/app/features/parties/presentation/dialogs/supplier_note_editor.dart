import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/entity_editor/entity_editor.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_section.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/parties/domain/party_children.dart';
import 'package:accounting_software/app/features/parties/domain/party_models.dart';
import 'package:accounting_software/app/features/parties/presentation/party_detail_cubit.dart';
import 'package:accounting_software/app/features/parties/presentation/party_detail_state.dart';
import 'package:accounting_software/app/features/parties/presentation/party_keys.dart';
import 'package:accounting_software/app/features/parties/presentation/widgets/party_lookup_field.dart';

PartyKeys noteTypeKey(SupplierNoteType type) => switch (type) {
  SupplierNoteType.missingItem => PartyKeys.missingItem,
  SupplierNoteType.wrongColor => PartyKeys.wrongColor,
  SupplierNoteType.invoiceIssue => PartyKeys.invoiceIssue,
};

class SupplierNoteEditor extends StatefulWidget {
  const SupplierNoteEditor({
    super.key, required this.cubit, this.row, required this.supplierId,
  });
  final PartyDetailCubit cubit;
  final SupplierNote? row;
  final int supplierId;
  @override
  State<SupplierNoteEditor> createState() => _SupplierNoteEditorState();
}

class _SupplierNoteEditorState extends State<SupplierNoteEditor> {
  late final TextEditingController _note;
  late SupplierNoteType _type;
  PartyReference? _invoice;
  late final Object _initial;
  Object get _snapshot => (_note.text.trim(), _type, _invoice?.id);

  @override
  void initState() {
    super.initState();
    _note = TextEditingController(text: widget.row?.draft.note);
    _type = widget.row?.draft.type ?? SupplierNoteType.missingItem;
    final invoiceId = widget.row?.draft.invoiceId;
    _invoice = widget.row?.invoice ??
        (invoiceId == null ? null : PartyReference(id: invoiceId, label: ''));
    _initial = _snapshot;
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<EntityEditorOutcome> _save() async {
    final draft = SupplierNoteDraft(
      type: _type, note: _note.text, invoiceId: _invoice?.id,
    );
    if (!draft.isValid) return const EntityEditorFailure(PartyKeys.invalid);
    final saved = await widget.cubit.saveNote(draft, id: widget.row?.id);
    return saved != null ? EntityEditorSuccess(saved) : EntityEditorFailure(
      widget.cubit.state.writeFailure?.messageKey ?? CommonKeys.unknownError);
  }

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<PartyDetailCubit, PartyDetailState>(
    bloc: widget.cubit,
    builder: (context, state) => EntityEditor(config: EntityEditorConfig(
      titleKey: widget.row == null ? PartyKeys.addNote : PartyKeys.edit,
      isDirty: () => _snapshot != _initial, changes: _note,
      saving: state.busy, isEditing: widget.row != null,
      canSave: widget.cubit.access.notesWrite &&
          (_invoice == null || widget.cubit.access.invoicesRead),
      onSave: _save,
      builder: (context, scope) => FormSection(
        children: [
          Wrap(
            spacing: context.ui.spacing.xs, runSpacing: context.ui.spacing.xs,
            children: [
              for (final type in SupplierNoteType.values)
                AppButton(
                  noteTypeKey(type),
                  variant: _type == type
                      ? AppButtonVariant.primary : AppButtonVariant.outlined,
                  onPressed: scope.busy ? null : () => setState(() {
                    _type = type;
                    scope.changed();
                  }),
                ),
            ],
          ),
          AppTextField(
            controller: _note, labelKey: PartyKeys.note, maxLines: 4,
            enabled: !scope.busy,
            onChanged: (_) => scope.clearFailure(),
          ),
          if (_invoice != null && !widget.cubit.access.invoicesRead)
            const AppText(PartyKeys.hiddenInvoice),
          if (widget.cubit.access.invoicesRead)
            PartyLookupField(
              label: PartyKeys.invoice, kind: PartyReferenceKind.invoice,
              supplierId: widget.supplierId, selected: _invoice,
              enabled: !scope.busy,
              onChanged: (value) => setState(() {
                _invoice = value;
                scope.changed();
              }),
            ),
        ],
      ),
    )),
  );
}
