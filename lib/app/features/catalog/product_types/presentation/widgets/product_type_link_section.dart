import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_icon_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_empty_state/app_empty_state.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icons.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/cubit/product_type_details/product_type_details_state.dart';
import '../localization/product_types_keys.dart';

/// The toolbar owns the linked-row query across card and table projections.
class ProductTypeLinkSection<T> extends StatefulWidget {
  const ProductTypeLinkSection({
    super.key,
    required this.rows,
    required this.listBuilder,
    required this.sectionState,
    required this.optionState,
    required this.canManage,
    required this.hasAvailableOptions,
    required this.noOptionsTitleKey,
    required this.noOptionsDescriptionKey,
    required this.noLinksTitleKey,
    required this.noLinksDescriptionKey,
    this.picker,
  });

  final List<T> rows;
  final WidgetBuilder listBuilder;
  final ProductTypeSectionSnapshot sectionState;
  final ProductTypeSectionSnapshot optionState;
  final bool canManage;
  final bool hasAvailableOptions;
  final AppKey noOptionsTitleKey;
  final AppKey noOptionsDescriptionKey;
  final AppKey noLinksTitleKey;
  final AppKey noLinksDescriptionKey;
  final Widget? picker;

  @override
  State<ProductTypeLinkSection<T>> createState() =>
      _ProductTypeLinkSectionState<T>();
}

class _ProductTypeLinkSectionState<T> extends State<ProductTypeLinkSection<T>> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final section = widget.sectionState;
    final options = widget.optionState;
    final showPicker =
        widget.canManage &&
        section.status == ProductTypeSectionStatus.loaded &&
        options.status == ProductTypeSectionStatus.loaded &&
        widget.picker != null;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: context.ui.spacing.sm,
        children: [
          Row(
            spacing: context.ui.spacing.sm,
            children: [
              Expanded(
                child: AppTextField(
                  controller: _search,
                  labelKey: ProductTypesKeys.searchLinks,
                  hintKey: ProductTypesKeys.searchLinks,
                  hideLabel: true,
                  pill: true,
                  density: AppDensity.compact,
                  prefixIcon: AppIcons.search,
                  suffix: _search.text.isEmpty
                      ? null
                      : AppIconButton(
                          AppIcons.close,
                          tooltipKey: ProductTypesKeys.clearSearch,
                          onPressed: () => setState(_search.clear),
                        ),
                  textInputAction: TextInputAction.search,
                  onChanged: (_) => setState(() {}),
                ),
              ),
              if (showPicker) widget.picker!,
            ],
          ),
          if (section.status == ProductTypeSectionStatus.loading ||
              section.processingKeys.isNotEmpty)
            const LinearProgressIndicator(),
          if (section.failure case final failure?
              when section.status == ProductTypeSectionStatus.failed)
            InlineBanner(
              messageKey: failure.messageKey,
              variant: InlineBannerVariant.error,
            ),
          if (options.status == ProductTypeSectionStatus.loading)
            const LinearProgressIndicator(),
          if (options.failure case final failure?
              when options.status == ProductTypeSectionStatus.failed)
            InlineBanner(
              messageKey: failure.messageKey,
              variant: InlineBannerVariant.error,
            ),
          if (widget.rows.isEmpty &&
              section.status == ProductTypeSectionStatus.loaded &&
              section.processingKeys.isEmpty &&
              options.status == ProductTypeSectionStatus.loaded)
            AppEmptyState(
              icon: widget.hasAvailableOptions
                  ? AppIcons.catalog
                  : AppIcons.info,
              titleKey: widget.hasAvailableOptions
                  ? widget.noLinksTitleKey
                  : widget.noOptionsTitleKey,
              descriptionKey: widget.hasAvailableOptions
                  ? widget.noLinksDescriptionKey
                  : widget.noOptionsDescriptionKey,
              compact: true,
            ),
          if (widget.rows.isNotEmpty)
            ProductTypeLinkSearch(
              query: _search.text.trim().toLowerCase(),
              child: Builder(builder: widget.listBuilder),
            ),
        ],
      ),
    );
  }
}

class ProductTypeLinkSearch extends InheritedWidget {
  const ProductTypeLinkSearch({
    super.key,
    required this.query,
    required super.child,
  });

  final String query;

  static String? queryOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<ProductTypeLinkSearch>()
      ?.query;

  @override
  bool updateShouldNotify(ProductTypeLinkSearch oldWidget) =>
      query != oldWidget.query;
}
