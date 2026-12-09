import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:accounting_software/app/core/localization/keys/matrix_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button_style.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_icon_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_chip_select/app_chip_select.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icons.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_matrix_editor/matrix_controller.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_matrix_editor/matrix_models.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';

/// The single place to apply a value to many cells of one layer: operation,
/// scope and overwrite policy, then Apply. Header menus open it with a row or
/// column preset.
class MatrixApplyPanel extends StatefulWidget {
  const MatrixApplyPanel({
    super.key,
    required this.controller,
    required this.layer,
    required this.onClose,
    this.initialScope,
  });

  final MatrixController controller;
  final MatrixLayer layer;
  final VoidCallback onClose;
  final MatrixScope? initialScope;

  @override
  State<MatrixApplyPanel> createState() => _MatrixApplyPanelState();
}

class _MatrixApplyPanelState extends State<MatrixApplyPanel> {
  final TextEditingController _value = TextEditingController();
  MatrixOperation _operation = MatrixOperation.setValue;
  MatrixOverwrite _overwrite = MatrixOverwrite.emptyOnly;
  late MatrixScope _scope;
  MatrixApplyResult? _result;

  @override
  void initState() {
    super.initState();
    _scope =
        widget.initialScope ??
        (widget.controller.selection.isNotEmpty
            ? const MatrixScope.selection()
            : const MatrixScope.all());
  }

  @override
  void dispose() {
    _value.dispose();
    super.dispose();
  }

  List<MatrixOperation> get _operations => [
    MatrixOperation.setValue,
    if (widget.layer.isNumeric) MatrixOperation.add,
    if (widget.layer.kind == MatrixValueKind.money) MatrixOperation.percent,
    if (widget.layer.canGenerate) MatrixOperation.generate,
  ];

  AppKey _operationKey(MatrixOperation operation) => switch (operation) {
    MatrixOperation.setValue => MatrixKeys.opSet,
    MatrixOperation.add => MatrixKeys.opAdd,
    MatrixOperation.percent => MatrixKeys.opPercent,
    MatrixOperation.generate => MatrixKeys.opGenerate,
  };

  AppKey _overwriteKey(MatrixOverwrite overwrite) => switch (overwrite) {
    MatrixOverwrite.emptyOnly => MatrixKeys.overwriteEmptyOnly,
    MatrixOverwrite.skipManual => MatrixKeys.overwriteSkipManual,
    MatrixOverwrite.all => MatrixKeys.overwriteAll,
  };

  String _scopeLabel(BuildContext context, MatrixScope scope) {
    final controller = widget.controller;
    switch (scope.kind) {
      case MatrixScopeKind.all:
        return MatrixKeys.scopeAll.tr(context: context);
      case MatrixScopeKind.selection:
        return '${MatrixKeys.scopeSelection.tr(context: context)} '
            '(${controller.selection.length})';
      case MatrixScopeKind.row:
        final label = controller.rows
            .firstWhere((row) => row.id == scope.id)
            .label;
        return '${MatrixKeys.scopeRow.tr(context: context)}: $label';
      case MatrixScopeKind.column:
        final label = controller.columns
            .firstWhere((column) => column.id == scope.id)
            .label;
        return '${MatrixKeys.scopeColumn.tr(context: context)}: $label';
    }
  }

  List<MatrixScope> get _scopes => [
    const MatrixScope.all(),
    if (widget.controller.selection.isNotEmpty ||
        _scope.kind == MatrixScopeKind.selection)
      const MatrixScope.selection(),
    if (_scope.kind == MatrixScopeKind.row ||
        _scope.kind == MatrixScopeKind.column)
      _scope,
  ];

  void _apply() {
    final result = widget.controller.apply(
      widget.layer.id,
      _scope,
      _operation,
      input: _value.text,
      overwrite: _overwrite,
    );
    setState(() => _result = result);
  }

  String? _resultText(BuildContext context) {
    final result = _result;
    if (result == null) return null;
    return switch (result.status) {
      MatrixApplyStatus.applied =>
        '${MatrixKeys.resultChanged.tr(context: context)} ${result.changed}',
      MatrixApplyStatus.nothingMatched => MatrixKeys.resultNothing.tr(
        context: context,
      ),
      MatrixApplyStatus.invalidInput => MatrixKeys.resultInvalid.tr(
        context: context,
      ),
      MatrixApplyStatus.uniqueNeedsDistinct => MatrixKeys.resultUnique.tr(
        context: context,
      ),
    };
  }

  Widget _section(BuildContext context, AppKey title, Widget child) {
    return Padding(
      padding: EdgeInsets.only(bottom: context.ui.spacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppText(
            title,
            type: AppTextType.labelMedium,
            color: context.ui.theme.colors.onSurfaceVariant,
          ),
          SizedBox(height: context.ui.spacing.xs),
          child,
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final needsValue = _operation != MatrixOperation.generate;
    final adjusts =
        _operation == MatrixOperation.add ||
        _operation == MatrixOperation.percent;
    final status = _resultText(context);
    final failed =
        _result != null && _result!.status != MatrixApplyStatus.applied;

    return AppCard(
      padding: AppSpacing.sm,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: AppText(
                  MatrixKeys.applyTo,
                  type: AppTextType.titleSmall,
                ),
              ),
              AppIconButton(
                AppIcons.close,
                tooltipKey: MatrixKeys.close,
                size: AppButtonSize.small,
                onPressed: widget.onClose,
              ),
            ],
          ),
          _section(
            context,
            MatrixKeys.sectionOperation,
            AppChipSelect<MatrixOperation>(
              multiple: false,
              options: [
                for (final operation in _operations)
                  AppChipOption(
                    value: operation,
                    label: _operationKey(operation).tr(context: context),
                  ),
              ],
              selected: {_operation},
              onChanged: (value) {
                if (value.isEmpty) return;
                setState(() {
                  _operation = value.first;
                  _result = null;
                });
              },
            ),
          ),
          _section(
            context,
            MatrixKeys.sectionScope,
            AppChipSelect<MatrixScope>(
              multiple: false,
              options: [
                for (final scope in _scopes)
                  AppChipOption(
                    value: scope,
                    label: _scopeLabel(context, scope),
                  ),
              ],
              selected: {_scope},
              onChanged: (value) {
                if (value.isEmpty) return;
                setState(() {
                  _scope = value.first;
                  _result = null;
                });
              },
            ),
          ),
          if (!adjusts)
            _section(
              context,
              MatrixKeys.sectionOverwrite,
              AppChipSelect<MatrixOverwrite>(
                multiple: false,
                options: [
                  for (final overwrite in MatrixOverwrite.values)
                    AppChipOption(
                      value: overwrite,
                      label: _overwriteKey(overwrite).tr(context: context),
                    ),
                ],
                selected: {_overwrite},
                onChanged: (value) {
                  if (value.isEmpty) return;
                  setState(() => _overwrite = value.first);
                },
              ),
            ),
          if (needsValue)
            Padding(
              padding: EdgeInsets.only(bottom: context.ui.spacing.sm),
              child: AppTextField(
                controller: _value,
                labelKey: switch (_operation) {
                  MatrixOperation.add => MatrixKeys.amountLabel,
                  MatrixOperation.percent => MatrixKeys.percentLabel,
                  _ => MatrixKeys.valueLabel,
                },
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                  signed: true,
                ),
                inputFormatters: adjusts
                    ? [FilteringTextInputFormatter.allow(RegExp(r'[0-9.\-]'))]
                    : (widget.layer.kind == MatrixValueKind.text
                          ? null
                          : [
                              FilteringTextInputFormatter.allow(
                                RegExp(r'[0-9.]'),
                              ),
                            ]),
                textDirection: TextDirection.ltr,
                textInputAction: TextInputAction.done,
                onSubmitted: _apply,
              ),
            ),
          Row(
            children: [
              AppButton(
                MatrixKeys.apply,
                icon: AppIcons.check,
                size: AppButtonSize.small,
                onPressed: _apply,
              ),
              if (status != null) ...[
                SizedBox(width: context.ui.spacing.sm),
                Expanded(
                  child: AppText.raw(
                    status,
                    type: AppTextType.bodySmall,
                    color: failed
                        ? context.ui.theme.colors.error
                        : context.ui.theme.colors.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
