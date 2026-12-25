import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/features/pricing/shared/domain/pricing_ui_status.dart';
import 'package:accounting_software/app/features/pricing/shared/presentation/localization/pricing_keys.dart';

const priceAlertTypes = [
  'BELOW_COST',
  'BELOW_MIN_MARGIN',
  'DIFFERS_FROM_RULE',
  'FIXED_NON_BASE',
  'CHECK_SKIPPED',
];

AppKey priceAlertTypeKey(String type) => switch (type) {
  'BELOW_COST' => PricingKeys.alertBelowCost,
  'BELOW_MIN_MARGIN' => PricingKeys.alertBelowMargin,
  'DIFFERS_FROM_RULE' => PricingKeys.alertDiffersFromRule,
  'FIXED_NON_BASE' => PricingKeys.alertFixedNonBase,
  'CHECK_SKIPPED' => PricingKeys.alertCheckSkipped,
  _ => PricingKeys.alertUnknown,
};

AppBadgeTone priceAlertTone(String type) => switch (type) {
  'BELOW_COST' => AppBadgeTone.error,
  'BELOW_MIN_MARGIN' || 'DIFFERS_FROM_RULE' => AppBadgeTone.warning,
  _ => AppBadgeTone.neutral,
};

AppKey priceAlertStatusKey(PricingUiStatus status) => switch (status) {
  PricingUiStatus.ok => PricingKeys.alertStatusOk,
  PricingUiStatus.noRule => PricingKeys.alertStatusNoRule,
  PricingUiStatus.noCost => PricingKeys.alertStatusNoCost,
  PricingUiStatus.noRate => PricingKeys.alertStatusNoRate,
  PricingUiStatus.unknown => PricingKeys.alertStatusUnknown,
};
