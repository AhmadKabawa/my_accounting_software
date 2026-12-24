import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_body/app_page_body.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_header/app_page_header.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';

/// A navigation entry displayed on a module overview page.
class AppModuleOverviewEntry {
  const AppModuleOverviewEntry({
    required this.icon,
    required this.titleKey,
    required this.descriptionKey,
    required this.onOpen,
    this.cardBuilder,
    this.isVisible,
  });

  final AppIconData icon;
  final AppKey titleKey;
  final AppKey descriptionKey;
  final VoidCallback onOpen;

  /// Optional feature-owned rendering for real, feature-specific metadata.
  /// Search and grouping remain owned by this Core template.
  final Widget Function(BuildContext context)? cardBuilder;

  /// Optional feature-owned visibility rule. It affects presentation only;
  /// the destination route must still enforce its own access policy.
  final bool Function(BuildContext context)? isVisible;
}

/// A titled group of navigation entries on a module overview page.
class AppModuleOverviewSection {
  const AppModuleOverviewSection({
    required this.titleKey,
    required this.entries,
  });

  final AppKey titleKey;
  final List<AppModuleOverviewEntry> entries;
}

/// Shared, searchable module landing page. It owns the page frame, search,
/// section hierarchy and responsive card layout; features supply real routes
/// and localized content without duplicating presentation behavior.
class AppModuleOverviewTemplate extends StatefulWidget {
  const AppModuleOverviewTemplate({
    super.key,
    required this.titleKey,
    required this.searchLabelKey,
    required this.searchHintKey,
    required this.noResultsKey,
    required this.sections,
    this.subtitle,
  });

  final AppKey titleKey;
  final AppKey searchLabelKey;
  final AppKey searchHintKey;
  final AppKey noResultsKey;
  final List<AppModuleOverviewSection> sections;
  final Widget? subtitle;

  @override
  State<AppModuleOverviewTemplate> createState() =>
      _AppModuleOverviewTemplateState();
}

class _AppModuleOverviewTemplateState
    extends State<AppModuleOverviewTemplate> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = _searchController.text.trim().toLowerCase();
    final visibleSections = <AppModuleOverviewSection>[];
    for (final section in widget.sections) {
      final availableEntries = section.entries
          .where((entry) => entry.isVisible?.call(context) ?? true)
          .toList(growable: false);
      final sectionMatches =
          query.isNotEmpty &&
          section.titleKey.tr(context: context).toLowerCase().contains(query);
      final entries = sectionMatches
          ? availableEntries
          : availableEntries.where((entry) {
              if (query.isEmpty) return true;
              return entry.titleKey
                      .tr(context: context)
                      .toLowerCase()
                      .contains(query) ||
                  entry.descriptionKey
                      .tr(context: context)
                      .toLowerCase()
                      .contains(query);
            }).toList(growable: false);
      if (entries.isNotEmpty) {
        visibleSections.add(
          AppModuleOverviewSection(titleKey: section.titleKey, entries: entries),
        );
      }
    }

    return AppPageBody(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppPageHeader(titleKey: widget.titleKey, subtitle: widget.subtitle),
          context.ui.spacing.gap(AppSpacing.md),
          AppTextField(
            controller: _searchController,
            labelKey: widget.searchLabelKey,
            hintKey: widget.searchHintKey,
            prefixIcon: AppIcons.search,
            textInputAction: TextInputAction.search,
            onChanged: (_) => setState(() {}),
          ),
          context.ui.spacing.gap(AppSpacing.lg),
          if (visibleSections.isEmpty)
            AppText(widget.noResultsKey, type: AppTextType.bodyMedium)
          else
            for (final section in visibleSections) ...[
              AppText(section.titleKey, type: AppTextType.titleLarge),
              context.ui.spacing.gap(AppSpacing.sm),
              Wrap(
                spacing: context.ui.spacing.md,
                runSpacing: context.ui.spacing.md,
                children: [
                  for (final entry in section.entries)
                    entry.cardBuilder?.call(context) ??
                        AppModuleOverviewCard(entry: entry),
                ],
              ),
              context.ui.spacing.gap(AppSpacing.lg),
            ],
        ],
      ),
    );
  }
}

/// Standard navigation card used by module overview pages.
class AppModuleOverviewCard extends StatelessWidget {
  const AppModuleOverviewCard({
    super.key,
    required this.entry,
    this.supportingContent,
  });

  final AppModuleOverviewEntry entry;
  final Widget? supportingContent;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: BoxConstraints(
      minWidth: context.ui.size.width(AppComponentSize.cardWidth),
      maxWidth: context.ui.size.width(AppComponentSize.cardWidth),
    ),
    child: AppCard(
      onTap: entry.onOpen,
      semanticsLabel: '${entry.titleKey.tr(context: context)}. ${entry.descriptionKey.tr(context: context)}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primaryContainer,
                  borderRadius: AppSurfaceShape.pill.circular(context),
                ),
                child: SizedBox.square(
                  dimension: context.ui.size.width(AppComponentSize.small),
                  child: Center(
                    child: AppIcon(
                      entry.icon,
                      size: AppIconSize.lg,
                      color: Theme.of(context).colorScheme.onPrimaryContainer,
                    ),
                  ),
                ),
              ),
              context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
              Expanded(
                child: AppText(
                  entry.titleKey,
                  type: AppTextType.titleMedium,
                  maxLines: 2,
                ),
              ),
              context.ui.spacing.gap(AppSpacing.xs, axis: Axis.horizontal),
              AppIcon(
                Directionality.of(context) == TextDirection.rtl
                    ? AppIcons.chevronStart
                    : AppIcons.chevronEnd,
                size: AppIconSize.md,
                color: context.ui.theme.colors.onSurfaceVariant,
              ),
            ],
          ),
          context.ui.spacing.gap(AppSpacing.sm),
          AppText(
            entry.descriptionKey,
            type: AppTextType.bodySmall,
            color: context.ui.theme.colors.onSurfaceVariant,
            maxLines: 3,
          ),
          if (supportingContent != null) ...[
            context.ui.spacing.gap(AppSpacing.sm),
            supportingContent!,
          ],
        ],
      ),
    ),
  );
}
