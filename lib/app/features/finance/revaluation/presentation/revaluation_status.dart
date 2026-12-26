import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';

import '../domain/revaluation.dart';
import 'revaluation_keys.dart';

AppBadge revaluationStatus(RevaluationStatus? status) => switch (status) {
  null => const AppBadge(
    label: CommonKeys.unavailable,
    tone: AppBadgeTone.neutral,
  ),
  RevaluationStatus.notStarted => const AppBadge(
    label: RevaluationKeys.noDraft,
    tone: AppBadgeTone.neutral,
  ),
  RevaluationStatus.draft => const AppBadge(
    label: RevaluationKeys.draft,
    tone: AppBadgeTone.warning,
  ),
  RevaluationStatus.posted => const AppBadge(
    label: RevaluationKeys.posted,
    tone: AppBadgeTone.success,
  ),
  RevaluationStatus.reversed => const AppBadge(
    label: RevaluationKeys.reversed,
    tone: AppBadgeTone.info,
  ),
};
