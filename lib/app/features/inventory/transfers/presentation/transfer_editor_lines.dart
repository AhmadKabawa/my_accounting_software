import 'package:accounting_software/app/features/inventory/transfers/domain/transfer_failures.dart';
import 'package:flutter/material.dart';
import 'package:decimal/decimal.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'transfer_editor_cubit.dart';
import 'transfer_keys.dart';

class TransferEditorLines extends StatelessWidget {
  const TransferEditorLines({super.key, required this.editor, required this.enabled});
  final TransferEditorCubit editor;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final groups = <int?, List<int>>{};
    for (final id in editor.draft.quantities.keys) {
      (groups[editor.catalog.variants[id]?.product] ??= []).add(id);
    }
    return Column(
      spacing: context.ui.spacing.sm,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (groups.isEmpty) const AppText(TransferFailureKeys.noItems),
        for (final group in groups.entries)
          AppCard(child: Column(
            spacing: context.ui.spacing.sm,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (editor.catalog.products[group.key] case final name?) AppText.raw(name),
              for (final id in group.value)
                _LineField(key: ValueKey(id), editor: editor, id: id, enabled: enabled),
            ],
          )),
      ],
    );
  }
}

class _LineField extends StatefulWidget {
  const _LineField({super.key, required this.editor, required this.id, required this.enabled});
  final TransferEditorCubit editor;
  final int id;
  final bool enabled;
  @override
  State<_LineField> createState() => _LineFieldState();
}

class _LineFieldState extends State<_LineField> {
  late final _quantity = TextEditingController(text: widget.editor.draft.quantities[widget.id].toString());
  @override
  void didUpdateWidget(covariant _LineField oldWidget) {
    super.didUpdateWidget(oldWidget);
    final editor = widget.editor;
    final value = editor.draft.quantities[widget.id].toString();
    if (!editor.invalid.contains(widget.id) && Decimal.tryParse(_quantity.text) != editor.draft.quantities[widget.id]) {
      // Preserve input formatting if its numerical value is unchanged.
      {
        _quantity.value = TextEditingValue(text: value, selection: TextSelection.collapsed(offset: value.length));
      }
    }
  }
  @override
  void dispose() {
    _quantity.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final editor = widget.editor;
    final available = editor.balances[widget.id];
    final exceeds = available != null && editor.draft.quantities[widget.id]! > available;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: context.ui.spacing.xs,
      children: [
        if (editor.catalog.variants[widget.id] case final variant?)
          AppText.raw(variant.label)
        else const AppText(TransferKeys.unavailable),
        const AppText(TransferKeys.available),
        if (available == null)
          const AppText(TransferKeys.unavailable)
        else AppText.raw(available.toString(), color: exceeds ? Theme.of(context).colorScheme.error : null),
        if (exceeds) AppText(TransferFailureKeys.insufficient, color: Theme.of(context).colorScheme.error),
        AppTextField(
          controller: _quantity, labelKey: TransferKeys.requested,
          enabled: widget.enabled, keyboardType: const TextInputType.numberWithOptions(decimal: true),
          onChanged: (value) => editor.quantity(widget.id, value),
        ),
        AppButton(TransferKeys.removeLine, variant: AppButtonVariant.text, onPressed: widget.enabled ? () => editor.remove(widget.id) : null),
      ],
    );
  }
}
