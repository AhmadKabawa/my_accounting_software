import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_icon_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_input.dart';
import '../domain/count_catalog.dart';
import '../domain/stock_adjustment.dart';
import 'count_editor_cubit.dart';
import 'count_keys.dart';

class CountLineCard extends StatefulWidget {
  const CountLineCard({
    super.key,
    required this.line,
    required this.variant,
    this.editor,
    required this.onCommitted,
    required this.registerCount,
    required this.nextCount,
  });
  final CountLine line;
  final CountVariant? variant;
  final CountEditorCubit? editor;
  final VoidCallback onCommitted;
  final void Function(int, FocusNode?) registerCount;
  final ValueChanged<int> nextCount;
  @override
  State<CountLineCard> createState() => _CountLineCardState();
}

class _CountLineCardState extends State<CountLineCard> {
  late final _count = TextEditingController(
    text: widget.line.counted?.toString() ?? '',
  );
  late final _notes = TextEditingController(text: widget.line.notes);
  late final _cost = TextEditingController(
    text: widget.line.overrideCost?.toString() ?? '',
  );
  final _focus = FocusNode();
  @override
  void initState() {
    super.initState();
    _focus.addListener(_focusChanged);
    if (widget.editor != null)
      widget.registerCount(widget.line.variantId, _focus);
  }

  void _focusChanged() {
    if (!_focus.hasFocus) widget.onCommitted();
  }

  @override
  void didUpdateWidget(covariant CountLineCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_focus.hasFocus &&
        _count.text != (widget.line.counted?.toString() ?? ''))
      _count.text = widget.line.counted?.toString() ?? '';
  }

  @override
  void dispose() {
    _focus.removeListener(_focusChanged);
    if (widget.editor != null)
      widget.registerCount(widget.line.variantId, null);
    _focus.dispose();
    _count.dispose();
    _notes.dispose();
    _cost.dispose();
    super.dispose();
  }

  void _quantity(String text) {
    final value = Decimal.tryParse(text);
    widget.line.invalidCount =
        text.trim().isNotEmpty &&
        (value == null || value < Decimal.zero || value.scale > 4);
    widget.line.counted = !widget.line.invalidCount ? value : null;
    widget.editor?.changed();
  }

  @override
  Widget build(BuildContext context) {
    final l = widget.line;
    final editor = widget.editor;
    final editable = editor != null && !editor.busy;
    final type = l.difference == null
        ? CountKeys.uncounted
        : l.difference! > Decimal.zero
        ? CountKeys.gain
        : l.difference! < Decimal.zero
        ? CountKeys.shortage
        : CountKeys.matching;
    return AppCard(
      selected: editor?.highlighted == l.variantId,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: context.ui.spacing.sm,
        children: [
          AppText.raw(widget.variant?.label ?? l.variantId.toString()),
          Wrap(
            spacing: context.ui.spacing.md,
            children: [
              AppText.raw(
                '${CountKeys.expected.tr(context: context)}: ${l.expected}',
              ),
              if (l.previousExpected != null)
                AppText.raw('${l.previousExpected} → ${l.expected}'),
              if (editor == null)
                AppText.raw(
                  '${CountKeys.counted.tr(context: context)}: ${l.counted ?? CommonKeys.noValue.tr(context: context)}',
                ),
              AppBadge(
                label: type,
                tone: type == CountKeys.gain
                    ? AppBadgeTone.success
                    : type == CountKeys.shortage
                    ? AppBadgeTone.error
                    : AppBadgeTone.neutral,
              ),
              AppText.raw(
                l.difference == null
                    ? CommonKeys.noValue.tr(context: context)
                    : l.difference! > Decimal.zero
                    ? '+${l.difference}'
                    : '${l.difference}',
              ),
            ],
          ),
          if (editor != null) ...[
            if (l.invalidCount) const AppText(CountKeys.invalidQuantity),
            Row(
              children: [
                Expanded(
                  child: AppTextField(
                    controller: _count,
                    labelKey: CountKeys.counted,
                    focusNode: _focus,
                    enabled: editable,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    validator: (_) => l.invalidCount
                        ? CountKeys.invalidQuantity.tr(context: context)
                        : null,
                    onChanged: _quantity,
                    onSubmitted: () {
                      widget.nextCount(l.variantId);
                      widget.onCommitted();
                    },
                  ),
                ),
                AppIconButton(
                  AppIcons.remove,
                  tooltipKey: CountKeys.shortage,
                  onPressed: editable
                      ? () {
                          final value =
                              (l.counted ?? Decimal.zero) - Decimal.one;
                          _count.text =
                              (value < Decimal.zero ? Decimal.zero : value)
                                  .toString();
                          _quantity(_count.text);
                        }
                      : null,
                ),
                AppIconButton(
                  AppIcons.add,
                  tooltipKey: CountKeys.gain,
                  onPressed: editable
                      ? () {
                          _count.text =
                              ((l.counted ?? Decimal.zero) + Decimal.one)
                                  .toString();
                          _quantity(_count.text);
                        }
                      : null,
                ),
                AppIconButton(
                  AppIcons.delete,
                  tooltipKey: CountKeys.delete,
                  onPressed: editable
                      ? () {
                          editor.draft.lines.remove(l.variantId);
                          editor.changed();
                        }
                      : null,
                ),
              ],
            ),
            AppTextField(
              controller: _notes,
              labelKey: CountKeys.notes,
              enabled: editable,
              onChanged: (v) {
                l.notes = v;
                editor.changed();
              },
            ),
            if (l.missingCost) ...[
              if (editor.scope.canCosts && editor.baseCurrency != null) ...[
                AppText.raw(editor.baseCurrency!),
                AppMoneyInput.amount(
                  controller: _cost,
                  amountLabel: CountKeys.unitCost,
                  enabled: editable,
                  onAmountChanged: (v) {
                    final cost = Decimal.tryParse(v);
                    l.overrideCost =
                        cost != null && cost >= Decimal.zero && cost.scale <= 4
                        ? cost
                        : null;
                    editor.changed();
                  },
                ),
              ] else
                const AppText(CountKeys.needCostPermission),
            ],
          ] else if (l.notes.isNotEmpty)
            AppText.raw(l.notes),
        ],
      ),
    );
  }
}
