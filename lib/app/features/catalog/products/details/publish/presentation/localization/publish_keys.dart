import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum ProductPublishKeys implements AppKey {
  reviewTitle(ar: 'مراجعة المنتج', en: 'Product review'),
  reviewDescription(
    ar: 'مراجعة اكتمال تعريف المنتج قبل النشر.',
    en: 'Review product definition readiness before publishing.',
  );

  const ProductPublishKeys({required this.ar, required this.en});
  @override
  final String ar;
  @override
  final String en;
  @override
  String get key => 'cat02.publish.$name';
}
