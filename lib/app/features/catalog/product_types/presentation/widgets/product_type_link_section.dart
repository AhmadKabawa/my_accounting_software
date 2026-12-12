import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_empty_state/app_empty_state.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icons.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/cubit/product_type_details/product_type_details_state.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/sections/product_type_detail_section_helpers.dart';

/// Shared layout and state presentation for product-type relationship managers.
class ProductTypeLinkSection<T> extends StatelessWidget {
  const ProductTypeLinkSection({
    super.key,
    required this.titleKey,
    required this.countLabelKey,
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
    this.manageAction,
  });

  final AppKey titleKey;
  final AppKey countLabelKey;
  final List<T> rows;
  final Widget Function(BuildContext context) listBuilder;
  final ProductTypeSectionSnapshot sectionState;
  final ProductTypeSectionSnapshot optionState;
  final bool canManage;
  final bool hasAvailableOptions;
  final AppKey noOptionsTitleKey;
  final AppKey noOptionsDescriptionKey;
  final AppKey noLinksTitleKey;
  final AppKey noLinksDescriptionKey;
  final Widget? picker;
  final Widget? manageAction;

  @override
  Widget build(BuildContext context) => AppCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        context.ui.grid.widget(
          mobile: (_) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ProductTypeSectionTitle(
                titleKey,
                rows.length,
                countLabelKey: countLabelKey,
              ),
              if (canManage && manageAction != null)
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: manageAction!,
                ),
            ],
          ),
          tablet: (_) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ProductTypeSectionTitle(
                titleKey,
                rows.length,
                countLabelKey: countLabelKey,
              ),
              if (canManage && manageAction != null)
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: manageAction!,
                ),
            ],
          ),
          desktop: (_) => Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: ProductTypeSectionTitle(
                  titleKey,
                  rows.length,
                  countLabelKey: countLabelKey,
                ),
              ),
              if (canManage && manageAction != null) manageAction!,
            ],
          ),
        ),
        if (sectionState.status == ProductTypeSectionStatus.loading ||
            sectionState.processingKeys.isNotEmpty)
          const LinearProgressIndicator(),
        if (sectionState.status == ProductTypeSectionStatus.failed &&
            sectionState.failure != null)
          InlineBanner(
            messageKey: sectionState.failure!.messageKey,
            variant: InlineBannerVariant.error,
          ),
        if (optionState.status == ProductTypeSectionStatus.loading)
          const LinearProgressIndicator(),
        if (optionState.status == ProductTypeSectionStatus.failed &&
            optionState.failure != null)
          InlineBanner(
            messageKey: optionState.failure!.messageKey,
            variant: InlineBannerVariant.error,
          ),
        if (canManage &&
            sectionState.status == ProductTypeSectionStatus.loaded &&
            optionState.status == ProductTypeSectionStatus.loaded &&
            picker != null)
          picker!,
        if (rows.isEmpty &&
            sectionState.status == ProductTypeSectionStatus.loaded &&
            sectionState.processingKeys.isEmpty &&
            optionState.status == ProductTypeSectionStatus.loaded)
          AppEmptyState(
            icon: hasAvailableOptions ? AppIcons.catalog : AppIcons.info,
            titleKey: hasAvailableOptions ? noLinksTitleKey : noOptionsTitleKey,
            descriptionKey: hasAvailableOptions
                ? noLinksDescriptionKey
                : noOptionsDescriptionKey,
            compact: true,
          ),
        if (rows.isNotEmpty) listBuilder(context),
      ],
    ),
  );
}
