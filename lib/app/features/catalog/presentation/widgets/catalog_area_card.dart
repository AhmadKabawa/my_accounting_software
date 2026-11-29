import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/features/catalog/presentation/localization/catalog_hub_keys.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';

// [catalogD:begin]
class CatalogAreaStats {
  const CatalogAreaStats({required this.active, required this.inactive});
  final int active;
  final int inactive;
}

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
    _stats = widget.loadStats?.call();
  }

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: BoxConstraints(
      maxWidth: context.ui.size.width(AppComponentSize.cardWidth),
      minWidth: context.ui.size.width(AppComponentSize.cardWidth),
    ),
    child: AppCard(
      onTap: widget.onOpen,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppIcon(widget.icon, size: AppIconSize.lg),
          context.ui.spacing.gap(AppSpacing.sm),
          AppText(widget.titleKey, type: AppTextType.titleMedium),
          context.ui.spacing.gap(AppSpacing.xs),
          AppText(
            widget.descriptionKey,
            type: AppTextType.bodySmall,
            color: context.ui.theme.colors.onSurfaceVariant,
          ),
          if (_stats != null)
            FutureBuilder<CatalogAreaStats?>(
              future: _stats,
              builder: (context, snapshot) {
                final stats = snapshot.data;
                if (stats == null) return const SizedBox.shrink();
                return Padding(
                  padding: EdgeInsets.only(top: context.ui.spacing.xs),
                  child: AppText.raw(
                    CatalogHubKeys.countsSummary.tr(
                      context: context,
                      namedArgs: {
                        'active': stats.active.toString(),
                        'inactive': stats.inactive.toString(),
                      },
                    ),
                    type: AppTextType.labelSmall,
                  ),
                );
              },
            ),
          context.ui.spacing.gap(AppSpacing.sm),
          AppButton(
            CatalogHubKeys.open,
            variant: AppButtonVariant.outlined,
            size: AppButtonSize.small,
            onPressed: widget.onOpen,
          ),
        ],
      ),
    ),
  );
}

// [catalogD:end]
