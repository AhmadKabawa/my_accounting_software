import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_icon_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_loading/app_loading_indicator.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import '../domain/pos_keys.dart';
import '../domain/pos_models.dart';
import 'pos_widgets.dart';

/// Compact horizontal filter row for the POS product catalog.
class PosCatalogFilters extends StatelessWidget {
  const PosCatalogFilters({
    super.key,
    required this.categories,
    required this.colors,
    required this.sizes,
    required this.category,
    required this.color,
    required this.size,
    required this.loading,
    required this.failed,
    required this.onRetry,
    required this.onCategoryChanged,
    required this.onColorChanged,
    required this.onSizeChanged,
    required this.onClear,
  });

  final List<PosJson> categories;
  final List<String> colors;
  final List<String> sizes;
  final int? category;
  final String? color;
  final String? size;
  final bool loading;
  final bool failed;
  final VoidCallback onRetry;
  final ValueChanged<int?> onCategoryChanged;
  final ValueChanged<String?> onColorChanged;
  final ValueChanged<String?> onSizeChanged;
  final VoidCallback onClear;

  bool get _hasActiveFilter =>
      category != null || color != null || size != null;

  @override
  Widget build(BuildContext context) {
    final enabled = !loading && !failed;
    final categoryPicker = PosPicker<int>(
      label: PosKeys.category,
      selected: category,
      clearable: true,
      enabled: enabled,
      options: categories
          .map(
            (r) => AppEntityOption(
              value: r['id'] as int,
              label: r['name'].toString(),
            ),
          )
          .toList(),
      onChanged: onCategoryChanged,
    );
    final colorPicker = PosPicker<String>(
      label: PosKeys.color,
      selected: color,
      clearable: true,
      enabled: enabled,
      options: colors.map((v) => AppEntityOption(value: v, label: v)).toList(),
      onChanged: onColorChanged,
    );
    final sizePicker = PosPicker<String>(
      label: PosKeys.size,
      selected: size,
      clearable: true,
      enabled: enabled,
      options: sizes.map((v) => AppEntityOption(value: v, label: v)).toList(),
      onChanged: onSizeChanged,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (loading) ...[
          const Center(child: AppLoadingIndicator()),
          context.ui.spacing.gap(AppSpacing.xs),
        ],
        if (failed) ...[
          Row(
            children: [
              const Expanded(
                child: InlineBanner(
                  messageKey: PosKeys.filtersLoadFailed,
                  variant: InlineBannerVariant.warning,
                  selectable: false,
                ),
              ),
              SizedBox(width: context.ui.spacing.xs),
              AppIconButton(
                AppIcons.refresh,
                tooltipKey: PosKeys.retry,
                onPressed: onRetry,
                size: AppButtonSize.small,
                variant: AppButtonVariant.outlined,
              ),
            ],
          ),
          context.ui.spacing.gap(AppSpacing.xs),
        ],
        LayoutBuilder(
          builder: (context, constraints) {
            final singleRow =
                constraints.maxWidth >= AppComponentSize.formDialogWidth.mobile;
            if (singleRow) {
              return Row(
                children: [
                  Expanded(flex: 3, child: categoryPicker),
                  SizedBox(width: context.ui.spacing.xs),
                  Expanded(flex: 2, child: colorPicker),
                  SizedBox(width: context.ui.spacing.xs),
                  Expanded(flex: 2, child: sizePicker),
                  if (_hasActiveFilter) ...[
                    SizedBox(width: context.ui.spacing.xs),
                    AppIconButton(
                      AppIcons.close,
                      tooltipKey: PosKeys.clear,
                      onPressed: onClear,
                      variant: AppButtonVariant.outlined,
                    ),
                  ],
                ],
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                categoryPicker,
                context.ui.spacing.gap(AppSpacing.xs),
                Row(
                  children: [
                    Expanded(child: colorPicker),
                    SizedBox(width: context.ui.spacing.xs),
                    Expanded(child: sizePicker),
                    if (_hasActiveFilter) ...[
                      SizedBox(width: context.ui.spacing.xs),
                      AppIconButton(
                        AppIcons.close,
                        tooltipKey: PosKeys.clear,
                        onPressed: onClear,
                        variant: AppButtonVariant.outlined,
                      ),
                    ],
                  ],
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}
