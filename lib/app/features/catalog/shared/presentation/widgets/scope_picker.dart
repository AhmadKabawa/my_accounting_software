import 'package:flutter/widgets.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_menu/app_menu.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';
import '../../domain/variant_scope.dart';
import '../localization/variant_scope_keys.dart';
import 'scope_lookup_field.dart';

class ScopePicker<T> extends StatelessWidget {
  const ScopePicker({
    super.key,
    required this.scope,
    required this.colors,
    required this.sizes,
    required this.variants,
    required this.onChanged,
    this.supported = const {
      VariantScopeKind.wholeProduct,
      VariantScopeKind.colors,
      VariantScopeKind.sizes,
      VariantScopeKind.colorSize,
      VariantScopeKind.variants,
    },
    this.readOnly = false,
  });
  final VariantScope<T> scope;
  final List<ScopeOption<int>> colors;
  final List<ScopeOption<int>> sizes;
  final List<ScopeOption<T>> variants;
  final Set<VariantScopeKind> supported;
  final ValueChanged<VariantScope<T>> onChanged;
  final bool readOnly;

  static AppKey label(VariantScopeKind kind) => switch (kind) {
    VariantScopeKind.wholeProduct => VariantScopeKeys.whole,
    VariantScopeKind.colors => VariantScopeKeys.colors,
    VariantScopeKind.sizes => VariantScopeKeys.sizes,
    VariantScopeKind.colorSize => VariantScopeKeys.intersection,
    VariantScopeKind.variants => VariantScopeKeys.variants,
  };

  VariantScope<T> _empty(VariantScopeKind kind) => switch (kind) {
    VariantScopeKind.wholeProduct => WholeProduct<T>(),
    VariantScopeKind.colors => ByColors<T>({}),
    VariantScopeKind.sizes => BySizes<T>({}),
    VariantScopeKind.colorSize => ByColorSize<T>({}, {}),
    VariantScopeKind.variants => Variants<T>({}),
  };

  @override
  Widget build(BuildContext context) {
    final colorIds = switch (scope) {
      ByColors<T>(:final colorIds) ||
      ByColorSize<T>(:final colorIds) => colorIds,
      _ => const <int>{},
    };
    final sizeIds = switch (scope) {
      BySizes<T>(:final sizeIds) || ByColorSize<T>(:final sizeIds) => sizeIds,
      _ => const <int>{},
    };
    final explicitIds = switch (scope) {
      Variants<T>(:final ids) => ids,
      SingleVariant<T>(:final id) => {id},
      _ => <T>{},
    };
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: context.ui.spacing.sm,
      children: [
        const AppText(VariantScopeKeys.label, type: AppTextType.titleSmall),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: AppMenu(
            tooltipKey: VariantScopeKeys.label,
            labelKey: label(scope.kind),
            icon: AppIcons.expand,
            enabled: !readOnly,
            entries: [
              for (final kind in VariantScopeKind.values.where(
                supported.contains,
              ))
                AppMenuEntry(
                  label: label(kind),
                  onSelected: () => onChanged(_empty(kind)),
                ),
            ],
          ),
        ),
        if (scope.kind == VariantScopeKind.colors ||
            scope.kind == VariantScopeKind.colorSize)
          ScopeLookupField<int>(
            key: const ValueKey('scope-colors'),
            kind: CatalogLookupKind.colors,
            label: VariantScopeKeys.colors,
            options: colors,
            selected: colorIds,
            readOnly: readOnly,
            onChanged: (ids) => onChanged(
              scope.kind == VariantScopeKind.colors
                  ? ByColors<T>(ids)
                  : ByColorSize<T>(ids, sizeIds),
            ),
          ),
        if (scope.kind == VariantScopeKind.sizes ||
            scope.kind == VariantScopeKind.colorSize)
          ScopeLookupField<int>(
            key: const ValueKey('scope-sizes'),
            kind: CatalogLookupKind.sizes,
            label: VariantScopeKeys.sizes,
            options: sizes,
            selected: sizeIds,
            readOnly: readOnly,
            onChanged: (ids) => onChanged(
              scope.kind == VariantScopeKind.sizes
                  ? BySizes<T>(ids)
                  : ByColorSize<T>(colorIds, ids),
            ),
          ),
        if (scope.kind == VariantScopeKind.variants)
          ScopeLookupField<T>(
            key: const ValueKey('scope-variants'),
            kind: CatalogLookupKind.products,
            label: VariantScopeKeys.variants,
            options: variants,
            selected: explicitIds,
            readOnly: readOnly,
            onChanged: (ids) => onChanged(Variants<T>(ids)),
          ),
      ],
    );
  }
}

class ScopeSummary extends StatefulWidget {
  const ScopeSummary({
    super.key,
    required this.total,
    required this.selectedLabels,
  });
  final int total;
  final List<String> selectedLabels;
  @override
  State<ScopeSummary> createState() => _ScopeSummaryState();
}

class _ScopeSummaryState extends State<ScopeSummary> {
  bool _expanded = false;
  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: context.ui.spacing.xs,
    children: [
      AppText.raw(
        VariantScopeKeys.impact.tr(
          context: context,
          namedArgs: {
            'count': widget.selectedLabels.length.toString(),
            'total': widget.total.toString(),
          },
        ),
        type: AppTextType.bodyMedium,
      ),
      if (widget.selectedLabels.isEmpty)
        const AppText(VariantScopeKeys.noTargets)
      else
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: AppButton(
            _expanded ? VariantScopeKeys.hideDetails : VariantScopeKeys.details,
            variant: AppButtonVariant.text,
            onPressed: () => setState(() => _expanded = !_expanded),
          ),
        ),
      if (_expanded)
        for (final label in widget.selectedLabels)
          AppText.raw(label, type: AppTextType.bodySmall),
    ],
  );
}
