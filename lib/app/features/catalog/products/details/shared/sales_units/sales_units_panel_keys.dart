import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum SalesUnitsPanelKeys implements AppKey {
  back(ar: 'رجوع', en: 'Back'),
  shortcutVisible(ar: 'الظاهر', en: 'Visible'),
  shortcutMissing(ar: 'الناقص', en: 'Missing');

  const SalesUnitsPanelKeys({required this.ar, required this.en});

  @override
  final String ar;
  @override
  final String en;

  @override
  String get key => 'cat02.salesUnitsPanel.$name';
}
