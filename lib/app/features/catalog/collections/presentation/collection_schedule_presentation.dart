import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_text/app_date_formatter.dart';
import 'package:accounting_software/app/features/catalog/collections/domain/entity/collection.dart';
import 'package:accounting_software/app/features/catalog/collections/domain/entity/collection_list_query.dart';
import 'package:accounting_software/app/features/catalog/collections/presentation/localization/collections_keys.dart';

extension CollectionSchedulePresentation on CatalogCollection {
  CollectionScheduleFilter scheduleAt(DateTime now) {
    final localNow = AppDateFormatter.toSyria(now);
    final today = DateTime(localNow.year, localNow.month, localNow.day);
    final start = startDate == null
        ? null
        : DateTime(startDate!.year, startDate!.month, startDate!.day);
    final end = endDate == null
        ? null
        : DateTime(endDate!.year, endDate!.month, endDate!.day);
    if (start != null && today.isBefore(start))
      return CollectionScheduleFilter.upcoming;
    if (end != null && today.isAfter(end))
      return CollectionScheduleFilter.ended;
    return CollectionScheduleFilter.ongoing;
  }
}

extension CollectionScheduleFilterLabel on CollectionScheduleFilter {
  AppKey get labelKey => switch (this) {
    CollectionScheduleFilter.all => CollectionsKeys.allStatuses,
    CollectionScheduleFilter.upcoming => CollectionsKeys.upcoming,
    CollectionScheduleFilter.ongoing => CollectionsKeys.ongoing,
    CollectionScheduleFilter.ended => CollectionsKeys.ended,
  };
}

extension CollectionScheduleBadgeTone on CollectionScheduleFilter {
  AppBadgeTone get badgeTone => switch (this) {
    CollectionScheduleFilter.upcoming => AppBadgeTone.info,
    CollectionScheduleFilter.ongoing => AppBadgeTone.success,
    CollectionScheduleFilter.ended => AppBadgeTone.neutral,
    CollectionScheduleFilter.all => AppBadgeTone.neutral,
  };
}
