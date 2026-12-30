import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/engine/screen_engine.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_details_panel/app_details_panel.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_switch/app_switch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:flutter/material.dart';

import '../localization/portal_keys.dart';

class CatalogFilters extends StatelessWidget {
  const CatalogFilters({
    super.key,
    required this.facets,
    required this.selected,
    required this.change,
    this.minimum,
    this.maximum,
    this.onlyAvailable = false,
    this.onAvailable,
  });

  final Map<PortalKeys, EntityPickerSource<int>> facets;
  final Map<PortalKeys, List<int>> selected;
  final void Function(PortalKeys, List<int>) change;
  final TextEditingController? minimum, maximum;
  final bool onlyAvailable;
  final ValueChanged<bool>? onAvailable;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: context.ui.spacing.md,
    children: [
      const AppText(PortalKeys.filter, type: AppTextType.titleMedium),
      for (final key in const [
        PortalKeys.category, PortalKeys.brand, PortalKeys.color, PortalKeys.size,
        PortalKeys.gender, PortalKeys.age, PortalKeys.sport, PortalKeys.season,
      ])
        if (facets[key] case final source?)
          CoreEntityPickerField<int>.fromSource(
            source: source,
            label: key.tr(context: context),
            selectionMode: AppEntitySelectionMode.multi,
            selected: selected[key] ?? const [],
            onChanged: (ids) => change(key, ids),
          ),
      if (minimum != null && maximum != null) ...[
        AppTextField(controller: minimum!, labelKey: PortalKeys.minPrice,
            keyboardType: const TextInputType.numberWithOptions(decimal: true)),
        AppTextField(controller: maximum!, labelKey: PortalKeys.maxPrice,
            keyboardType: const TextInputType.numberWithOptions(decimal: true)),
      ],
      if (onAvailable != null)
        AppSwitch(labelKey: PortalKeys.onlyAvailable,
            value: onlyAvailable, onChanged: onAvailable),
    ],
  );
}

class CatalogLayout extends StatelessWidget {
  const CatalogLayout({
    super.key,
    required this.catalog,
    required this.filters,
    required this.filtersOpen,
    required this.close,
  });

  final Widget catalog, filters;
  final bool filtersOpen;
  final VoidCallback close;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      final width = AppFieldWidth.medium.of(context);
      final desktop = ScreenEngine.isDesktop(context) &&
          bounds.maxWidth >= width + ScreenEngine.compactContentBreakpoint;
      final phone = ScreenEngine.isMobile(context) || bounds.maxWidth < width * 2;
      if (desktop) {
        return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(
            width: width,
            child: SingleChildScrollView(
              padding: context.ui.padding.all(AppSpacing.md),
              child: filters,
            ),
          ),
          Expanded(child: catalog),
        ]);
      }
      return Stack(fit: StackFit.expand, children: [
        ExcludeFocus(excluding: filtersOpen, child: catalog),
        if (filtersOpen) ...[
          ModalBarrier(
            dismissible: true,
            onDismiss: close,
            color: Theme.of(context).dialogTheme.barrierColor,
            semanticsLabel: CommonKeys.cancel.tr(context: context),
          ),
          Align(
            alignment: phone ? AlignmentDirectional.bottomCenter : AlignmentDirectional.centerStart,
            child: SafeArea(
              child: AppDetailsPanel(
                width: phone ? bounds.maxWidth : width,
                titleKey: PortalKeys.filter,
                closeLabelKey: CommonKeys.cancel,
                onClose: close,
                flexibleBody: true,
                child: SingleChildScrollView(child: filters),
              ),
            ),
          ),
        ],
      ]);
    },
  );
}
