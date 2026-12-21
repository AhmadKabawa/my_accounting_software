import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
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
  bool _dirty = false;
  bool _invalid = false;

  @override
  void initState() {
    super.initState();
    _note = TextEditingController(text: widget.row?.draft.note);
    _type = widget.row?.draft.type ?? SupplierNoteType.missingItem;
    final invoiceId = widget.row?.draft.invoiceId;
    _invoice = widget.row?.invoice ??
        (invoiceId == null ? null : PartyReference(id: invoiceId, label: ''));
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final draft = SupplierNoteDraft(
      type: _type, note: _note.text, invoiceId: _invoice?.id,
    );
    if (!draft.isValid) {
      setState(() => _invalid = true);
      return;
    }
    final saved = await widget.cubit.saveNote(draft, id: widget.row?.id);
    if (saved != null && mounted) Navigator.of(context).pop(saved);
  }

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<PartyDetailCubit, PartyDetailState>(
    bloc: widget.cubit,
    builder: (context, state) => AppFormDialog(
      titleKey: widget.row == null ? PartyKeys.addNote : PartyKeys.edit,
      dirty: _dirty, busy: state.busy, isEditing: widget.row != null,
      saveEnabled: widget.cubit.access.notesWrite && !state.busy &&
          (_invoice == null || widget.cubit.access.invoicesRead),
      errorKey: state.writeFailure?.messageKey,
      onSave: _save,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_invalid)
            const InlineBanner(messageKey: PartyKeys.invalid,
                variant: InlineBannerVariant.error),
          Wrap(
            spacing: context.ui.spacing.xs, runSpacing: context.ui.spacing.xs,
            children: [
              for (final type in SupplierNoteType.values)
                AppButton(
                  noteTypeKey(type),
                  variant: _type == type
                      ? AppButtonVariant.primary : AppButtonVariant.outlined,
                  onPressed: state.busy ? null : () => setState(() {
                    _type = type;
                    _dirty = true;
                  }),
                ),
            ],
          ),
          AppTextField(
            controller: _note, labelKey: PartyKeys.note, maxLines: 4,
            enabled: !state.busy,
            onChanged: (_) => setState(() {
              _dirty = true;
              _invalid = false;
            }),
          ),
          if (_invoice != null && !widget.cubit.access.invoicesRead)
            const AppText(PartyKeys.hiddenInvoice),
          if (widget.cubit.access.invoicesRead)
            PartyLookupField(
              label: PartyKeys.invoice, kind: PartyReferenceKind.invoice,
              supplierId: widget.supplierId, selected: _invoice,
              enabled: !state.busy,
              onChanged: (value) => setState(() {
                _invoice = value;
                _dirty = true;
              }),
            ),
        ],
      ),
    ),
  );
}
