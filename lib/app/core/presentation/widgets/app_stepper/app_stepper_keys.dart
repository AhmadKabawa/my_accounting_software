import 'package:accounting_software/app/core/localization/translations/app_key.dart';

/// Texts of the `stepper` section: accessibility labels of `AppStepper`.
enum AppStepperKeys implements AppKey {
  stepOf(ar: 'الخطوة {current} من {total}', en: 'Step {current} of {total}'),
  completed(ar: 'مكتملة', en: 'Completed'),
  currentStep(ar: 'الخطوة الحالية', en: 'Current step'),
  upcoming(ar: 'قادمة', en: 'Upcoming'),
  hasError(ar: 'فيها أخطاء', en: 'Has errors');

  const AppStepperKeys({required this.ar, required this.en});

  @override
  final String ar;
  @override
  final String en;

  @override
  String get key => 'stepper.$name';
}
