import 'package:accounting_software/app/core/localization/translations/app_key.dart';

/// Texts of the `tabs` section: accessibility label of `AppTabs`.
enum AppTabsKeys implements AppKey {
  unsavedChanges(ar: 'تغييرات غير محفوظة', en: 'Unsaved changes');

  const AppTabsKeys({required this.ar, required this.en});

  @override
  final String ar;
  @override
  final String en;

  @override
  String get key => 'tabs.$name';
}
