import 'package:accounting_software/app/features/inventory/transfers/domain/transfer_failures.dart';
import 'package:flutter/material.dart';
import 'package:decimal/decimal.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/entity_editor/entity_editor.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_field_row.dart';
import 'package:accounting_software/app/core/presentation/widgets/sticky_summary_bar/sticky_summary_bar.dart';
import '../../adjustments/domain/count_catalog.dart';
import '../domain/stock_transfer.dart';
import '../domain/transfer_draft.dart';
import 'transfer_keys.dart';
import 'transfer_product_lines.dart';

typedef SubmitTransferOperation =
    Future<EntityEditorOutcome> Function(Shipment?, Receipt?);

Future<bool?> showTransferOperation(
  BuildContext context, {
  required List<TransferLine> lines,
  required CountCatalog catalog,
  required bool receiving,
  required bool damagedAvailable,
  required SubmitTransferOperation submit,
}) => showTransactionDialog<bool>(
  context,
  (_) => _OperationEditor(
    lines: lines,
    catalog: catalog,
    receiving: receiving,
    damagedAvailable: damagedAvailable,
    submit: submit,
  ),
);

class _OperationEditor extends StatefulWidget {
  const _OperationEditor({
    required this.lines,
    required this.catalog,
    required this.receiving,
    required this.damagedAvailable,
    required this.submit,
  });
  final List<TransferLine> lines;
  final CountCatalog catalog;
  final bool receiving, damagedAvailable;
  final SubmitTransferOperation submit;
  @override
  State<_OperationEditor> createState() => _OperationEditorState();
}

class _OperationEditorState extends State<_OperationEditor> {
  late final Shipment _shipment = Shipment(widget.lines);
  late final Receipt _receipt = Receipt(widget.lines);
  late final Map<int, List<TextEditingController>> _controllers = {
    for (final l in widget.lines)
      l.id: [
        TextEditingController(
          text: (widget.receiving ? l.shipped : l.requested).toString(),
        ),
        if (widget.receiving) ...[
          TextEditingController(text: Decimal.zero.toString()),
          TextEditingController(text: Decimal.zero.toString()),
        ],
      ],
  };
  final _invalid = <int>{};
  bool _dirty = false, _uncertain = false;

  bool get _valid =>
      !_uncertain &&
      _invalid.isEmpty &&
      (widget.receiving
          ? _receipt.valid(widget.lines) &&
                (!_receipt.hasDamage || widget.damagedAvailable)
          : _shipment.valid(widget.lines));

  void _changed(int id) {
    final values = _controllers[id]!
        .map((c) => Decimal.tryParse(c.text))
        .toList();
    setState(() {
      _dirty = true;
      if (values.any((q) => q == null || !validQuantity(q))) {
        _invalid.add(id);
        return;
      }
      _invalid.remove(id);
      if (widget.receiving) {
        _receipt.quantities[id] = ReceiptQuantity(
          values[0]!,
          values[1]!,
          values[2]!,
        );
      } else {
        _shipment.quantities[id] = values[0]!;
      }
    });
  }

  @override
  void dispose() {
    for (final row in _controllers.values) {
      for (final controller in row) {
        controller.dispose();
      }
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final receiving = widget.receiving;
    final action = receiving ? TransferKeys.receive : TransferKeys.ship;
    return EntityEditor(
      config: EntityEditorConfig(
        titleKey: action,
        saveLabelKey: action,
        canSave: _valid,
        isDirty: () => _dirty,
        footerSummary: StickySummaryBar(
          hasMismatch: !_valid,
          mismatchLabel: _uncertain
              ? TransferFailureKeys.unknownOutcome
              : receiving && _receipt.hasDamage && !widget.damagedAvailable
              ? TransferFailureKeys.noDamaged
              : TransferFailureKeys.invalidQuantity,
          items: [
            StickySummaryItem(
              label: receiving ? TransferKeys.shipped : TransferKeys.requested,
              value: AppText.raw(
                widget.lines
                    .fold(
                      Decimal.zero,
                      (sum, line) =>
                          sum + (receiving ? line.shipped : line.requested),
                    )
                    .toString(),
              ),
            ),
            StickySummaryItem(
              label: receiving ? TransferKeys.pieces : TransferKeys.shipped,
              value: AppText.raw(
                (receiving ? _receipt.total : _shipment.total).toString(),
              ),
            ),
          ],
        ),
        builder: (context, scope) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: context.ui.spacing.sm,
          children: [
            if (!receiving) const AppText(TransferKeys.confirmShip),
            TransferProductLines<TransferLine>(
              lines: widget.lines,
              catalog: widget.catalog,
              recordId: (line) => line.id,
              variantId: (line) => line.variantId,
              quantity: (line) => receiving ? line.shipped : line.requested,
              quantityLabel: receiving
                  ? TransferKeys.shipped
                  : TransferKeys.requested,
              buildLine: (context, line) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: context.ui.spacing.sm,
                children: [
                  if (widget.catalog.variants[line.variantId]
                      case final variant?)
                    AppText.raw(variant.label)
                  else
                    const AppText(TransferKeys.unavailable),
                  AppText.raw(
                    (receiving ? line.shipped : line.requested).toString(),
                  ),
                  FormFieldRow(
                    children: [
                      for (
                        var index = 0;
                        index < _controllers[line.id]!.length;
                        index++
                      )
                        AppTextField(
                          controller: _controllers[line.id]![index],
                          labelKey: receiving
                              ? [
                                  TransferKeys.receivedQuantity,
                                  TransferKeys.damaged,
                                  TransferKeys.missing,
                                ][index]
                              : TransferKeys.shipped,
                          enabled: !_uncertain && (!scope.busy || !_valid),
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          onChanged: (_) => _changed(line.id),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        onSave: () async {
          if (!_valid)
            return const EntityEditorFailure(
              TransferFailureKeys.invalidQuantity,
            );
          final result = await widget.submit(
            receiving ? null : _shipment,
            receiving ? _receipt : null,
          );
          if (result case EntityEditorFailure(
            messageKey: TransferFailureKeys.unknownOutcome,
          )) {
            if (mounted) setState(() => _uncertain = true);
          }
          return result;
        },
      ),
    );
  }
}
