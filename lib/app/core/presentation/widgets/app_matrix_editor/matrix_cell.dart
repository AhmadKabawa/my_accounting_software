import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/localization/keys/matrix_keys.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button_style.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_icon_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icons.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_matrix_editor/app_matrix_editor_style.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_matrix_editor/matrix_controller.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_matrix_editor/matrix_models.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';

/// One editable cell of one layer. It owns a text controller and commits to
/// the [MatrixController] when it loses focus or on submit, so typing is one
/// undo step. Outside changes (bulk apply, undo) are pushed back into the text
/// while the cell is not focused.
class MatrixCell extends StatefulWidget {
  const MatrixCell({
    super.key,
    required this.controller,
    required this.layer,
    required this.cellKey,
    this.allowEnableDisabled = true,
    this.readOnly = false,
  });

  final MatrixController controller;
  final MatrixLayer layer;
  final MatrixCellKey cellKey;
  final bool allowEnableDisabled;
  final bool readOnly;

  @override
  State<MatrixCell> createState() => _MatrixCellState();
}

class _MatrixCellState extends State<MatrixCell> {
  late final TextEditingController _text;
  late final FocusNode _focus;

  MatrixCellValue get _value =>
      widget.controller.valueOf(widget.layer.id, widget.cellKey);

  @override
  void initState() {
    super.initState();
    _text = TextEditingController(text: _value.text);
    _focus = FocusNode()..addListener(_onFocusChange);
    widget.controller.addListener(_onController);
  }

  @override
  void didUpdateWidget(covariant MatrixCell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onController);
      widget.controller.addListener(_onController);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onController);
    _focus
      ..removeListener(_onFocusChange)
      ..dispose();
    _text.dispose();
    super.dispose();
  }

  void _onController() {
    if (!mounted) return;
    _syncText();
    setState(() {});
  }

  void _syncText() {
    if (_focus.hasFocus) return;
    final text = _value.text;
    if (_text.text != text) _text.text = text;
  }

  void _onFocusChange() {
    if (!_focus.hasFocus) _commit();
  }

  void _commit() {
    widget.controller.setCell(widget.layer.id, widget.cellKey, _text.text);
    _syncText();
  }

  TextInputType get _keyboard => switch (widget.layer.kind) {
    MatrixValueKind.money => const TextInputType.numberWithOptions(
      decimal: true,
    ),
    MatrixValueKind.integer || MatrixValueKind.digits => TextInputType.number,
    MatrixValueKind.text => TextInputType.text,
  };

  List<TextInputFormatter>? get _formatters => switch (widget.layer.kind) {
    MatrixValueKind.money => [
      FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
    ],
    MatrixValueKind.integer ||
    MatrixValueKind.digits => [FilteringTextInputFormatter.digitsOnly],
    MatrixValueKind.text => null,
  };

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final key = widget.cellKey;
    final style = MatrixStyle(context);

    if (controller.stateOf(key) == MatrixCellState.disabled) {
      return SizedBox(
        width: style.cellWidth,
        height: style.rowHeight,
        child: Padding(
          padding: EdgeInsets.all(context.ui.spacing.xs),
          child: DecoratedBox(
            decoration: style.disabledFrame,
            child: Center(
              child:
                  widget.allowEnableDisabled &&
                      !widget.readOnly &&
                      !widget.layer.readOnly
                  ? AppIconButton(
                      AppIcons.add,
                      tooltipKey: MatrixKeys.enableCell,
                      size: AppButtonSize.small,
                      onPressed: controller.selectionMode
                          ? null
                          : () =>
                                controller.setDisabled([key], disabled: false),
                    )
                  : const SizedBox.shrink(),
            ),
          ),
        ),
      );
    }

    final error = controller.errorFor(widget.layer.id, key);
    final selected = controller.isSelected(key);
    final locked = controller.stateOf(key) == MatrixCellState.locked;
    final readOnly =
        widget.readOnly ||
        widget.layer.readOnly ||
        (locked && widget.layer.readOnlyLocked);
    final cursor =
        controller.scanLayerId == widget.layer.id &&
        controller.scanCursor == key;
    final sourceLabel = switch (_value.source) {
      MatrixSource.manual => widget.layer.manualSourceLabelKey,
      MatrixSource.auto => widget.layer.autoSourceLabelKey,
      MatrixSource.bulk => widget.layer.manualSourceLabelKey,
    };
    final sourceIcon = switch (_value.source) {
      MatrixSource.manual => AppIcons.tags,
      MatrixSource.auto => AppIcons.scan,
      MatrixSource.bulk => AppIcons.tags,
    };
    final showSource =
        sourceLabel != null && (_value.text.isNotEmpty || _value.isPendingAuto);

    Widget field = AppTextField(
      controller: _text,
      labelKey: widget.layer.labelKey,
      hideLabel: true,
      hintKey: _value.isPendingAuto ? MatrixKeys.autoPending : null,
      focusNode: _focus,
      keyboardType: _keyboard,
      inputFormatters: _formatters,
      textDirection: TextDirection.ltr,
      enabled: !readOnly,
      onSubmitted: _commit,
    );
    if (controller.selectionMode || readOnly)
      field = IgnorePointer(child: field);

    Widget cell = SizedBox(
      width: style.cellWidth,
      height: style.rowHeight,
      child: Padding(
        padding: EdgeInsets.all(context.ui.spacing.xs),
        child: DecoratedBox(
          decoration: style.frame(
            selected: selected,
            cursor: cursor,
            error: error != null,
          ),
          child: Center(
            child: Row(
              children: [
                Expanded(child: field),
                if (showSource)
                  Tooltip(
                    message: sourceLabel.tr(context: context),
                    child: Padding(
                      padding: EdgeInsetsDirectional.only(
                        start: context.ui.spacing.xs,
                      ),
                      child: AppIcon(sourceIcon),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );

    if (controller.selectionMode) {
      cell = GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => controller.toggleSelected(key),
        child: cell,
      );
    }
    final hint = error != null
        ? error.tr(context: context)
        : (controller.stateOf(key) == MatrixCellState.locked
              ? MatrixKeys.lockedCell.tr(context: context)
              : null);
    return hint == null ? cell : Tooltip(message: hint, child: cell);
  }
}
