import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_module_overview/app_module_overview_template.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/presentation/localization/catalog_hub_keys.dart';

class CatalogAreaStats {
  const CatalogAreaStats({required this.active, required this.inactive});
  final int active;
  final int inactive;
}

/// Catalog adapter: statistics remain feature-owned while card structure is
/// supplied by the shared Core module-overview component.
class CatalogAreaCard extends StatefulWidget {
  const CatalogAreaCard({
    super.key,
    required this.icon,
    required this.titleKey,
    required this.descriptionKey,
    required this.onOpen,
    this.loadStats,
  });

  final AppIconData icon;
  final AppKey titleKey;
  final AppKey descriptionKey;
  final VoidCallback onOpen;
  final Future<CatalogAreaStats?> Function()? loadStats;

  @override
  State<CatalogAreaCard> createState() => _CatalogAreaCardState();
}

class _CatalogAreaCardState extends State<CatalogAreaCard> {
  Future<CatalogAreaStats?>? _stats;

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  @override
  void didUpdateWidget(CatalogAreaCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.loadStats != widget.loadStats) _loadStats();
  }

  void _loadStats() {
    _stats = widget.loadStats?.call();
  }

  @override
  Widget build(BuildContext context) {
    final entry = AppModuleOverviewEntry(
      icon: widget.icon,
      titleKey: widget.titleKey,
      descriptionKey: widget.descriptionKey,
      onOpen: widget.onOpen,
    );
    return AppModuleOverviewCard(
      entry: entry,
      supportingContent: _stats == null
          ? null
          : FutureBuilder<CatalogAreaStats?>(
              future: _stats,
              builder: (context, snapshot) {
                final stats = snapshot.data;
                if (stats == null) return const SizedBox.shrink();
                return AppText.raw(
                  CatalogHubKeys.countsSummary.tr(
                    context: context,
                    namedArgs: {
                      'active': stats.active.toString(),
                      'inactive': stats.inactive.toString(),
                    },
                  ),
                  type: AppTextType.labelSmall,
                );
              },
            ),
    );
  }
}
