import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:accounting_software/app/core/localization/keys/matrix_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_icon_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_chip_select/app_chip_select.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_matrix_editor/app_matrix_editor_style.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_matrix_editor/matrix_apply_panel.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_matrix_editor/matrix_axis_header.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_matrix_editor/matrix_cell.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_matrix_editor/matrix_controller.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_matrix_editor/matrix_models.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';

export 'package:accounting_software/app/core/presentation/widgets/app_matrix_editor/app_matrix_editor_style.dart';
export 'package:accounting_software/app/core/presentation/widgets/app_matrix_editor/matrix_controller.dart';
export 'package:accounting_software/app/core/presentation/widgets/app_matrix_editor/matrix_models.dart';

typedef MatrixCellBuilder =
    Widget Function(
      BuildContext context,
      MatrixController controller,
      MatrixLayer layer,
      MatrixCellKey cellKey,
    );

enum AppMatrixLayout {
  /// Grid on tablet/desktop, one card per row on phones.
  auto,
  grid,
  cards,
}

/// A rows x columns grid holding several layers of values (price, quantity,
/// barcode...), edited one layer at a time, with bulk apply at table / row /
/// column / selection / cell level. Knows nothing about colors or sizes:
/// describe them with [MatrixAxisItem] and [MatrixLayer].
///
/// All state lives in the [MatrixController] (owned by the caller): read the
/// result from it, and listen to it for changes.
class AppMatrixEditor extends StatefulWidget {
  const AppMatrixEditor({
    super.key,
    required this.controller,
    this.layout = AppMatrixLayout.auto,
    this.allowEnableDisabledCells = true,
    this.readOnly = false,
    this.showToolbar = true,
    this.showAxisMenus = true,
    this.cellBuilder,
    this.rowHeaderBuilder,
    this.columnHeaderBuilder,
  });

  final MatrixController controller;
  final AppMatrixLayout layout;
  final bool allowEnableDisabledCells;
  final bool readOnly;
  final bool showToolbar;
  final bool showAxisMenus;
  final MatrixCellBuilder? cellBuilder;

  /// Custom header content (for example a color swatch); the default is the
  /// item's label.
  final Widget Function(BuildContext context, MatrixAxisItem item)?
  rowHeaderBuilder;
  final Widget Function(BuildContext context, MatrixAxisItem item)?
  columnHeaderBuilder;

  @override
  State<AppMatrixEditor> createState() => _AppMatrixEditorState();
}

class _AppMatrixEditorState extends State<AppMatrixEditor> {
  late String _layerId;
  bool _applyOpen = false;
  MatrixScope? _applyScope;
  String? _notice;
  final TextEditingController _scanText = TextEditingController();
  final FocusNode _scanFocus = FocusNode();

  MatrixController get _controller => widget.controller;

  @override
  void initState() {
    super.initState();
    _layerId = _controller.layers.first.id;
  }

  @override
  void dispose() {
    _scanText.dispose();
    _scanFocus.dispose();
    super.dispose();
  }

  void _openApply(MatrixScope? scope) {
    setState(() {
      _applyOpen = true;
      _applyScope = scope;
    });
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (!mounted) return;
    final text = data?.text ?? '';
    final keys = _controller.activeKeys;
    if (text.trim().isEmpty || keys.isEmpty) {
      setState(
        () => _notice = MatrixKeys.resultPasteEmpty.tr(context: context),
      );
      return;
    }
    final start = keys.firstWhere(
      _controller.isSelected,
      orElse: () => keys.first,
    );
    final result = _controller.pasteGrid(_layerId, start, text);
    setState(
      () => _notice =
          '${MatrixKeys.resultPasted.tr(context: context)} ${result.changed}',
    );
  }

  void _onScan() {
    final status = _controller.submitScan(_scanText.text);
    _scanText.clear();
    setState(() {
      _notice = switch (status) {
        MatrixScanStatus.invalid => MatrixKeys.resultInvalid.tr(
          context: context,
        ),
        MatrixScanStatus.duplicate => MatrixKeys.errorDuplicate.tr(
          context: context,
        ),
        MatrixScanStatus.finished => MatrixKeys.scanDone.tr(context: context),
        _ => null,
      };
    });
    _scanFocus.requestFocus();
  }

  bool _useCards(BuildContext context) => switch (widget.layout) {
    AppMatrixLayout.cards => true,
    AppMatrixLayout.grid => false,
    AppMatrixLayout.auto => context.ui.screen.isMobile,
  };

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final layer = _controller.layerOf(_layerId);
        final isReadOnly = widget.readOnly || layer.readOnly;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (widget.showToolbar &&
                (!isReadOnly || _controller.layers.length > 1)) ...[
              _toolbar(context, layer, isReadOnly: isReadOnly),
              SizedBox(height: context.ui.spacing.sm),
            ],
            if (_applyOpen && !isReadOnly) ...[
              MatrixApplyPanel(
                key: ValueKey(
                  '${layer.id}|${_applyScope?.kind}|${_applyScope?.id}',
                ),
                controller: _controller,
                layer: layer,
                initialScope: _applyScope,
                onClose: () => setState(() => _applyOpen = false),
              ),
              SizedBox(height: context.ui.spacing.sm),
            ],
            if (_controller.isScanning && !isReadOnly) ...[
              AppTextField(
                controller: _scanText,
                focusNode: _scanFocus,
                labelKey: MatrixKeys.scanLabel,
                prefixIcon: AppIcons.scan,
                autofocus: true,
                textDirection: TextDirection.ltr,
                textInputAction: TextInputAction.done,
                onSubmitted: _onScan,
              ),
              SizedBox(height: context.ui.spacing.sm),
            ],
            _useCards(context)
                ? _cards(context, layer, isReadOnly: isReadOnly)
                : _grid(context, layer, isReadOnly: isReadOnly),
          ],
        );
      },
    );
  }

  Widget _toolbar(
    BuildContext context,
    MatrixLayer layer, {
    required bool isReadOnly,
  }) {
    final colors = context.ui.theme.colors;
    final completion = _controller.completion(layer.id);
    final invalid = _controller.invalidCount(layer.id);
    final selecting = _controller.selectionMode;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppChipSelect<String>(
          multiple: false,
          options: [
            for (final item in _controller.layers)
              AppChipOption(
                value: item.id,
                label: item.labelKey.tr(context: context),
              ),
          ],
          selected: {_layerId},
          onChanged: (value) {
            if (value.isEmpty) return;
            _controller.stopScan();
            setState(() {
              _layerId = value.first;
              _notice = null;
            });
          },
        ),
        if (!isReadOnly) ...[
          SizedBox(height: context.ui.spacing.sm),
          Wrap(
            spacing: context.ui.spacing.xs,
            runSpacing: context.ui.spacing.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              AppIconButton(
                AppIcons.undo,
                tooltipKey: MatrixKeys.undo,
                onPressed: _controller.canUndo ? _controller.undo : null,
              ),
              AppIconButton(
                AppIcons.redo,
                tooltipKey: MatrixKeys.redo,
                onPressed: _controller.canRedo ? _controller.redo : null,
              ),
              AppIconButton(
                AppIcons.checklist,
                tooltipKey: MatrixKeys.selectMode,
                variant: selecting
                    ? AppButtonVariant.secondary
                    : AppButtonVariant.text,
                onPressed: () => _controller.selectionMode = !selecting,
              ),
              AppButton(
                MatrixKeys.applyTo,
                icon: AppIcons.edit,
                variant: AppButtonVariant.outlined,
                size: AppButtonSize.small,
                onPressed: () => _openApply(null),
              ),
              AppIconButton(
                AppIcons.paste,
                tooltipKey: MatrixKeys.pasteFromClipboard,
                onPressed: _paste,
              ),
              if (layer.scannable)
                AppIconButton(
                  AppIcons.scan,
                  tooltipKey: MatrixKeys.scanMode,
                  variant: _controller.isScanning
                      ? AppButtonVariant.secondary
                      : AppButtonVariant.text,
                  onPressed: () => _controller.isScanning
                      ? _controller.stopScan()
                      : _controller.startScan(layer.id),
                ),
              if (selecting && _controller.selection.isNotEmpty) ...[
                AppText.raw(
                  '${_controller.selection.length} '
                  '${MatrixKeys.selectedCount.tr(context: context)}',
                  type: AppTextType.labelMedium,
                ),
                AppButton(
                  MatrixKeys.disableSelected,
                  variant: AppButtonVariant.outlined,
                  size: AppButtonSize.small,
                  onPressed: () => _controller.setDisabled(
                    _controller.selection,
                    disabled: true,
                  ),
                ),
                AppButton(
                  MatrixKeys.clearSelection,
                  variant: AppButtonVariant.text,
                  size: AppButtonSize.small,
                  onPressed: _controller.clearSelection,
                ),
              ],
              AppText.raw(
                '${completion.filled}/${completion.total} '
                '${MatrixKeys.completion.tr(context: context)}',
                type: AppTextType.labelMedium,
                color: colors.onSurfaceVariant,
              ),
              if (invalid > 0)
                AppText.raw(
                  '$invalid ${MatrixKeys.cellsWithErrors.tr(context: context)}',
                  type: AppTextType.labelMedium,
                  color: colors.error,
                ),
              if (_notice != null)
                AppText.raw(
                  _notice!,
                  type: AppTextType.labelMedium,
                  color: colors.onSurfaceVariant,
                ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildCell(
    BuildContext context,
    MatrixLayer layer,
    MatrixCellKey key, {
    required bool isReadOnly,
  }) {
    final builder = widget.cellBuilder;
    if (builder != null) return builder(context, _controller, layer, key);
    return MatrixCell(
      key: ValueKey('${layer.id}|${key.rowId}|${key.columnId}'),
      controller: _controller,
      layer: layer,
      cellKey: key,
      allowEnableDisabled: widget.allowEnableDisabledCells,
      readOnly: isReadOnly,
    );
  }

  /// Sticky row headers on the start side; columns scroll sideways.
  Widget _grid(
    BuildContext context,
    MatrixLayer layer, {
    required bool isReadOnly,
  }) {
    final style = MatrixStyle(context);
    final showMenus = widget.showAxisMenus && !isReadOnly;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            SizedBox(width: style.headerWidth, height: style.rowHeight),
            for (final row in _controller.rows)
              Container(
                width: style.headerWidth,
                height: style.rowHeight,
                decoration: BoxDecoration(border: style.rowDivider),
                padding: EdgeInsetsDirectional.only(
                  start: context.ui.spacing.xs,
                ),
                child: MatrixAxisHeader(
                  item: row,
                  isRow: true,
                  controller: _controller,
                  builder: widget.rowHeaderBuilder,
                  onFill: _openApply,
                  showMenu: showMenus,
                ),
              ),
          ],
        ),
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Column(
              children: [
                Row(
                  children: [
                    for (final column in _controller.columns)
                      SizedBox(
                        width: style.cellWidth,
                        height: style.rowHeight,
                        child: MatrixAxisHeader(
                          item: column,
                          isRow: false,
                          controller: _controller,
                          builder: widget.columnHeaderBuilder,
                          onFill: _openApply,
                          showMenu: showMenus,
                        ),
                      ),
                  ],
                ),
                for (final row in _controller.rows)
                  DecoratedBox(
                    decoration: BoxDecoration(border: style.rowDivider),
                    child: Row(
                      children: [
                        for (final column in _controller.columns)
                          _buildCell(
                            context,
                            layer,
                            MatrixCellKey(row.id, column.id),
                            isReadOnly: isReadOnly,
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// Phones: one card per row, its cells wrap under the row header.
  Widget _cards(
    BuildContext context,
    MatrixLayer layer, {
    required bool isReadOnly,
  }) {
    final colors = context.ui.theme.colors;
    final showMenus = widget.showAxisMenus && !isReadOnly;
    return Column(
      children: [
        for (final row in _controller.rows)
          Padding(
            padding: EdgeInsets.only(bottom: context.ui.spacing.sm),
            child: AppCard(
              padding: AppSpacing.sm,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  MatrixAxisHeader(
                    item: row,
                    isRow: true,
                    controller: _controller,
                    builder: widget.rowHeaderBuilder,
                    onFill: _openApply,
                    showMenu: showMenus,
                  ),
                  SizedBox(height: context.ui.spacing.xs),
                  Wrap(
                    spacing: context.ui.spacing.xs,
                    runSpacing: context.ui.spacing.xs,
                    children: [
                      for (final column in _controller.columns)
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Padding(
                              padding: EdgeInsetsDirectional.only(
                                start: context.ui.spacing.xs,
                              ),
                              child: AppText.raw(
                                column.label,
                                type: AppTextType.labelSmall,
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                            _buildCell(
                              context,
                              layer,
                              MatrixCellKey(row.id, column.id),
                              isReadOnly: isReadOnly,
                            ),
                          ],
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
