import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_icon_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_loading/app_loading_indicator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import '../domain/pos_final_models.dart';
import '../domain/pos_keys.dart';
import '../domain/pos_models.dart';
import 'pos_catalog_variant_dialog.dart';
import 'pos_controller.dart';
import 'pos_inline_discount.dart';

enum PosLineEdit { quantity, discount, variant }

class PosLineEditor extends StatefulWidget {
  const PosLineEditor({
    super.key,
    required this.controller,
    required this.index,
    required this.line,
    required this.mode,
    required this.onClose,
  });
  final PosController controller;
  final int index;
  final PosLine line;
  final PosLineEdit mode;
  final VoidCallback onClose;

  @override
  State<PosLineEditor> createState() => _PosLineEditorState();
}

class _PosLineEditorState extends State<PosLineEditor> {
  PosController get c => widget.controller;
  late final TextEditingController _qty =
      TextEditingController(text: widget.line.quantity.toString());
  List<PosProductVariant>? _options;
  AppKey? _error;
  bool _saving = false;

  bool get _valid {
    final rows = c.basket?.lines;
    return mounted && !c.isClosed && c.editable && rows != null &&
        widget.index < rows.length && identical(rows[widget.index], widget.line);
  }

  @override
  void initState() {
    super.initState();
    if (widget.mode == PosLineEdit.variant) _load();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Scrollable.ensureVisible(context);
    });
  }

  @override
  void dispose() {
    _qty.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final rows = await loadPosOptions(c, widget.line.variant.productId!);
      if (mounted && _valid) setState(() => _options = rows);
    } catch (e) {
      if (_valid) {
        c.report(e);
        if (mounted) setState(() => _error = c.notice);
      }
    }
  }

  Future<void> _change(int id) async {
    if (_saving || !_valid) return;
    setState(() => _saving = true);
    try {
      final next = await choosePosCatalogVariant(
        context,
        c,
        productId: widget.line.variant.productId!,
        title: widget.line.variant.title ?? PosKeys.unknownProduct.tr(context: context),
        preferredVariantId: id,
        current: widget.line.variant,
      );
      if (_valid && next != null) await c.replaceVariant(widget.index, next);
      if (mounted && !_valid) widget.onClose();
    } catch (e) {
      if (mounted) c.report(e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _apply() async {
    if (_saving || !_valid) return;
    final qty = Decimal.tryParse(posNumber(_qty.text.trim()));
    if (qty == null || qty <= Decimal.zero ||
        widget.line.change(quantity: qty).total.isNegative) {
      setState(() => _error = PosKeys.invalidQuantity);
      return;
    }
    if (qty > widget.line.variant.available) {
      setState(() => _error = PosKeys.lowStock);
      return;
    }
    setState(() => _saving = true);
    try {
      await c.quantity(widget.index, qty);
      if (mounted) widget.onClose();
    } catch (e) {
      if (mounted) c.report(e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        children: [
          Expanded(
            child: AppText(
              switch (widget.mode) {
                PosLineEdit.quantity => PosKeys.quantity,
                PosLineEdit.discount => PosKeys.lineDiscount,
                PosLineEdit.variant => PosKeys.selectVariant,
              },
              type: AppTextType.titleSmall,
            ),
          ),
          AppIconButton(
            AppIcons.close,
            tooltipKey: PosKeys.cancel,
            size: AppButtonSize.small,
            density: AppDensity.compact,
            onPressed: widget.onClose,
          ),
        ],
      ),
      if (widget.mode == PosLineEdit.quantity)
        Row(
          children: [
            Expanded(
              child: AppTextField(
                controller: _qty,
                labelKey: PosKeys.quantity,
                enabled: !_saving && c.editable,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                textDirection: TextDirection.ltr,
                onSubmitted: _apply,
              ),
            ),
            AppIconButton(
              AppIcons.check,
              tooltipKey: PosKeys.confirm,
              onPressed: !_saving && c.editable ? _apply : null,
            ),
          ],
        )
      else if (widget.mode == PosLineEdit.discount)
        PosInlineDiscount(
          controller: c,
          index: widget.index,
          onApplied: widget.onClose,
        )
      else if (_options != null)
        AbsorbPointer(
          absorbing: _saving,
          child: PosVariantPicker(
            title: widget.line.variant.title ?? '',
            rows: _options!,
            controller: c,
            current: widget.line.variant,
            onPick: _change,
          ),
        )
      else if (_error == null)
        const Center(child: AppLoadingIndicator()),
      if (_error case final key?)
        AppText(key, color: Theme.of(context).colorScheme.error),
      context.ui.spacing.gap(AppSpacing.xs),
    ],
  );
}
