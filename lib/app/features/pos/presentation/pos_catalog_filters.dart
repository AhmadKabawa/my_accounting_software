import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_dropdown_menu/app_dropdown_menu.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_icon_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'localization/pos_workspace_keys.dart';
import '../domain/pos_keys.dart';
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

  Widget directory() => _CategoryDirectory(filters: this);

  List<PosCatalogCategory> get _ordered => [...categories]
      ..sort((a, b) {
        final aPin = pinned.indexOf(a.categoryId);
        final bPin = pinned.indexOf(b.categoryId);
        if (aPin >= 0 && bPin >= 0) return aPin.compareTo(bPin);
        if (aPin >= 0) return -1;
        if (bPin >= 0) return 1;
        final order = b.sold30d.compareTo(a.sold30d);
        return order != 0
            ? order
            : a.name.compareTo(b.name);
      });

  @override
  Widget build(BuildContext context) => _FoldableCategories(filters: this);
}

class _FoldableCategories extends StatefulWidget {
  const _FoldableCategories({required this.filters});

  final PosCatalogFilters filters;

  @override
  State<_FoldableCategories> createState() => _FoldableCategoriesState();
}

class _FoldableCategoriesState extends State<_FoldableCategories> {
  bool expanded = false;

  @override
  Widget build(BuildContext context) {
    final filters = widget.filters;
    final ordered = filters._ordered;
    final shortcuts = ordered.take(3).toList();
    final selected = ordered
        .where((row) => row.categoryId == filters.selected)
        .firstOrNull;
    if (selected != null && !shortcuts.contains(selected)) {
      shortcuts.insert(0, selected);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            AppButton(
              PosWorkspaceKeys.categories,
              key: const ValueKey('pos.categories.toggle'),
              icon: expanded ? AppIcons.close : AppIcons.expand,
              size: AppButtonSize.small,
              density: AppDensity.compact,
              variant: AppButtonVariant.outlined,
              onPressed: () => setState(() => expanded = !expanded),
            ),
            if (!expanded)
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final row in <PosCatalogCategory?>[null, ...shortcuts])
                        AppButton.raw(
                          row?.name ?? PosKeys.all.tr(context: context),
                          size: AppButtonSize.small,
                          density: AppDensity.compact,
                          variant: filters.selected == row?.categoryId
                              ? AppButtonVariant.secondary
                              : AppButtonVariant.text,
                          onPressed: () => filters.onCategory(row?.categoryId),
                        ),
                    ],
                  ),
                ),
              ),
          ],
        ),
        if (expanded)
          SizedBox(
            height: AppComponentSize.posBasketWidth.of(context),
            child: _CategoryDirectory(
              filters: filters,
              afterSelection: () => setState(() => expanded = false),
            ),
          ),
      ],
    );
  }
}

class _CategoryDirectory extends StatefulWidget {
  const _CategoryDirectory({required this.filters, this.afterSelection});

  final VoidCallback? afterSelection;

  final PosCatalogFilters filters;

  @override
  State<_CategoryDirectory> createState() => _CategoryDirectoryState();
}

class _CategoryDirectoryState extends State<_CategoryDirectory> {
  final query = TextEditingController();

  @override
  void dispose() {
    query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filters = widget.filters;
    final needle = query.text.trim().toLowerCase();
    final rows = filters._ordered
        .where((row) => row.name.toLowerCase().contains(needle))
        .toList();
    final pinned = rows.where((row) => filters.pinned.contains(row.categoryId));
    final others = rows.where((row) => !filters.pinned.contains(row.categoryId));
    final colors = Theme.of(context).colorScheme;
    return AppCard(
      padding: AppSpacing.none,
      child: ColoredBox(
        color: colors.surfaceContainerLow,
        child: Padding(
          padding: context.ui.padding.all(AppSpacing.sm),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const AppIcon(
                    AppIcons.gridView,
                    tone: AppIconTone.primary,
                    size: AppIconSize.sm,
                  ),
                  SizedBox(width: context.ui.spacing.xs),
                  const Expanded(
                    child: AppText(
                      PosWorkspaceKeys.categories,
                      type: AppTextType.titleMedium,
                      maxLines: 1,
                      useEllipsis: true,
                    ),
                  ),
                ],
              ),
              context.ui.spacing.gap(AppSpacing.sm),
              AppTextField(
                key: const ValueKey('pos.category.search'),
                controller: query,
                labelKey: PosWorkspaceKeys.findCategory,
                hintKey: PosWorkspaceKeys.findCategory,
                hideLabel: true,
                prefixIcon: AppIcons.search,
                textInputAction: TextInputAction.done,
                onChanged: (_) => setState(() {}),
                suffix: query.text.isEmpty
                    ? null
                    : AppIconButton(
                        AppIcons.close,
                        tooltipKey: PosKeys.cancel,
                        onPressed: () => setState(query.clear),
                      ),
              ),
              context.ui.spacing.gap(AppSpacing.sm),
              AppButton(
                PosKeys.all,
                expand: true,
                variant: filters.selected == null
                    ? AppButtonVariant.primary
                    : AppButtonVariant.outlined,
                onPressed: () {
                  setState(query.clear);
                  filters.onCategory(null);
                  widget.afterSelection?.call();
                },
              ),
              context.ui.spacing.gap(AppSpacing.xs),
              Expanded(
                child: ListView(
                  primary: false,
                  children: [
                    if (rows.isEmpty)
                      const AppText(PosWorkspaceKeys.noCategories),
                    if (pinned.isNotEmpty) ...[
                      const AppText(
                        PosWorkspaceKeys.pinned,
                        type: AppTextType.bodySmall,
                      ),
                      for (final row in pinned) _row(context, row, true),
                      if (others.isNotEmpty) const Divider(),
                    ],
                    for (final row in others) _row(context, row, false),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _row(BuildContext context, PosCatalogCategory row, bool pinned) {
    final filters = widget.filters;
    final id = row.categoryId;
    final selected = filters.selected == id;
    return Row(
      key: ValueKey('pos.category.$id'),
      children: [
        Expanded(
          child: Semantics(
            selected: selected,
            child: Tooltip(
              message: row.name,
              child: AppButton.raw(
                row.name,
                expand: true,
                size: AppButtonSize.small,
                variant: selected
                    ? AppButtonVariant.secondary
                    : AppButtonVariant.text,
                onPressed: () {
                  filters.onCategory(id);
                  widget.afterSelection?.call();
                },
              ),
            ),
          ),
        ),
        AppText.raw(
          row.productCount.toString(),
          type: AppTextType.bodySmall,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
        AppDropdownMenu(
          anchorBuilder: (context, toggle, open) => AppIconButton(
            pinned ? AppIcons.pin : AppIcons.more,
            tooltipKey: pinned ? PosKeys.unpinCategory : PosKeys.pinCategory,
            size: AppButtonSize.small,
            onPressed: toggle,
          ),
          children: [
            AppDropdownItem(
              label: pinned ? PosKeys.unpinCategory : PosKeys.pinCategory,
              icon: AppIcons.pin,
              onPressed: () => filters.onPin(id),
            ),
            if (pinned)
              AppDropdownItem(
                label: PosKeys.moveFirst,
                onPressed: () => filters.onMoveFirst(id),
              ),
          ],
        ),
      ],
    );
  }
}
