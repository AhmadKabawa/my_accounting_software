import 'package:flutter/widgets.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';
import 'package:accounting_software/app/core/localization/keys/print_template_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/list_query_stats.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/stat_item.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import '../domain/print_template_query.dart';
import 'cubit/print_templates_list_cubit.dart';

Widget printTemplateCounts(
  CrudSlotContext<
    StoredPrintTemplate,
    PrintTemplateQuery,
    PrintTemplatesListCubit
  >
  slot,
) {
  final q = slot.state.query;
  return ListQueryStats<PrintTemplateStatus>(
    requestKey: (slot.cubit, q.kind, q.search, q.source),
    refreshing: slot.state.isRefreshing,
    selected: q.source == PrintTemplateSource.custom ? q.status : null,
    items: const [
      StatItem(
        labelKey: PrintTemplateKeys.activeCustomCount,
        value: null,
        icon: AppIcons.check,
        tone: AppBadgeTone.success,
        filter: PrintTemplateStatus.active,
      ),
      StatItem(
        labelKey: PrintTemplateKeys.archivedCustomCount,
        value: null,
        icon: AppIcons.close,
        tone: AppBadgeTone.neutral,
        filter: PrintTemplateStatus.archived,
      ),
    ],
    loadCounts: () => slot.cubit.customCounts(q),
    onSelected: (status) {
      final clear =
          q.source == PrintTemplateSource.custom && q.status == status;
      slot.cubit.setQuery(
        q.copyWith(
          page: 1,
          source: clear ? PrintTemplateSource.all : PrintTemplateSource.custom,
          status: clear ? PrintTemplateStatus.all : status,
        ),
      );
    },
  );
}
