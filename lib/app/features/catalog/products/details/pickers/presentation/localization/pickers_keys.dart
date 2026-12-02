import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum PickersKeys implements AppKey {
  search(ar: 'بحث', en: 'Search'),
  noOptions(ar: 'لا توجد خيارات', en: 'No options');

  const PickersKeys({required this.ar, required this.en});
  @override
  final String ar;
  @override
  final String en;
  @override
  String get key => 'cat02.pickers.$name';
}
