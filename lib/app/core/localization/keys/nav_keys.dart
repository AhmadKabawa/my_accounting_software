import 'package:accounting_software/app/core/localization/translations/app_key.dart';

/// Texts of the `nav` section: one entry = key + Arabic + English.
///
/// Add a text by adding one entry; the key is `<prefix>.<name>` (derived),
/// so it cannot be mistyped or duplicated inside the section.
enum NavKeys implements AppKey {
  home(ar: 'الرئيسية', en: 'home'),
  person(ar: 'ملف شخصي', en: 'person'),
  catalog(ar: 'الكتالوج', en: 'Catalog'),
  parties(ar: 'الأطراف', en: 'Parties'),
  purchasing(ar: 'المشتريات', en: 'Purchasing'),
  finance(ar: 'المالية', en: 'Finance'),
  organization(ar: 'الهيكل', en: 'Organization'),
  inventory(ar: 'المخزون', en: 'Inventory'),
  administration(ar: 'الإدارة', en: 'Administration');

  const NavKeys({required this.ar, required this.en});

  @override
  final String ar;
  @override
  final String en;

  @override
  String get key => 'nav.$name';
}
