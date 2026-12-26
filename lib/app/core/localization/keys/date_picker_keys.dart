import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum DatePickerKeys implements AppKey {
  open(ar: 'اختيار التاريخ', en: 'Choose date'),
  clear(ar: 'مسح التاريخ', en: 'Clear date'),
  range(ar: 'مدى التاريخ', en: 'Date range'),
  from(ar: 'من تاريخ', en: 'From date'),
  through(ar: 'إلى تاريخ', en: 'Through date'),
  today(ar: 'اليوم', en: 'Today'),
  thisMonth(ar: 'هذا الشهر', en: 'This month'),
  previousMonth(ar: 'الشهر السابق', en: 'Previous month'),
  fromValue(ar: 'من {date}', en: 'From {date}'),
  throughValue(ar: 'إلى {date}', en: 'Through {date}'),
  rangeValue(ar: '{start} – {end}', en: '{start} – {end}');

  const DatePickerKeys({required this.ar, required this.en});

  @override
  final String ar;
  @override
  final String en;

  @override
  String get key => 'datepicker.$name';
}
