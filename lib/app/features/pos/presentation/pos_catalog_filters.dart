import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';

import '../domain/pos_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_icon_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'localization/pos_counter_keys.dart';
import '../domain/pos_final_models.dart';

class PosCatalogFilters extends StatelessWidget {
  const PosCatalogFilters({
    super.key,
    required this.categories,
    required this.selected,
    required this.pinned,
    required this.onCategory,
    required this.onPin,
    required this.onMoveFirst,
  });

  final List<PosCatalogCategory> categories;
  final int? selected;
  final List<int> pinned;
  final ValueChanged<int?> onCategory;
  final ValueChanged<int> onPin, onMoveFirst;

  @override
  Widget build(BuildContext context) {
    final ordered = [...categories]
      ..sort((a, b) {
        final aPin = pinned.indexOf(a.categoryId);
        final bPin = pinned.indexOf(b.categoryId);
        if (aPin >= 0 && bPin >= 0) return aPin.compareTo(bPin);
        if (aPin >= 0) return -1;
        if (bPin >= 0) return 1;
        final order = b.sold30d.compareTo(a.sold30d);
        return order != 0 ? order : a.name.compareTo(b.name);
      });
    final gap = context.ui.spacing.xs;
    return Row(
      children: [
        AppButton(
          PosKeys.all,
          icon: AppIcons.gridView,
          size: AppButtonSize.small,
          onPressed: () => onCategory(null),
          variant: selected == null
              ? AppButtonVariant.primary
              : AppButtonVariant.text,
        ),
        SizedBox(width: gap),
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final row in ordered) ...[
                  AppButton.raw(
                    row.name,
                    icon: pinned.contains(row.categoryId) ? AppIcons.pin : null,
                    size: AppButtonSize.small,
                    onPressed: () => onCategory(row.categoryId),
                    variant: selected == row.categoryId
                        ? AppButtonVariant.primary
                        : AppButtonVariant.secondary,
                  ),
                  SizedBox(width: gap),
                ],
              ],
            ),
          ),
        ),
        if (ordered.isNotEmpty)
          AppIconButton(
            AppIcons.search,
            tooltipKey: PosCounterKeys.categories,
            onPressed: () => _directory(context, ordered),
            variant: AppButtonVariant.outlined,
            size: AppButtonSize.small,
          ),
      ],
    );
  }

  Future<void> _directory(
    BuildContext context,
    List<PosCatalogCategory> rows,
  ) async {
    var query = '';
    final search = TextEditingController();
    final route = DialogRoute<int>(
      context: context,
      builder: (ctx) => Dialog(
        insetPadding: ctx.ui.padding.all(AppSpacing.sm),
        child: StatefulBuilder(
          builder: (ctx, refresh) {
            final visible = rows
                .where((r) => r.name.toLowerCase().contains(query))
                .toList();
            return SizedBox(
              width: AppComponentSize.formDialogWidth.of(ctx),
              child: Padding(
                padding: ctx.ui.padding.all(AppSpacing.sm),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: AppText(
                            PosCounterKeys.categories,
                            type: AppTextType.titleLarge,
                          ),
                        ),
                        AppIconButton(
                          AppIcons.close,
                          tooltipKey: PosKeys.cancel,
                          onPressed: () => Navigator.pop(ctx),
                        ),
                      ],
                    ),
                    AppTextField(
                      controller: search,
                      labelKey: PosCounterKeys.findCategory,
                      prefixIcon: AppIcons.search,
                      onChanged: (v) =>
                          refresh(() => query = v.trim().toLowerCase()),
                    ),
                    if (visible.isEmpty) const AppText(PosKeys.noResults),
                    Flexible(
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: visible.length,
                        itemBuilder: (_, index) {
                          final row = visible[index];
                          final id = row.categoryId;
                          final pin = pinned.contains(id);
                          return Row(
                            children: [
                              Expanded(
                                child: AppButton.raw(
                                  '${row.name} (${row.productCount})',
                                  variant: selected == id
                                      ? AppButtonVariant.secondary
                                      : AppButtonVariant.text,
                                  onPressed: () => Navigator.pop(ctx, id),
                                ),
                              ),
                              if (pin && pinned.first != id)
                                AppIconButton(
                                  AppIcons.sort,
                                  tooltipKey: PosKeys.moveFirst,
                                  onPressed: () =>
                                      refresh(() => onMoveFirst(id)),
                                ),
                              AppIconButton(
                                AppIcons.pin,
                                tooltipKey: pin
                                    ? PosKeys.unpinCategory
                                    : PosKeys.pinCategory,
                                variant: pin
                                    ? AppButtonVariant.secondary
                                    : AppButtonVariant.text,
                                onPressed: () => refresh(() => onPin(id)),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
    final chosen = await Navigator.of(context, rootNavigator: true).push(route);
    route.completed.whenComplete(search.dispose);
    if (chosen != null && context.mounted) onCategory(chosen);
  }
}
