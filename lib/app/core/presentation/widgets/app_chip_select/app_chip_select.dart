import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/keys/catalog_ui_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/design_system/theme/components/chip_theme.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icons.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';

/// One choice of an [AppChipSelect]. [label] is data (a name from the
/// catalog), so it is a ready string, not an `AppKey`.
class AppChipOption<T> {
  const AppChipOption({
    required this.value,
    required this.label,
    this.enabled = true,
  });

  final T value;
  final String label;
  final bool enabled;
}

/// Chip-based selection for short lists (colors, sizes, tags): several
/// options are visible at once and a tap toggles one.
///
/// Multiple mode (default) toggles values and honors [maxSelected]. Single
/// mode replaces the value; tapping the selected chip clears it, so a screen
/// that requires a value must validate it. Selected chips show a check mark,
/// so the state is not color-only. For long lists use `SearchableDropdown`.
///
/// The widget is controlled: it never keeps the selection itself, the owner
/// passes [selected] and receives a new set in [onChanged].
class AppChipSelect<T> extends StatefulWidget {
  const AppChipSelect({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
    this.multiple = true,
    this.searchable = false,
    this.enabled = true,
    this.maxSelected,
    this.small = false,
  });

  final List<AppChipOption<T>> options;
  final Set<T> selected;
  final ValueChanged<Set<T>> onChanged;
  final bool multiple;
  final bool small;

  /// Adds a search field above the chips; filtering is local.
  final bool searchable;
  final bool enabled;

  /// Upper bound in multiple mode; extra taps on unselected chips are ignored.
  final int? maxSelected;

  @override
  State<AppChipSelect<T>> createState() => _AppChipSelectState<T>();
}

class _AppChipSelectState<T> extends State<AppChipSelect<T>> {
  final TextEditingController _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _toggle(T value) {
    if (!widget.enabled) return;
    final isSelected = widget.selected.contains(value);
    if (!widget.multiple) {
      widget.onChanged(isSelected ? <T>{} : <T>{value});
      return;
    }
    final next = <T>{...widget.selected};
    if (isSelected) {
      next.remove(value);
    } else {
      final limit = widget.maxSelected;
      if (limit != null && next.length >= limit) return;
      next.add(value);
    }
    widget.onChanged(next);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = context.ui.theme.colors;
    final query = _search.text.trim().toLowerCase();
    final visible = [
      for (final option in widget.options)
        if (query.isEmpty || option.label.toLowerCase().contains(query)) option,
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.searchable) ...[
          AppTextField(
            controller: _search,
            labelKey: CatalogUiKeys.search,
            prefixIcon: AppIcons.search,
            textInputAction: TextInputAction.search,
            enabled: widget.enabled,
            onChanged: (_) => setState(() {}),
          ),
          SizedBox(height: context.ui.spacing.sm),
        ],
        if (visible.isEmpty)
          AppText.raw(
            CatalogUiKeys.noOptions.tr(context: context),
            type: AppTextType.bodyMedium,
            color: scheme.onSurfaceVariant,
          )
        else
          Wrap(
            spacing: context.ui.spacing.sm,
            runSpacing: context.ui.spacing.sm,
            children: [
              for (final option in visible)
                _ChipItem(
                  label: option.label,
                  small: widget.small,
                  selected: widget.selected.contains(option.value),
                  enabled: widget.enabled && option.enabled,
                  selectionColors: AppChipSelectionColors.from(scheme),
                  onTap: () => _toggle(option.value),
                ),
            ],
          ),
      ],
    );
  }
}

class _ChipItem extends StatelessWidget {
  const _ChipItem({
    required this.label,
    required this.small,
    required this.selected,
    required this.enabled,
    required this.selectionColors,
    required this.onTap,
  });

  final String label;
  final bool small;
  final bool selected;
  final bool enabled;
  final AppChipSelectionColors selectionColors;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.ui.theme.colors;
    final foreground = !enabled
        ? colors.onSurfaceVariant
        : (selected ? selectionColors.foreground : colors.onSurface);
    final shape = StadiumBorder(
      side: BorderSide(
        color: selected ? selectionColors.border : colors.outlineVariant,
        width: (selected ? AppBorderWidth.thick : AppBorderWidth.thin).of(
          context,
        ),
      ),
    );

    return Semantics(
      button: true,
      selected: selected,
      enabled: enabled,
      label: label,
      excludeSemantics: true,
      onTap: enabled ? onTap : null,
      child: Material(
        color: selected ? selectionColors.background : colors.surface,
        shape: shape,
        child: InkWell(
          customBorder: shape,
          onTap: enabled ? onTap : null,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight:
                  (small
                          ? AppComponentSize.chipHeight
                          : AppComponentSize.hitArea)
                      .of(context),
            ),
            child: Padding(
              padding: context.ui.padding.symmetric(
                horizontal: small ? AppSpacing.sm : AppSpacing.md,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (selected) ...[
                    AppIcon(
                      AppIcons.check,
                      size: AppIconSize.sm,
                      color: selected ? selectionColors.checkmark : foreground,
                    ),
                    SizedBox(width: context.ui.spacing.xs),
                  ],
                  Flexible(
                    child: AppText.raw(
                      label,
                      type: small
                          ? AppTextType.labelSmall
                          : AppTextType.bodyMedium,
                      color: foreground,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
