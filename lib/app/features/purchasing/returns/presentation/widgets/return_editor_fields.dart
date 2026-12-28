import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_collapsible/app_collapsible.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_text/app_date_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_page_templates.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_searchable_dropdown/searchable_dropdown.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/value_or_dash.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';

import '../../domain/purchase_return.dart';
import '../localization/return_keys.dart';
import '../return_editor_cubit.dart';
import 'return_invoice_picker.dart';
import 'return_values.dart';

class ReturnEditorFields extends StatelessWidget {
  const ReturnEditorFields(this.editor, {required this.split, super.key});
  final ReturnEditorCubit editor;
  final bool split;

  @override
  Widget build(BuildContext context) {
    final original = editor.invoice;
    final editable = !editor.busy && !editor.locked;
    final form = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: context.ui.spacing.md,
      children: [
        if (editor.record == null)
          ReturnInvoicePicker(editor, enabled: editable),
        if (original != null) ...[
          AppPageSection(
            children: [
              CoreEntityPickerField<int>(
                label: ReturnKeys.warehouse.tr(context: context),
                selected: [if (editor.draft.warehouse case final id?) id],
                enabled: editable,
                isRequired: true,
                options: [
                  for (final w in editor.access().warehouses(
                    original.option.branch,
                  ))
                    AppEntityOption(value: w.id, label: w.name, code: w.code),
                ],
                onChanged: (v) => editor.selectWarehouse(v.firstOrNull),
                unknownItemLabel: ReturnKeys.unavailable.tr(context: context),
              ),
              SearchableDropdown<ReturnSettlement>(
                labelKey: ReturnKeys.settlement,
                value: editor.draft.settlement,
                options: ReturnSettlement.values,
                optionLabel: (value) =>
                    settlementLabel(value).tr(context: context),
                onChanged: (value) {
                  if (editable && value != null)
                    editor.update(editor.draft.change(settlement: value));
                },
                enabled: editable,
              ),
              AppText(
                editor.draft.settlement == ReturnSettlement.cashRefund
                    ? ReturnKeys.refundImpact
                    : ReturnKeys.creditImpact,
              ),
              _ReturnInput(
                label: ReturnKeys.reason,
                value: editor.draft.reason,
                enabled: editable,
                requiredField: true,
                changed: (v) => editor.update(editor.draft.change(reason: v)),
              ),
              _ReturnInput(
                label: ReturnKeys.notes,
                value: editor.draft.notes,
                enabled: editable,
                changed: (v) => editor.update(editor.draft.change(notes: v)),
              ),
            ],
          ).build(),
          _ReturnLines(editor, original, editable: editable),
        ],
      ],
    );
    if (original == null) return form;
    final reference = _InvoiceReference(original, collapsible: !split);
    if (split) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: context.ui.spacing.md,
        children: [
          SizedBox(
            width: AppComponentSize.detailsPanelWidth.of(context),
            child: reference,
          ),
          Expanded(child: form),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: context.ui.spacing.md,
      children: [reference, form],
    );
  }
}

class _InvoiceReference extends StatelessWidget {
  const _InvoiceReference(this.invoice, {required this.collapsible});
  final ReturnInvoice invoice;
  final bool collapsible;

  @override
  Widget build(BuildContext context) {
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: context.ui.spacing.sm,
      children: [
        ReturnField(
          ReturnKeys.supplier,
          ValueOrDash(value: invoice.option.supplier),
        ),
        ReturnField(
          ReturnKeys.invoiceDate,
          AppDateText(value: invoice.date, dateOnly: true),
        ),
        ReturnField(ReturnKeys.currency, AppText.raw(invoice.currencyCode)),
        const AppText(ReturnKeys.invoiceLines, type: AppTextType.titleSmall),
        if (invoice.lines.isEmpty) const AppText(ReturnKeys.noLines),
        for (final line in invoice.lines) ...[
          ValueOrDash(value: line.variant ?? line.product),
          Wrap(
            spacing: context.ui.spacing.md,
            runSpacing: context.ui.spacing.sm,
            children: [
              ReturnField(
                ReturnKeys.purchased,
                AppText.raw(line.quantity.toString()),
              ),
              ReturnField(
                ReturnKeys.returned,
                AppText.raw(line.returned.toString()),
              ),
              ReturnField(
                ReturnKeys.available,
                AppText.raw(line.available.toString()),
              ),
            ],
          ),
        ],
      ],
    );
    final title = AppText.raw(
      invoice.option.number,
      type: AppTextType.titleMedium,
    );
    return AppCard(
      child: collapsible
          ? AppCollapsible(header: title, child: content)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: context.ui.spacing.md,
              children: [title, content],
            ),
    );
  }
}

class _ReturnLines extends StatelessWidget {
  const _ReturnLines(this.editor, this.invoice, {required this.editable});
  final ReturnEditorCubit editor;
  final ReturnInvoice invoice;
  final bool editable;

  @override
  Widget build(BuildContext context) {
    final groups = <int, List<ReturnInvoiceLine>>{};
    for (final line in invoice.lines) {
      if (editor.variant != null && line.variantId != editor.variant) continue;
      (groups[line.productId] ??= []).add(line);
    }
    return AppPageSection(
      titleKey: ReturnKeys.lines,
      children: [
        if (groups.isEmpty) const AppText(ReturnKeys.noLines),
        AppButton(
          ReturnKeys.allAvailable,
          variant: AppButtonVariant.outlined,
          onPressed: editable && editor.balances != null
              ? editor.fillAvailable
              : null,
        ),
        for (final group in groups.values) ...[
          ValueOrDash(value: group.first.product),
          for (final line in group) ...[
            ValueOrDash(value: line.variant),
            ReturnField(
              ReturnKeys.unitCost,
              returnAmount(
                Money(line.cost, invoice.currencyId),
                invoice.currencyCode,
              ),
            ),
            _ReturnInput(
              key: ValueKey(line.id),
              label: ReturnKeys.quantity,
              value: editor.draft.quantities[line.id] ?? '',
              enabled: editable && line.available > Decimal.zero,
              numeric: true,
              changed: (value) => editor.quantity(line.id, value),
            ),
          ],
        ],
      ],
    ).build();
  }
}

class _ReturnInput extends StatefulWidget {
  const _ReturnInput({
    super.key,
    required this.label,
    required this.value,
    required this.enabled,
    required this.changed,
    this.numeric = false,
    this.requiredField = false,
  });
  final ReturnKeys label;
  final String value;
  final bool enabled, numeric, requiredField;
  final ValueChanged<String> changed;

  @override
  State<_ReturnInput> createState() => _ReturnInputState();
}

class _ReturnInputState extends State<_ReturnInput> {
  late final _controller = TextEditingController(text: widget.value);

  @override
  void didUpdateWidget(covariant _ReturnInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_controller.text != widget.value) _controller.text = widget.value;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AppTextField(
    controller: _controller,
    labelKey: widget.label,
    enabled: widget.enabled,
    isRequired: widget.requiredField,
    onChanged: widget.changed,
    keyboardType: widget.numeric
        ? const TextInputType.numberWithOptions(decimal: true)
        : null,
    textDirection: widget.numeric ? TextDirection.ltr : null,
  );
}
