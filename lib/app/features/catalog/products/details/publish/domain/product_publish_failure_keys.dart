import 'package:accounting_software/app/core/localization/translations/app_key.dart';

/// Stable translated failures used by the product review repository and UI.
enum ProductPublishFailureKeys implements AppKey {
  readinessNotLoaded(
    ar: 'تعذر التحقق من جميع المتطلبات الإلزامية. أعد تحميل المراجعة قبل النشر.',
    en: 'Required readiness checks are incomplete. Reload the review before publishing.',
  ),
  publishBlocked(
    ar: 'أكمل جميع المتطلبات الإلزامية قبل نشر المنتج.',
    en: 'Complete all required items before publishing the product.',
  ),
  staleStatus(
    ar: 'تغيرت حالة المنتج في مكان آخر. أعد تحميل المراجعة.',
    en: 'The product status changed elsewhere. Reload the review.',
  ),
  statusChangeNotConfirmed(
    ar: 'لم يتم تأكيد تغيير الحالة. تحقق من صلاحيتك وأعد تحميل المنتج.',
    en: 'The status change was not confirmed. Check your permission and reload the product.',
  );

  const ProductPublishFailureKeys({required this.ar, required this.en});
  @override
  final String ar;
  @override
  final String en;
  @override
  String get key => 'cat02.publish.$name';
}
