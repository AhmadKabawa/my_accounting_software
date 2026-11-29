import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/features/catalog/seasons/domain/entity/season.dart';
import 'package:accounting_software/app/features/catalog/seasons/presentation/localization/seasons_keys.dart';

extension SeasonTypePresentation on SeasonType {
  AppKey get labelKey => switch (this) {
    SeasonType.summer => SeasonsKeys.summer,
    SeasonType.winter => SeasonsKeys.winter,
    SeasonType.spring => SeasonsKeys.spring,
    SeasonType.autumn => SeasonsKeys.autumn,
  };
}
